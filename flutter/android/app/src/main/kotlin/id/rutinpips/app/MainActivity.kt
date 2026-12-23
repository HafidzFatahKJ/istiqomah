package id.rutinpips.app

import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.View
import io.flutter.embedding.android.FlutterFragment
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

class MainActivity : FlutterFragmentActivity() {
    private val storage by lazy { Storage(applicationContext) }
    private val disk = Executors.newSingleThreadExecutor() // satu antrean, supaya tulisan terakhir yang tersimpan
    private val main = Handler(Looper.getMainLooper())
    private val reminders = ReminderChannel(this)
    private val phone = PhoneChannel(this)
    private val backup = BackupChannel(this)
    private val recitation = RecitationChannel(this)
    private val compass = Compass(this)

    /** Halaman yang diminta pengingat yang diketuk, diambil sekali oleh Flutter. */
    var page: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Tanpa efek memudar dari Android, karena pintu yang sama langsung dilanjutkan oleh opening.dart.
        if (Build.VERSION.SDK_INT >= 31) splashScreen.setOnExitAnimationListener { it.remove() }
        if (savedInstanceState == null) page = intent?.getStringExtra("page")
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        page = intent.getStringExtra("page")
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "istiqomah/simpanan").setMethodCallHandler { call, result ->
            disk.execute {
                val answer = runCatching {
                    when (call.method) {
                        "read" -> storage.read(call.arguments<String>()!!)
                        "write" -> storage.write(call.argument("key")!!, call.argument("value")!!).let { null }
                        "remove" -> storage.remove(call.arguments<String>()!!).let { null }
                        else -> error("Perintah tidak dikenal: ${call.method}")
                    }
                }
                main.post { answer.fold({ result.success(it) }, { result.error("simpanan", it.message, null) }) }
            }
        }
        reminders.attach(messenger)
        phone.attach(messenger)
        backup.attach(messenger)
        recitation.attach(messenger)
        EventChannel(messenger, "istiqomah/kompas").setStreamHandler(compass)
    }

    override fun onResume() {
        super.onResume()
        compass.resume()
    }

    override fun onPostResume() {
        super.onPostResume()
        // Tanpa ini, Android menggelapkan seluruh layar setelah ada ketukan dari keyboard fisik.
        findViewById<View>(FlutterFragment.FLUTTER_VIEW_ID)?.defaultFocusHighlightEnabled = false
    }

    override fun onPause() {
        compass.pause()
        reminders.ended()
        super.onPause()
    }

    override fun onDestroy() {
        disk.shutdown() // tulisan yang sudah antre tetap diselesaikan
        reminders.close()
        phone.close()
        backup.close()
        recitation.close()
        compass.close()
        super.onDestroy()
    }
}
