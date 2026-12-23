package id.rutinpips.app;

import android.app.AlarmManager;
import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.widget.RemoteViews;
import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.Locale;
import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

/** Widget berisi salat berikutnya dan jumlah habit hari ini. Datanya disiapkan aplikasi untuk beberapa hari ke depan. */
public class TodayWidget extends AppWidgetProvider {

    private static final String STORE = "widget";

    static void save(Context context, String data) {
        context.getSharedPreferences(STORE, Context.MODE_PRIVATE).edit().putString("data", data).apply();
        refresh(context);
    }

    static void refresh(Context context) {
        AppWidgetManager manager = AppWidgetManager.getInstance(context);
        int[] ids = manager == null ? new int[0] : manager.getAppWidgetIds(new ComponentName(context, TodayWidget.class));
        if (ids.length > 0) draw(context, manager, ids);
    }

    @Override
    public void onUpdate(Context context, AppWidgetManager manager, int[] ids) {
        draw(context, manager, ids);
    }

    /** Isi widget pada satu waktu. at = waktu salat berikutnya, 0 jika jadwalnya tidak ada. */
    static final class Content {

        String salat = "Buka aplikasi untuk memuat jadwal";
        String label = "Salat berikutnya";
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

    private static void draw(Context context, AppWidgetManager manager, int[] ids) {
        long now = System.currentTimeMillis();
        LocalDate today = LocalDate.now();
        Content content = read(context.getSharedPreferences(STORE, Context.MODE_PRIVATE).getString("data", "{}"), today, now);
        RemoteViews views = new RemoteViews(context.getPackageName(), R.layout.widget);
        views.setTextViewText(R.id.widget_date, today.format(DateTimeFormatter.ofPattern("EEEE, d MMM", new Locale("id", "ID"))));
        views.setTextViewText(R.id.widget_label, content.label);
        views.setTextViewText(R.id.widget_salat, content.salat);
        views.setTextViewText(R.id.widget_habit, content.habit);
        views.setProgressBar(R.id.widget_bar, Math.max(1, content.total), content.done, false);
        Intent open = new Intent(context, MainActivity.class).setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP);
        views.setOnClickPendingIntent(R.id.widget, PendingIntent.getActivity(context, 0, open, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE));
        manager.updateAppWidget(ids, views);

        // Digambar lagi sesaat setelah waktu salat lewat, atau setelah tengah malam.
        long midnight = today.plusDays(1).atStartOfDay(java.time.ZoneId.systemDefault()).toInstant().toEpochMilli();
        long next = (content.at > 0 ? Math.min(content.at, midnight) : midnight) + 5000;
        Intent update = new Intent(context, TodayWidget.class).setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE).putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids);
        context.getSystemService(AlarmManager.class).set(AlarmManager.RTC, next, PendingIntent.getBroadcast(context, 1, update, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE));
    }
}
