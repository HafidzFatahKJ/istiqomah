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
        View view = shadow.getViewFor(id);
        assertEquals("Habit 5 dari 12", ((TextView) view.findViewById(R.id.widget_habit)).getText().toString());
        assertEquals(5, ((ProgressBar) view.findViewById(R.id.widget_bar)).getProgress());
        assertTrue(((ShadowAlarmManager) Shadow.extract(context.getSystemService(AlarmManager.class))).getScheduledAlarms().size() > 0);
    }
}
