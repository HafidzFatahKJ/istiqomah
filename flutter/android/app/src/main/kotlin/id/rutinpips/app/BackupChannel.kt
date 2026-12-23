package id.rutinpips.app

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.IOException
import java.util.concurrent.Executors

/** Membagikan file cadangan dan gambar rekap ke aplikasi lain, dan membaca file pilihan pengguna. */
class BackupChannel(private val activity: FlutterFragmentActivity) {
    private val work = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var sharing: MethodChannel.Result? = null
    private var picking: MethodChannel.Result? = null
    private var listening = false

    /** Android memberi kabar ke sini hanya jika pengguna memilih tempat menyimpan. */
    private val chosen = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) = answer(true)
    }

    // Kabar pilihan bisa datang sedikit setelah menu Bagikan tertutup, jadi ditunggu sebentar.
    private val closed = Runnable { answer(false) }
    private val share = activity.registerForActivityResult(ActivityResultContracts.StartActivityForResult()) { main.postDelayed(closed, 800) }

    private val document = activity.registerForActivityResult(ActivityResultContracts.OpenDocument()) { uri ->
        val result = picking ?: return@registerForActivityResult
        picking = null
        if (uri == null) result.success(null) else run(result, { read(uri) }) { result.success(it) } // membaca bisa lama jika filenya di Google Drive
    }

    fun attach(messenger: BinaryMessenger) {
        if (!listening) {
            ContextCompat.registerReceiver(activity, chosen, IntentFilter(CHOSEN), ContextCompat.RECEIVER_NOT_EXPORTED)
            listening = true
        }
        MethodChannel(messenger, "istiqomah/cadangan").setMethodCallHandler { call, result ->
            when (call.method) {
                "share" -> {
                    val name = call.argument<String>("name")!!
                    val bytes = call.argument<ByteArray>("bytes")!!
                    val text = call.argument<String>("text").orEmpty()
                    run(result, { save(activity, name, bytes) }) { offer(it, text, result) }
                }
                "pick" -> {
                    picking?.success(null)
                    picking = result
                    try {
                        // Sebagian aplikasi penyimpanan tidak mengenali jenis file Excel.
                        document.launch(arrayOf(TYPE, "application/octet-stream"))
                    } catch (error: RuntimeException) {
                        picking = null
                        result.error("cadangan", "HP ini tidak punya aplikasi untuk memilih file.", null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun offer(file: File, text: String, result: MethodChannel.Result) {
        answer(false)
        sharing = result
        try {
            // Android 12 ke atas mengharuskan izin ubah, karena Android yang mengisi aplikasi pilihannya.
            val flags = PendingIntent.FLAG_UPDATE_CURRENT or if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0
            val tell = PendingIntent.getBroadcast(activity, 0, Intent(CHOSEN).setPackage(activity.packageName), flags)
            share.launch(Intent.createChooser(intent(activity, file, text), if (file.extension == "xlsx") "Simpan cadangan ke" else "Bagikan ke", tell.intentSender))
        } catch (error: RuntimeException) {
            sharing = null
            result.error("cadangan", "Menu Bagikan tidak bisa dibuka.", null)
        }
    }

    private fun answer(done: Boolean) {
        main.removeCallbacks(closed)
        sharing?.success(done)
        sharing = null
    }

    private fun read(uri: Uri): ByteArray = (activity.contentResolver.openInputStream(uri) ?: throw IOException("kosong")).use { input ->
        val output = ByteArrayOutputStream()
        val buffer = ByteArray(16384)
        while (output.size() <= MAX) { // satu bagian lebih dari batas, supaya aplikasi tahu filenya terlalu besar
            val count = input.read(buffer)
            if (count < 0) break
            output.write(buffer, 0, count)
        }
        output.toByteArray()
    }

    private fun <T> run(result: MethodChannel.Result, task: () -> T, then: (T) -> Unit) = work.execute {
        val outcome = runCatching(task)
        activity.runOnUiThread { outcome.fold(then) { result.error("cadangan", it.message, null) } }
    }

    fun close() {
        answer(false)
        if (listening) activity.unregisterReceiver(chosen)
        listening = false
        work.shutdown()
    }

    companion object {
        const val MAX = 20_000_000
        private const val TYPE = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
        private const val CHOSEN = "id.rutinpips.app.CADANGAN_DIPILIH"

        /** Salinan lama di cache dibuang dulu, karena isinya data pribadi. */
        fun save(context: Context, name: String, bytes: ByteArray): File {
            val folder = File(context.cacheDir, "cadangan")
            folder.deleteRecursively()
            if (!folder.mkdirs()) throw IOException("folder")
            return File(folder, File(name).name).apply { writeBytes(bytes) }
        }

        fun intent(context: Context, file: File, text: String = ""): Intent {
            val type = when (file.extension) { "png" -> "image/png"; "ics" -> "text/calendar"; else -> TYPE }
            val uri = FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", file)
            return Intent(Intent.ACTION_SEND).setType(type).putExtra(Intent.EXTRA_STREAM, uri).putExtra(Intent.EXTRA_TITLE, file.name).addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION).apply {
                clipData = ClipData.newRawUri(file.name, uri)
                if (text.isNotEmpty()) putExtra(Intent.EXTRA_TEXT, text)
            }
        }
    }
}
