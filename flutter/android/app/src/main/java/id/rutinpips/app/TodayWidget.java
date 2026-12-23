package id.rutinpips.app;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.SystemClock;
import android.util.SizeF;
import android.view.View;
import android.widget.RemoteViews;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

/**
 * Widget hari ini: salat berikutnya dengan hitung mundur, lima pintu salat yang terbuka saat diketuk, dan daftar habit.
 * Isinya mengikuti ukuran widget, dari dua kotak di HP sampai selebar tablet. PlanWidget memakai kelas ini juga.
 */
public class TodayWidget extends AppWidgetProvider {

    static final String TAP = "id.rutinpips.app.TAP";
    private static final int[] DOORS = {R.id.door_1, R.id.door_2, R.id.door_3, R.id.door_4, R.id.door_5};
    private static final int[] IMAGES = {R.id.door_1_image, R.id.door_2_image, R.id.door_3_image, R.id.door_4_image, R.id.door_5_image};
    private static final int[] NAMES = {R.id.door_1_name, R.id.door_2_name, R.id.door_3_name, R.id.door_4_name, R.id.door_5_name};
    private static final float[] WIDTHS = {110, 230}, HEIGHTS = {40, 100, 150, 220, 260};

    static void save(Context context, String data) {
        WidgetData.save(context, data);
        refresh(context);
    }

    static void refresh(Context context) {
        AppWidgetManager manager = AppWidgetManager.getInstance(context);
        if (manager == null) return;
        for (TodayWidget widget : new TodayWidget[] {new TodayWidget(), new PlanWidget()}) {
            int[] ids = manager.getAppWidgetIds(new ComponentName(context, widget.getClass()));
            if (ids.length > 0) widget.onUpdate(context, manager, ids);
        }
    }

    @Override
    public void onReceive(Context context, Intent intent) {
        if (!TAP.equals(intent.getAction())) {
            super.onReceive(context, intent);
            return;
        }
        String id = intent.getStringExtra("id"), day = intent.getStringExtra("day");
        // Widget yang belum sempat digambar ulang setelah tengah malam tidak boleh mencentang hari kemarin.
        if (id != null && LocalDate.now().toString().equals(day) && WidgetData.tap(context, id, day, System.currentTimeMillis())) ReminderChannel.notifyDone();
        refresh(context);
    }

    @Override
    public void onUpdate(Context context, AppWidgetManager manager, int[] ids) {
        for (int id : ids) manager.updateAppWidget(id, views(context, manager.getAppWidgetOptions(id)));
        manager.notifyAppWidgetViewDataChanged(ids, R.id.widget_list);
        arm(context);
    }

    @Override
    public void onAppWidgetOptionsChanged(Context context, AppWidgetManager manager, int id, Bundle options) {
        onUpdate(context, manager, new int[] {id});
    }

    /** Sejak Android 12 semua ukuran dikirim sekaligus, jadi HP lipat yang dibuka langsung berganti susunan. */
    private RemoteViews views(Context context, Bundle options) {
        if (Build.VERSION.SDK_INT >= 31) {
            Map<SizeF, RemoteViews> sizes = new HashMap<>();
            for (float width : WIDTHS) for (float height : HEIGHTS) sizes.put(new SizeF(width, height), build(context, width, height));
            return new RemoteViews(sizes);
        }
        int width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH), height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT);
        return build(context, width > 0 ? width : 250, height > 0 ? height : 150);
    }

    /** Isi widget pada satu waktu. at = waktu salat berikutnya, 0 jika jadwalnya tidak ada. */
    static final class Content {

        String salat = "Buka aplikasi untuk memuat jadwal";
        String habit = "Buka aplikasi untuk memulai hari ini";
        int done;
        int total;
        long at;
    }

    static Content read(String data, LocalDate today, long now) {
        Content content = new Content();
        try {
            JSONObject json = new JSONObject(data);
            JSONArray list = json.optJSONArray("salat");
            for (int i = 0; list != null && i < list.length(); i++) {
                JSONArray item = list.getJSONArray(i);
                if (item.getLong(0) <= now) continue;
                content.at = item.getLong(0);
                content.salat = item.getString(1);
                break;
            }
            JSONObject days = json.optJSONObject("days");
            JSONArray day = days == null ? null : days.optJSONArray(today.toString());
            if (day != null) {
                content.done = day.getInt(0);
                content.total = day.getInt(1);
                content.habit = content.total == 0 ? "Tidak ada habit hari ini" : content.done >= content.total ? "Alhamdulillah, semua habit selesai" : "Habit " + content.done + " dari " + content.total;
            }
        } catch (JSONException error) {
            return new Content();
        }
        return content;
    }

    RemoteViews build(Context context, float width, float height) {
        long now = System.currentTimeMillis();
        LocalDate today = LocalDate.now();
        String data = WidgetData.text(context);
        Content content = read(data, today, now);
        List<WidgetData.Row> salat = WidgetData.rows(data, today, "s"), habits = WidgetData.rows(data, today, "h");
        RemoteViews views = new RemoteViews(context.getPackageName(), R.layout.widget);
        views.setOnClickPendingIntent(R.id.widget, open(context, ""));
        views.setTextViewText(R.id.widget_date, date(today));
        show(views, R.id.widget_date, height >= 100);

        views.setTextViewText(R.id.widget_salat, content.salat);
        boolean near = content.at > 0 && content.at - now < 24 * 3600_000L;
        show(views, R.id.widget_left, near);
        if (near) {
            views.setChronometer(R.id.widget_left, SystemClock.elapsedRealtime() + content.at - now, "%s lagi", true);
            views.setChronometerCountDown(R.id.widget_left, true);
        }

        boolean doors = salat != null && !salat.isEmpty() && width >= 230 && height >= 150;
        show(views, R.id.widget_doors, doors);
        for (int i = 0; doors && i < DOORS.length; i++) {
            show(views, DOORS[i], i < salat.size());
            if (i >= salat.size()) continue;
            WidgetData.Row row = salat.get(i);
            String name = row.id.substring(0, 1).toUpperCase(Locale.ROOT) + row.id.substring(1);
            boolean next = content.at > 0 && content.at < midnight(today) && content.salat.startsWith(name), ready = row.from <= now;
            views.setImageViewResource(IMAGES[i], door(row.id, row.done()));
            views.setInt(IMAGES[i], "setImageAlpha", ready || row.done() ? 255 : 130);
            views.setTextViewText(NAMES[i], name);
            color(context, views, NAMES[i], next ? R.color.widget_accent : R.color.widget_soft);
            views.setContentDescription(DOORS[i], name + (row.done() ? ", sudah dikerjakan" : ready ? ", belum dikerjakan" : ", belum waktunya"));
            views.setOnClickPendingIntent(DOORS[i], ready ? tapped(context, row.id, today) : open(context, ""));
        }

        boolean list = habits != null && !habits.isEmpty() && height >= (doors ? 260 : 220);
        views.setTextViewText(R.id.widget_habit, content.habit);
        views.setProgressBar(R.id.widget_bar, Math.max(1, content.total), content.done, false);
        show(views, R.id.widget_bar, height >= 100);
        show(views, R.id.widget_list, list);
        if (list) fill(context, views, "h");
        return views;
    }

    static String date(LocalDate today) {
        return today.format(DateTimeFormatter.ofPattern("EEEE, d MMM", new Locale("id", "ID")));
    }

    static long midnight(LocalDate today) {
        return today.plusDays(1).atStartOfDay(ZoneId.systemDefault()).toInstant().toEpochMilli();
    }

    /** Sejak Android 12 warnanya dipilih oleh layar utama, jadi langsung ikut saat mode gelap berganti. */
    static void color(Context context, RemoteViews views, int id, int color) {
        if (Build.VERSION.SDK_INT >= 31) views.setColor(id, "setTextColor", color);
        else views.setTextColor(id, context.getColor(color));
    }

    static void show(RemoteViews views, int id, boolean on) {
        views.setViewVisibility(id, on ? View.VISIBLE : View.GONE);
    }

    private static int door(String id, boolean open) {
        switch (id) {
            case "subuh": return open ? R.drawable.door_subuh_open : R.drawable.door_subuh;
            case "dzuhur": return open ? R.drawable.door_dzuhur_open : R.drawable.door_dzuhur;
            case "ashar": return open ? R.drawable.door_ashar_open : R.drawable.door_ashar;
            case "maghrib": return open ? R.drawable.door_maghrib_open : R.drawable.door_maghrib;
            default: return open ? R.drawable.door_isya_open : R.drawable.door_isya;
        }
    }

    /** Daftar yang barisnya bisa diketuk. kinds membedakan daftar habit dan daftar rencana. */
    void fill(Context context, RemoteViews views, String kinds) {
        Intent rows = new Intent(context, WidgetRows.class).putExtra("kinds", kinds);
        views.setRemoteAdapter(R.id.widget_list, rows.setData(Uri.fromParts("daftar", kinds, null)));
        // Harus bisa diubah, karena setiap baris menambahkan id-nya sendiri. Tujuannya tetap kelas ini.
        int flags = PendingIntent.FLAG_UPDATE_CURRENT | (Build.VERSION.SDK_INT >= 31 ? PendingIntent.FLAG_MUTABLE : 0);
        views.setPendingIntentTemplate(R.id.widget_list, PendingIntent.getBroadcast(context, 2, new Intent(context, TodayWidget.class).setAction(TAP), flags));
    }

    static PendingIntent open(Context context, String page) {
        Intent open = new Intent(context, MainActivity.class).setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP).putExtra("page", page).setData(Uri.fromParts("widget", page, null));
        return PendingIntent.getActivity(context, 0, open, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    private static PendingIntent tapped(Context context, String id, LocalDate day) {
        Intent tap = new Intent(context, TodayWidget.class).setAction(TAP).setData(Uri.fromParts("ketuk", id, null)).putExtra("id", id).putExtra("day", day.toString());
        return PendingIntent.getBroadcast(context, 3, tap, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    }

    /** Digambar lagi sesaat setelah waktu salat lewat, atau setelah tengah malam. */
    private void arm(Context context) {
        long now = System.currentTimeMillis();
        LocalDate today = LocalDate.now();
        long at = read(WidgetData.text(context), today, now).at, midnight = midnight(today);
        long next = (at > 0 ? Math.min(at, midnight) : midnight) + 5000;
        Intent update = new Intent(context, TodayWidget.class).setAction(TAP); // tanpa id: hanya menggambar ulang semua widget
        context.getSystemService(AlarmManager.class).set(AlarmManager.RTC, next, PendingIntent.getBroadcast(context, 1, update, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE));
    }
}
