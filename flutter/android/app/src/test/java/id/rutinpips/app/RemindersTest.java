package id.rutinpips.app;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertTrue;

import android.app.AlarmManager;
import android.app.Notification;
import android.app.NotificationManager;
import android.content.Context;
import android.content.Intent;
import java.io.File;
import java.nio.file.Files;
import java.time.LocalDate;
import java.time.ZoneId;
import org.json.JSONArray;
import org.json.JSONObject;
import org.junit.Before;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.RuntimeEnvironment;
import org.robolectric.annotation.Config;
import org.robolectric.shadow.api.Shadow;
import org.robolectric.shadows.ShadowAlarmManager;
import org.robolectric.shadows.ShadowNotificationManager;

@RunWith(RobolectricTestRunner.class)
@Config(sdk = 34, application = android.app.Application.class)
public class RemindersTest {

    private Context context;
    private NotificationManager manager;

    @Before
    public void start() {
        context = RuntimeEnvironment.getApplication();
        manager = context.getSystemService(NotificationManager.class);
    }

    private JSONObject item(String id, long at, String sound) throws Exception {
        return new JSONObject().put("id", id).put("at", at).put("title", id).put("body", "isi").put("action", "Sudah").put("sound", sound).put("soundName", sound);
    }

    /** Memasang pengingat yang jatuh tempo semenit lalu, lalu membunyikan alarmnya. */
    private Notification ring(String id, String sound, boolean sticky) throws Exception {
        long now = System.currentTimeMillis();
        Reminders.schedule(context, new JSONArray().put(item(id, now - 60_000, sound)).put(item("nanti", now + 3_600_000, "lonceng")), new JSONArray().put(id).put("nanti"), sticky);
        context.getSharedPreferences("pengingat", 0).edit().putLong("last", now - 120_000).commit();
        new ReminderReceiver().onReceive(context, new Intent(Reminders.FIRE));
        return shown(id);
    }

    private Notification shown(String id) {
        return ((ShadowNotificationManager) Shadow.extract(manager)).getNotification(id, 1);
    }

    private void send(String action, String id) {
        new ReminderReceiver().onReceive(context, new Intent(action).putExtra("id", id));
    }

    private static String today() {
        return LocalDate.now(ZoneId.systemDefault()).toString();
    }

    @Test
    public void adzanMunculMenetapDenganTombol() throws Exception {
        Notification notification = ring("subuh", "adzan", true);
        assertNotNull(notification);
        assertTrue((notification.flags & Notification.FLAG_ONGOING_EVENT) != 0);
        assertEquals("Sudah", notification.actions[0].title.toString());
        assertNotNull(notification.deleteIntent);
        assertTrue(manager.getNotificationChannel(notification.getChannelId()).getSound().toString().endsWith("/raw/adzan"));
        assertTrue(context.getResources().getIdentifier("adzan", "raw", context.getPackageName()) != 0);
        assertTrue(context.getResources().getIdentifier("lonceng", "raw", context.getPackageName()) != 0);
    }

    @Test
    public void diusapMunculLagiSampaiSelesai() throws Exception {
        ring("subuh", "adzan", true);
        manager.cancel("subuh", 1);
        send(Reminders.KEEP, "subuh");
        assertNotNull(shown("subuh"));
        send(Reminders.DONE, "subuh");
        assertNull(shown("subuh"));
        send(Reminders.KEEP, "subuh");
        assertNull(shown("subuh"));
        JSONArray done = Reminders.takeDone(context);
        assertEquals("subuh", done.getJSONObject(0).getString("id"));
        assertEquals(LocalDate.now().toString(), done.getJSONObject(0).getString("day"));
        assertEquals(0, Reminders.takeDone(context).length());
    }

    @Test
    public void tidakMenetapBolehDiusap() throws Exception {
        Notification notification = ring("lari", "lonceng", false);
        assertFalse((notification.flags & Notification.FLAG_ONGOING_EVENT) != 0);
        manager.cancel("lari", 1);
        send(Reminders.KEEP, "lari");
        assertNull(shown("lari"));
    }

    @Test
    public void dicentangDiAplikasiMenghapusNotifikasi() throws Exception {
        ring("lari", "lonceng", true);
        Reminders.skip(context, today(), new JSONArray().put("lari"));
        assertNull(shown("lari"));
        assertNull(ring("lari", "lonceng", true)); // tidak muncul lagi pada hari yang sama
    }

    @Test
    public void ditundaSejamLaluMunculLagi() throws Exception {
        assertEquals(1, ring("lari", "lonceng", true).actions.length); // habit tanpa tombol tunda
        assertEquals("Tunda 1 jam", ring("tugas-1", "lonceng", true).actions[1].title.toString());
        send(Reminders.LATER, "tugas-1");
        assertNull(shown("tugas-1"));
        // Jadwal diganti saat aplikasi dibuka, dan yang ditunda tetap ada.
        Reminders.schedule(context, new JSONArray(), new JSONArray().put("tugas-1"), true);
        assertEquals(1, ((ShadowAlarmManager) Shadow.extract(context.getSystemService(AlarmManager.class))).getScheduledAlarms().size());
        android.content.SharedPreferences store = context.getSharedPreferences("pengingat", 0);
        JSONObject later = new JSONObject(store.getString("later", ""));
        assertTrue(Math.abs(later.getJSONObject("tugas-1").getLong("later") - System.currentTimeMillis() - 3_600_000) < 5000);
        later.getJSONObject("tugas-1").put("later", System.currentTimeMillis() - 1000);
        store.edit().putString("later", later.toString()).commit();
        send(Reminders.FIRE, null);
        assertNotNull(shown("tugas-1"));
        assertEquals("{}", store.getString("later", ""));
        // Selesai: pengingat hari-H juga hilang walau aplikasi tidak dibuka.
        long now = System.currentTimeMillis();
        Reminders.schedule(context, new JSONArray().put(item("tugas-1", now + 3_600_000, "lonceng")), new JSONArray().put("tugas-1"), true);
        send(Reminders.DONE, "tugas-1");
        assertEquals("[]", store.getString("items", ""));
    }

    @Test
    public void munculLagiSetelahHpDinyalakan() throws Exception {
        ring("subuh", "adzan", true);
        manager.cancelAll();
        new ReminderReceiver().onReceive(context, new Intent(Intent.ACTION_BOOT_COMPLETED));
        assertNotNull(shown("subuh"));
    }

    @Test
    public void hanyaAlarmTerdekatDipasang() throws Exception {
        ring("subuh", "adzan", true);
        AlarmManager alarms = context.getSystemService(AlarmManager.class);
        assertEquals(1, ((ShadowAlarmManager) Shadow.extract(alarms)).getScheduledAlarms().size());
        Reminders.schedule(context, new JSONArray(), new JSONArray(), true);
        assertEquals(0, ((ShadowAlarmManager) Shadow.extract(alarms)).getScheduledAlarms().size());
        assertNull(shown("subuh")); // habitnya dihapus
    }

    @Test
    public void pengingatMingguanMencariHariBerikutnya() throws Exception {
        long monday = LocalDate.of(2026, 12, 14).atTime(12, 0).atZone(ZoneId.systemDefault()).toInstant().toEpochMilli();
        JSONObject item = new JSONObject().put("days", new JSONArray().put("1")).put("hour", 6).put("minute", 30);
        assertEquals(LocalDate.of(2026, 12, 21).atTime(6, 30).atZone(ZoneId.systemDefault()).toInstant().toEpochMilli(), Reminders.next(item, monday));
    }

    @Test
    public void setiapSuaraPunyaSaluranSendiri() throws Exception {
        assertNull(manager.getNotificationChannel(ring("a", "senyap", true).getChannelId()).getSound());
        assertTrue(manager.getNotificationChannel(ring("b", "file:hilang.mp3", true).getChannelId()).getSound().toString().endsWith("/raw/lonceng"));
        if (File.separatorChar != '/') return; // FileProvider tidak mengenali jalur Windows
        File file = new File(Reminders.folder(context), "1.mp3");
        file.getParentFile().mkdirs();
        Files.write(file.toPath(), new byte[] { 1 });
        assertTrue(manager.getNotificationChannel(ring("c", "file:1.mp3", true).getChannelId()).getSound().toString().startsWith("content://id.rutinpips.app.fileprovider/"));
    }
}
