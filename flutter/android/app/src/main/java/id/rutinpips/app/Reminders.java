package id.rutinpips.app;

import android.app.AlarmManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.ContentResolver;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.media.AudioAttributes;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;
import androidx.core.app.NotificationCompat;
import androidx.core.app.NotificationManagerCompat;
import androidx.core.content.FileProvider;
import java.io.File;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.ZoneId;
import java.util.ArrayList;
import java.util.Iterator;
import java.util.List;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

/**
 * Pengingat yang tetap tampil sampai ditandai selesai. Jadwal disimpan di HP, dan hanya satu alarm
 * (yang terdekat) dipasang pada satu waktu. Semua metode berurutan karena dipanggil dari aplikasi dan dari alarm.
 *
 * Isi satu pengingat: id, title, body, action, sound, soundName, lalu "at" (sekali) atau "days", "hour", "minute" (berulang).
 */
final class Reminders {

    static final String FIRE = "id.rutinpips.app.FIRE";
    static final String DONE = "id.rutinpips.app.DONE";
    static final String KEEP = "id.rutinpips.app.KEEP";
    static final String LATER = "id.rutinpips.app.LATER";
    private static final long MINUTE = 60_000L;
    private static final long LATE = 120 * MINUTE; // lebih terlambat dari ini tidak dimunculkan

    private Reminders() {}

    private static SharedPreferences store(Context context) {
        return context.getSharedPreferences("pengingat", Context.MODE_PRIVATE);
    }

    private static JSONObject object(Context context, String key) {
        try {
            return new JSONObject(store(context).getString(key, "{}"));
        } catch (JSONException error) {
            return new JSONObject();
        }
    }

    private static JSONArray array(Context context, String key) {
        try {
            return new JSONArray(store(context).getString(key, "[]"));
        } catch (JSONException error) {
            return new JSONArray();
        }
    }

    private static boolean contains(JSONArray list, String value) {
        for (int i = 0; list != null && i < list.length(); i++) if (value.equals(list.optString(i))) return true;
        return false;
    }

    private static String dayOf(long time) {
        return Instant.ofEpochMilli(time).atZone(ZoneId.systemDefault()).toLocalDate().toString();
    }

    private static long millis(LocalDate day, int hour, int minute) {
        return day.atTime(LocalTime.of(hour, minute)).atZone(ZoneId.systemDefault()).toInstant().toEpochMilli();
    }

    /** Waktu kejadian pertama setelah "after", atau 0 jika tidak ada. */
    static long next(JSONObject item, long after) {
        if (item.has("at")) return item.optLong("at") > after ? item.optLong("at") : 0;
        LocalDate start = Instant.ofEpochMilli(after).atZone(ZoneId.systemDefault()).toLocalDate();
        for (int i = 0; i <= 7; i++) {
            LocalDate day = start.plusDays(i);
            if (!contains(item.optJSONArray("days"), String.valueOf(day.getDayOfWeek().getValue()))) continue;
            long time = millis(day, item.optInt("hour"), item.optInt("minute"));
            if (time > after) return time;
        }
        return 0;
    }

    /** Mengganti seluruh jadwal. Notifikasi milik habit yang sudah tidak ada ikut dihapus. */
    static synchronized void schedule(Context context, JSONArray items, JSONArray keep, boolean sticky) {
        long now = System.currentTimeMillis();
        fire(context, now); // yang jatuh tempo tepat sebelum jadwal diganti tidak boleh hilang
        boolean changed = store(context).getBoolean("sticky", true) != sticky;
        store(context).edit().putString("items", items.toString()).putBoolean("sticky", sticky).putLong("last", now).commit();
        JSONObject shown = object(context, "shown");
        for (String id : ids(shown)) {
            if (!contains(keep, id)) clear(context, id);
            else if (changed) post(context, shown.optJSONObject(id), true);
        }
        for (String id : ids(object(context, "later"))) if (!contains(keep, id)) drop(context, id);
        arm(context, now);
    }

    /** Habit yang hari ini sudah selesai atau tidak dihitung: notifikasinya dihapus dan tidak dimunculkan lagi. */
    static synchronized void skip(Context context, String day, JSONArray ids) {
        JSONObject skip = new JSONObject();
        try {
            skip.put("day", day).put("ids", ids);
        } catch (JSONException ignored) {
            return;
        }
        store(context).edit().putString("skip", skip.toString()).commit();
        for (String id : ids(object(context, "later"))) if (contains(ids, id)) drop(context, id);
        JSONObject shown = object(context, "shown");
        for (String id : ids(shown)) if (contains(ids, id) && day.equals(shown.optJSONObject(id).optString("day"))) clear(context, id);
    }

    /** Dipanggil oleh alarm, setelah HP dinyalakan, dan setelah jam HP diubah. */
    static synchronized void run(Context context, boolean restore) {
        long now = System.currentTimeMillis();
        if (restore) {
            JSONObject shown = object(context, "shown");
            for (String id : ids(shown)) {
                JSONObject item = shown.optJSONObject(id);
                if (item.optLong("until") > now) post(context, item, true);
                else clear(context, id);
            }
        }
        fire(context, now);
        arm(context, now);
    }

    private static void fire(Context context, long now) {
        long last = Math.min(store(context).getLong("last", now), now);
        long from = Math.max(last, now - LATE);
        JSONObject skip = object(context, "skip");
        JSONArray items = array(context, "items");
        for (int i = 0; i < items.length(); i++) {
            JSONObject item = items.optJSONObject(i);
            long time = next(item, from);
            if (time == 0 || time > now) continue;
            String day = dayOf(time);
            if (day.equals(skip.optString("day")) && contains(skip.optJSONArray("ids"), item.optString("id"))) continue;
            show(context, item, time, now);
        }
        // Yang ditunda tetap dimunculkan walau HP sempat mati lama, karena pengguna sendiri yang memintanya.
        JSONObject later = object(context, "later");
        for (String id : ids(later)) {
            JSONObject item = later.optJSONObject(id);
            if (item.optLong("later") > now) continue;
            drop(context, id);
            show(context, item, item.optLong("later"), now);
        }
        store(context).edit().putLong("last", now).commit();
    }

    private static void show(Context context, JSONObject item, long time, long now) {
        String day = dayOf(time);
        try {
            // Tampil sampai akhir hari, tetapi paling sedikit 3 jam.
            long end = millis(LocalDate.parse(day).plusDays(1), 0, 0);
            JSONObject shown = new JSONObject(item.toString()).put("day", day).put("time", time).put("until", Math.max(end, time + 180 * MINUTE));
            store(context).edit().putString("shown", object(context, "shown").put(item.optString("id"), shown).toString()).commit();
            post(context, shown, now - time > 30 * MINUTE);
        } catch (JSONException ignored) {
            // Pengingat yang rusak dilewati supaya yang lain tetap muncul.
        }
    }

    private static void arm(Context context, long now) {
        JSONArray items = array(context, "items");
        long nearest = 0;
        for (int i = 0; i < items.length(); i++) {
            long time = next(items.optJSONObject(i), now);
            if (time > 0 && (nearest == 0 || time < nearest)) nearest = time;
        }
        JSONObject later = object(context, "later");
        for (String id : ids(later)) {
            long time = Math.max(now + 1000, later.optJSONObject(id).optLong("later"));
            if (nearest == 0 || time < nearest) nearest = time;
        }
        AlarmManager alarms = context.getSystemService(AlarmManager.class);
        PendingIntent intent = PendingIntent.getBroadcast(context, 0, new Intent(context, ReminderReceiver.class).setAction(FIRE), PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        alarms.cancel(intent);
        if (nearest == 0) return;
        if (Build.VERSION.SDK_INT < 31 || alarms.canScheduleExactAlarms()) alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, nearest, intent);
        else alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, nearest, intent);
    }

    private static PendingIntent action(Context context, String action, String id) {
        Intent intent = new Intent(context, ReminderReceiver.class).setAction(action).setData(Uri.fromParts("pengingat", id, null)).putExtra("id", id);
        return PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    private static void post(Context context, JSONObject item, boolean silent) {
        NotificationManagerCompat manager = NotificationManagerCompat.from(context);
        if (!manager.areNotificationsEnabled()) return;
        String id = item.optString("id");
        boolean sticky = store(context).getBoolean("sticky", true);
        Intent open = new Intent(context, MainActivity.class).setFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP | Intent.FLAG_ACTIVITY_CLEAR_TOP).putExtra("page", item.optString("page"));
        NotificationCompat.Builder builder = new NotificationCompat.Builder(context, channel(context, item.optString("sound"), item.optString("soundName")))
            .setSmallIcon(R.drawable.ic_notif)
            .setContentTitle(item.optString("title"))
            .setContentText(item.optString("body"))
            .setWhen(item.optLong("time"))
            .setShowWhen(true)
            .setCategory(NotificationCompat.CATEGORY_REMINDER)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setOngoing(sticky)
            .setAutoCancel(false)
            .setSilent(silent)
            .setTimeoutAfter(Math.max(1, item.optLong("until") - System.currentTimeMillis()))
            .setContentIntent(PendingIntent.getActivity(context, id.hashCode(), open, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE))
            .setDeleteIntent(action(context, KEEP, id))
            .addAction(0, item.optString("action"), action(context, DONE, id));
        if (id.startsWith("tugas-") || id.startsWith("agenda-")) builder.addAction(0, "Tunda 1 jam", action(context, LATER, id));
        try {
            manager.notify(id, 1, builder.build());
        } catch (SecurityException ignored) {
            // Izin dicabut di antara pemeriksaan dan pengiriman.
        }
    }

    /** Notifikasi diusap. Sejak Android 14 itu tidak bisa dicegah, jadi dimunculkan lagi tanpa suara. */
    static synchronized void keep(Context context, String id) {
        JSONObject item = object(context, "shown").optJSONObject(id);
        if (item == null) return;
        if (store(context).getBoolean("sticky", true) && item.optLong("until") > System.currentTimeMillis()) post(context, item, true);
        else forget(context, id);
    }

    /** Tombol tunda ditekan. Dimunculkan lagi sejam kemudian, dengan suara. */
    static synchronized void later(Context context, String id) {
        JSONObject item = object(context, "shown").optJSONObject(id);
        clear(context, id);
        if (item == null) return;
        long now = System.currentTimeMillis();
        try {
            store(context).edit().putString("later", object(context, "later").put(id, item.put("later", now + 60 * MINUTE)).toString()).commit();
        } catch (JSONException ignored) {
            return;
        }
        arm(context, now);
    }

    private static void drop(Context context, String id) {
        JSONObject later = object(context, "later");
        later.remove(id);
        store(context).edit().putString("later", later.toString()).commit();
    }

    /** Dicentang atau diubah hitungannya dari widget. Disimpan dulu, lalu dibaca aplikasi saat dibuka. */
    static synchronized void count(Context context, String id, String day, double count, boolean full) {
        try {
            store(context).edit().putString("done", array(context, "done").put(new JSONObject().put("id", id).put("day", day).put("count", count)).toString()).commit();
        } catch (JSONException ignored) {
            return;
        }
        if (!full) return;
        clear(context, id);
        settle(context, id);
    }

    /** Tugas yang sudah selesai tidak diingatkan lagi pada harinya, walau aplikasi belum dibuka. */
    private static void settle(Context context, String id) {
        drop(context, id);
        if (!id.startsWith("tugas-")) return;
        JSONArray items = array(context, "items"), rest = new JSONArray();
        for (int i = 0; i < items.length(); i++) if (!id.equals(items.optJSONObject(i).optString("id"))) rest.put(items.optJSONObject(i));
        store(context).edit().putString("items", rest.toString()).commit();
    }

    /** Tombol selesai ditekan. Disimpan dulu, lalu dibaca aplikasi saat dibuka. */
    static synchronized void done(Context context, String id) {
        JSONObject item = object(context, "shown").optJSONObject(id);
        if (item != null) {
            try {
                JSONArray done = array(context, "done").put(new JSONObject().put("id", id).put("day", item.optString("day")));
                store(context).edit().putString("done", done.toString()).commit();
            } catch (JSONException ignored) {
                return;
            }
        }
        clear(context, id);
        settle(context, id);
    }

    static synchronized JSONArray takeDone(Context context) {
        JSONArray done = array(context, "done");
        store(context).edit().remove("done").commit();
        return done;
    }

    private static void clear(Context context, String id) {
        forget(context, id);
        NotificationManagerCompat.from(context).cancel(id, 1);
    }

    private static void forget(Context context, String id) {
        JSONObject shown = object(context, "shown");
        shown.remove(id);
        store(context).edit().putString("shown", shown.toString()).commit();
    }

    private static List<String> ids(JSONObject object) {
        List<String> ids = new ArrayList<>();
        for (Iterator<String> keys = object.keys(); keys.hasNext();) ids.add(keys.next());
        return ids;
    }

    // --- Suara ---

    static File folder(Context context) {
        return new File(context.getFilesDir(), "suara");
    }

    /** adzan, lonceng, hp, senyap, atau file:nama untuk file yang dipilih pengguna. File yang hilang diganti lonceng. */
    static Uri sound(Context context, String sound) {
        if ("senyap".equals(sound)) return null;
        if ("hp".equals(sound)) return Settings.System.DEFAULT_NOTIFICATION_URI;
        if (sound.startsWith("file:")) {
            File file = new File(folder(context), new File(sound.substring(5)).getName());
            if (file.exists()) try {
                Uri uri = FileProvider.getUriForFile(context, context.getPackageName() + ".fileprovider", file);
                // Suara notifikasi diputar oleh sistem, bukan oleh aplikasi ini.
                context.grantUriPermission("com.android.systemui", uri, Intent.FLAG_GRANT_READ_URI_PERMISSION);
                return uri;
            } catch (RuntimeException ignored) {
                // File tidak bisa dibagikan ke sistem, jadi pakai lonceng.
            }
        }
        return Uri.parse(ContentResolver.SCHEME_ANDROID_RESOURCE + "://" + context.getPackageName() + "/raw/" + ("adzan".equals(sound) ? "adzan" : "lonceng"));
    }

    /** Android mengunci suara sebuah saluran setelah dibuat, jadi setiap suara punya salurannya sendiri. */
    static String channel(Context context, String sound, String name) {
        String id = "suara-" + sound;
        Uri uri = sound(context, sound);
        NotificationChannel channel = new NotificationChannel(id, name.isEmpty() ? "Pengingat" : name, NotificationManager.IMPORTANCE_HIGH);
        channel.setDescription("Pengingat dengan suara ini");
        channel.enableVibration(true);
        channel.setSound(uri, new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_NOTIFICATION).setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION).build());
        context.getSystemService(NotificationManager.class).createNotificationChannel(channel);
        return id;
    }
}
