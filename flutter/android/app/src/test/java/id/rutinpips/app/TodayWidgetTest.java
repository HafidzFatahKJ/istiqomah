package id.rutinpips.app;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertTrue;

import android.app.AlarmManager;
import android.appwidget.AppWidgetManager;
import android.content.Context;
import android.view.View;
import android.widget.ProgressBar;
import android.widget.TextView;
import java.time.LocalDate;
import org.json.JSONArray;
import org.json.JSONObject;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.RuntimeEnvironment;
import org.robolectric.shadow.api.Shadow;
import org.robolectric.shadows.ShadowAlarmManager;
import org.robolectric.shadows.ShadowAppWidgetManager;
import org.robolectric.annotation.Config;

@RunWith(RobolectricTestRunner.class)
@Config(sdk = 34, application = android.app.Application.class)
public class TodayWidgetTest {

    private final Context context = RuntimeEnvironment.getApplication();

    private String data(long now, int done, int total) throws Exception {
        return new JSONObject()
            .put("salat", new JSONArray().put(new JSONArray().put(now - 1000).put("Dzuhur 11:45")).put(new JSONArray().put(now + 1000).put("Ashar 15:10")))
            .put("days", new JSONObject().put(LocalDate.now().toString(), new JSONArray().put(done).put(total)))
            .toString();
    }

    @Test
    public void memilihSalatBerikutnyaDanHabitHariIni() throws Exception {
        long now = System.currentTimeMillis();
        TodayWidget.Content content = TodayWidget.read(data(now, 5, 12), LocalDate.now(), now);
        assertEquals("Ashar 15:10", content.salat);
        assertEquals("Habit 5 dari 12", content.habit);
        assertEquals("Alhamdulillah, semua habit selesai", TodayWidget.read(data(now, 12, 12), LocalDate.now(), now).habit);
        // Data lama atau rusak tidak boleh membuat widget gagal tampil.
        assertTrue(TodayWidget.read(data(now, 5, 12), LocalDate.now().plusDays(1), now + 2000).habit.startsWith("Buka aplikasi"));
        assertTrue(TodayWidget.read("rusak", LocalDate.now(), now).salat.startsWith("Buka aplikasi"));
    }

    @Test
    public void tampilDiLayarUtama() throws Exception {
        AppWidgetManager manager = AppWidgetManager.getInstance(context);
        ShadowAppWidgetManager shadow = Shadow.extract(manager);
        int id = shadow.createWidget(TodayWidget.class, R.layout.widget);
        TodayWidget.save(context, data(System.currentTimeMillis() + 60_000, 5, 12));
        View view = new TodayWidget().build(context, 250, 150).apply(context, new android.widget.FrameLayout(context));
        assertTrue(shadow.getViewFor(id) != null);
        assertEquals("Habit 5 dari 12", ((TextView) view.findViewById(R.id.widget_habit)).getText().toString());
        assertEquals(5, ((ProgressBar) view.findViewById(R.id.widget_bar)).getProgress());
        assertTrue(((ShadowAlarmManager) Shadow.extract(context.getSystemService(AlarmManager.class))).getScheduledAlarms().size() > 0);
    }

    private JSONArray row(String id, int count, int target, String note, long from, String kind) throws Exception {
        return new JSONArray().put(id).put(id).put(count).put(target).put(10).put(note).put(from).put(kind);
    }

    @Test
    public void ketukanMencentangSalatHabitDanTugas() throws Exception {
        long now = System.currentTimeMillis();
        String day = LocalDate.now().toString(), next = LocalDate.now().plusDays(1).toString();
        JSONObject data = new JSONObject(data(now + 60_000, 0, 3));
        data.put("rows", new JSONObject()
            .put(day, new JSONArray().put(row("subuh", 0, 1, "04:10", now - 1000, "s")).put(row("isya", 0, 1, "19:13", now + 60_000, "s")).put(row("lari", 10, 30, "menit", 0, "h")).put(row("agenda-a", 0, 0, "09:00", 0, "j")).put(row("tugas-t", 0, 1, "Terlambat", 0, "t")))
            .put(next, new JSONArray().put(row("tugas-t", 0, 1, "Terlambat", 0, "t"))));
        TodayWidget.save(context, data.toString());
        for (String id : new String[] {"subuh", "isya", "lari", "agenda-a", "tugas-t"})
            new TodayWidget().onReceive(context, new android.content.Intent(TodayWidget.TAP).putExtra("id", id).putExtra("day", day));
        new TodayWidget().onReceive(context, new android.content.Intent(TodayWidget.TAP).putExtra("id", "lari").putExtra("day", next)); // hari lain diabaikan

        String saved = WidgetData.text(context);
        assertEquals("Habit 1 dari 3", TodayWidget.read(saved, LocalDate.now(), now).habit);
        assertTrue(WidgetData.rows(saved, LocalDate.now(), "s").get(0).done());
        assertTrue(!WidgetData.rows(saved, LocalDate.now(), "s").get(1).done()); // belum waktunya
        assertEquals("20 dari 30 menit", WidgetData.rows(saved, LocalDate.now(), "h").get(0).detail());
        assertTrue(WidgetData.rows(saved, LocalDate.now(), "t").get(0).done());
        assertEquals(0, WidgetData.rows(saved, LocalDate.now().plusDays(1), "t").size());
        JSONArray done = Reminders.takeDone(context);
        assertEquals(3, done.length()); // dibaca aplikasi saat dibuka
        assertEquals(20, done.getJSONObject(1).getInt("count"));

        // Daftarnya tergambar, dan pintu yang diketuk terbuka.
        WidgetRows.Factory list = new WidgetRows.Factory(context, "jt");
        list.onDataSetChanged();
        assertEquals(2, list.getCount());
        View line = list.getViewAt(1).apply(context, new android.widget.FrameLayout(context));
        assertEquals("tugas-t", ((TextView) line.findViewById(R.id.row_title)).getText().toString());
        View today = new TodayWidget().build(context, 250, 320).apply(context, new android.widget.FrameLayout(context));
        assertEquals("Subuh, sudah dikerjakan", today.findViewById(R.id.door_1).getContentDescription());
        assertEquals(View.VISIBLE, today.findViewById(R.id.widget_list).getVisibility());
        View small = new TodayWidget().build(context, 110, 40).apply(context, new android.widget.FrameLayout(context));
        assertEquals(View.GONE, small.findViewById(R.id.widget_doors).getVisibility());
        View plan = new PlanWidget().build(context, 250, 150).apply(context, new android.widget.FrameLayout(context));
        assertEquals(View.VISIBLE, plan.findViewById(R.id.widget_list).getVisibility());

        View brief = new PlanWidget().build(context, 250, 40).apply(context, new android.widget.FrameLayout(context));
        assertEquals("1 jadwal", ((TextView) brief.findViewById(R.id.widget_date)).getText().toString()); // tugasnya sudah selesai

        // Aplikasi dikunci: namanya tidak ikut, dan alasannya disebutkan.
        TodayWidget.save(context, data.put("rows", new JSONObject()).toString());
        plan = new PlanWidget().build(context, 250, 150).apply(context, new android.widget.FrameLayout(context));
        assertTrue(((TextView) plan.findViewById(R.id.plan_empty)).getText().toString().contains("dikunci"));
    }
}
