package id.rutinpips.app

import android.Manifest
import android.app.NotificationManager
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import android.provider.Settings
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.app.NotificationManagerCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.io.IOException
import java.lang.ref.WeakReference
import java.util.concurrent.Executors

/** Penghubung pengingat dan suara. Jadwalnya sendiri ada di Reminders.java, sama dengan versi 4.2. */
class ReminderChannel(private val activity: FlutterFragmentActivity) {
    private val work = Executors.newSingleThreadExecutor() // berurutan, supaya jadwal terakhir yang dipakai
    private var channel: MethodChannel? = null
    private var player: MediaPlayer? = null
    private var asking: MethodChannel.Result? = null
    private var picking: MethodChannel.Result? = null

    // Harus didaftarkan sebelum layar tampil, jadi dibuat bersama Activity.
    private val permission = activity.registerForActivityResult(ActivityResultContracts.RequestPermission()) {
        asking?.success(enabled())
        asking = null
    }
    private val document = activity.registerForActivityResult(ActivityResultContracts.OpenDocument()) { uri ->
        val result = picking ?: return@registerForActivityResult
        picking = null
        if (uri == null) result.success(null) else run(result) { copy(uri) } // menyalin bisa lama jika filenya di Google Drive
    }

    fun attach(messenger: BinaryMessenger) {
        channel = MethodChannel(messenger, "istiqomah/pengingat").apply { setMethodCallHandler(::handle) }
        current = WeakReference(this)
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "schedule" -> run(result) {
                val plan = JSONObject(call.arguments<String>()!!)
                Reminders.schedule(activity, plan.getJSONArray("items"), plan.getJSONArray("keep"), plan.optBoolean("sticky", true))
                null
            }
            "skip" -> run(result) {
                val settled = JSONObject(call.arguments<String>()!!)
                Reminders.skip(activity, settled.getString("day"), settled.optJSONArray("ids") ?: JSONArray())
                null
            }
            "takeDone" -> run(result) { Reminders.takeDone(activity).toString() }
            "allow" -> if (Build.VERSION.SDK_INT >= 33 && !enabled() && asking == null) {
                asking = result
                permission.launch(Manifest.permission.POST_NOTIFICATIONS)
            } else result.success(enabled())
            "openSettings" -> {
                activity.startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.fromParts("package", activity.packageName, null)))
                result.success(null)
            }
            "pickSound" -> {
                stopPlayer()
                picking?.success(null)
                picking = result
                try {
                    document.launch(arrayOf("audio/*"))
                } catch (error: RuntimeException) {
                    picking = null
                    result.error("suara", "HP ini tidak punya aplikasi untuk memilih file.", null)
                }
            }
            "removeSound" -> {
                stopPlayer()
                val sound = call.arguments<String>()!!
                if (sound.startsWith("file:")) {
                    File(Reminders.folder(activity), File(sound.substring(5)).name).delete()
                    activity.getSystemService(NotificationManager::class.java).deleteNotificationChannel("suara-$sound")
                }
                result.success(null)
            }
            "play" -> play(call.arguments<String>()!!, result)
            "stop" -> {
                stopPlayer()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun run(result: MethodChannel.Result, task: () -> Any?) = work.execute {
        val answer = runCatching(task)
        activity.runOnUiThread { answer.fold({ result.success(it) }, { result.error("pengingat", it.message, null) }) }
    }

    private fun enabled() = NotificationManagerCompat.from(activity).areNotificationsEnabled()

    /** Menyalin file pilihan ke dalam aplikasi, supaya tetap ada walau aslinya dihapus. */
    private fun copy(uri: Uri): Map<String, String> {
        val resolver = activity.contentResolver
        // Nama hanya keterangan, jadi boleh gagal dibaca.
        val name = runCatching {
            resolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { if (it.moveToFirst()) it.getString(0) else null }
        }.getOrNull() ?: "Suara pilihan"
        val dot = name.lastIndexOf('.')
        val type = if (dot > 0) name.substring(dot).replace(Regex("[^.A-Za-z0-9]"), "") else ""
        val file = File(Reminders.folder(activity), "${System.currentTimeMillis()}$type")
        file.parentFile?.mkdirs()
        var big = false
        try {
            (resolver.openInputStream(uri) ?: throw IOException("kosong")).use { input ->
                file.outputStream().use { output ->
                    val buffer = ByteArray(16384)
                    var total = 0L
                    while (true) {
                        val count = input.read(buffer)
                        if (count <= 0) break
                        total += count
                        big = total > MAX_SOUND
                        if (big) throw IOException("besar")
                        output.write(buffer, 0, count)
                    }
                }
            }
        } catch (error: Exception) {
            file.delete()
            error(if (big) "File terlalu besar. Pilih file di bawah 15 MB." else "File tidak bisa dibuka. Coba pilih file lain.")
        }
        // Dicoba dulu, supaya file yang bukan audio tidak membuat pengingat tanpa suara.
        val test = MediaPlayer()
        try {
            test.setDataSource(file.path)
            test.prepare()
        } catch (error: Exception) {
            file.delete()
            error("HP ini tidak bisa memutar file itu. Coba file MP3.")
        } finally {
            test.release()
        }
        return mapOf("id" to "file:${file.name}", "name" to if (dot > 0) name.substring(0, dot) else name)
    }

    /** Memutar contoh suara. Kabar "ended" dikirim saat selesai. */
    private fun play(sound: String, result: MethodChannel.Result) {
        stopPlayer()
        val uri = Reminders.sound(activity, sound) ?: return result.success(null)
        val next = MediaPlayer()
        player = next
        try {
            next.setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).build())
            next.setDataSource(activity, uri)
            next.setOnCompletionListener { ended() }
            next.prepare()
            next.start()
            result.success(null)
        } catch (error: Exception) {
            stopPlayer()
            result.error("suara", "Suara tidak bisa diputar.", null)
        }
    }

    private fun stopPlayer() {
        player?.release()
        player = null
    }

    /** Dipanggil juga saat aplikasi ditinggalkan. */
    fun ended() {
        if (player == null) return
        stopPlayer()
        channel?.invokeMethod("ended", null)
    }

    fun close() {
        stopPlayer()
        work.shutdown() // jadwal yang sudah antre tetap dipasang
        if (current.get() === this) current = WeakReference(null)
    }

    companion object {
        private const val MAX_SOUND = 15_000_000L
        private var current = WeakReference<ReminderChannel>(null)

        /** Memberi tahu aplikasi yang sedang terbuka bahwa tombol di notifikasi ditekan. */
        @JvmStatic
        fun notifyDone() {
            current.get()?.channel?.invokeMethod("done", null)
        }
    }
}
