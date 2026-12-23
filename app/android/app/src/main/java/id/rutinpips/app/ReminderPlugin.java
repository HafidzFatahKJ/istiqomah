package id.rutinpips.app;

import android.Manifest;
import android.app.Activity;
import android.app.NotificationManager;
import android.content.Intent;
import android.database.Cursor;
import android.media.AudioAttributes;
import android.media.MediaPlayer;
import android.net.Uri;
import android.os.Build;
import android.provider.OpenableColumns;
import android.provider.Settings;
import androidx.activity.result.ActivityResult;
import androidx.core.app.NotificationManagerCompat;
import com.getcapacitor.JSArray;
import com.getcapacitor.JSObject;
import com.getcapacitor.Plugin;
import com.getcapacitor.PluginCall;
import com.getcapacitor.PluginMethod;
import com.getcapacitor.annotation.ActivityCallback;
import com.getcapacitor.annotation.CapacitorPlugin;
import com.getcapacitor.annotation.Permission;
import com.getcapacitor.annotation.PermissionCallback;
import java.io.File;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.lang.ref.WeakReference;
import org.json.JSONArray;

@CapacitorPlugin(name = "Reminder", permissions = @Permission(alias = "display", strings = { Manifest.permission.POST_NOTIFICATIONS }))
public class ReminderPlugin extends Plugin {

    private static final long MAX_SOUND = 15_000_000;
    private static WeakReference<ReminderPlugin> current = new WeakReference<>(null);
    private MediaPlayer player;

    @Override
    public void load() {
        current = new WeakReference<>(this);
    }

    /** Memberi tahu aplikasi yang sedang terbuka bahwa tombol di notifikasi ditekan. */
    static void notifyDone() {
        ReminderPlugin plugin = current.get();
        if (plugin != null) plugin.notifyListeners("done", new JSObject());
    }

    @PluginMethod
    public void schedule(PluginCall call) {
        Reminders.schedule(getContext(), call.getArray("items", new JSArray()), call.getArray("keep", new JSArray()), Boolean.TRUE.equals(call.getBoolean("sticky", true)));
        call.resolve();
    }

    @PluginMethod
    public void skip(PluginCall call) {
        Reminders.skip(getContext(), call.getString("day", ""), call.getArray("ids", new JSArray()));
        call.resolve();
    }

    @PluginMethod
    public void takeDone(PluginCall call) {
        JSONArray done = Reminders.takeDone(getContext());
        call.resolve(new JSObject().put("done", done));
    }

    @PluginMethod
    public void allow(PluginCall call) {
        if (Build.VERSION.SDK_INT >= 33 && !enabled()) requestPermissionForAlias("display", call, "allowed");
        else allowed(call);
    }

    @PermissionCallback
    private void allowed(PluginCall call) {
        call.resolve(new JSObject().put("allowed", enabled()));
    }

    private boolean enabled() {
        return NotificationManagerCompat.from(getContext()).areNotificationsEnabled();
    }

    /** Halaman aplikasi di pengaturan HP: izin notifikasi dan baterai. */
    @PluginMethod
    public void openSettings(PluginCall call) {
        getActivity().startActivity(new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", getContext().getPackageName(), null)));
        call.resolve();
    }

    @PluginMethod
    public void pickSound(PluginCall call) {
        stopPlayer();
        startActivityForResult(call, new Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("audio/*"), "picked");
    }

    @ActivityCallback
    private void picked(PluginCall call, ActivityResult result) {
        if (call == null) return;
        Uri uri = result.getResultCode() == Activity.RESULT_OK && result.getData() != null ? result.getData().getData() : null;
        if (uri == null) {
            call.resolve();
            return;
        }
        // Menyalin bisa makan waktu jika filenya ada di Google Drive.
        new Thread(() -> copy(call, uri)).start();
    }

    private void copy(PluginCall call, Uri uri) {
        String name = "Suara pilihan";
        try (Cursor cursor = getContext().getContentResolver().query(uri, new String[] { OpenableColumns.DISPLAY_NAME }, null, null, null)) {
            if (cursor != null && cursor.moveToFirst() && cursor.getString(0) != null) name = cursor.getString(0);
        } catch (RuntimeException ignored) {
            // Nama hanya keterangan.
        }
        int dot = name.lastIndexOf('.');
        String type = dot > 0 ? name.substring(dot).replaceAll("[^.A-Za-z0-9]", "") : "";
        File file = new File(Reminders.folder(getContext()), System.currentTimeMillis() + type);
        file.getParentFile().mkdirs();
        try (InputStream in = getContext().getContentResolver().openInputStream(uri); OutputStream out = new FileOutputStream(file)) {
            byte[] buffer = new byte[16384];
            long total = 0;
            for (int count; (count = in.read(buffer)) > 0;) {
                total += count;
                if (total > MAX_SOUND) throw new IOException("besar");
                out.write(buffer, 0, count);
            }
        } catch (IOException | RuntimeException error) {
            file.delete();
            call.reject("besar".equals(error.getMessage()) ? "File terlalu besar. Pilih file di bawah 15 MB." : "File tidak bisa dibuka. Coba pilih file lain.");
            return;
        }
        // Dicoba dulu, supaya file yang bukan audio tidak membuat pengingat tanpa suara.
        MediaPlayer test = new MediaPlayer();
        try {
            test.setDataSource(file.getPath());
            test.prepare();
        } catch (IOException | RuntimeException error) {
            file.delete();
            call.reject("HP ini tidak bisa memutar file itu. Coba file MP3.");
            return;
        } finally {
            test.release();
        }
        call.resolve(new JSObject().put("id", "file:" + file.getName()).put("name", dot > 0 ? name.substring(0, dot) : name));
    }

    @PluginMethod
    public void removeSound(PluginCall call) {
        stopPlayer();
        String sound = call.getString("id", "");
        if (sound.startsWith("file:")) {
            new File(Reminders.folder(getContext()), new File(sound.substring(5)).getName()).delete();
            getContext().getSystemService(NotificationManager.class).deleteNotificationChannel("suara-" + sound);
        }
        call.resolve();
    }

    /** Memutar contoh suara. Acara "ended" dikirim saat selesai. */
    @PluginMethod
    public void play(PluginCall call) {
        stopPlayer();
        Uri uri = Reminders.sound(getContext(), call.getString("id", ""));
        if (uri == null) {
            call.resolve();
            return;
        }
        MediaPlayer next = new MediaPlayer();
        synchronized (this) {
            player = next;
        }
        try {
            next.setAudioAttributes(new AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).build());
            next.setDataSource(getContext(), uri);
            next.setOnCompletionListener((done) -> {
                stopPlayer();
                notifyListeners("ended", new JSObject());
            });
            next.prepare();
            next.start();
            call.resolve();
        } catch (IOException | RuntimeException error) {
            stopPlayer();
            call.reject("Suara tidak bisa diputar.");
        }
    }

    @PluginMethod
    public void stop(PluginCall call) {
        stopPlayer();
        call.resolve();
    }

    private synchronized void stopPlayer() {
        if (player != null) player.release();
        player = null;
    }

    @Override
    protected void handleOnPause() {
        stopPlayer();
        notifyListeners("ended", new JSObject());
    }
}
