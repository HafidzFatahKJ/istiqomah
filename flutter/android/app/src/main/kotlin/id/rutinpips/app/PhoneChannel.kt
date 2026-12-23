package id.rutinpips.app

import android.app.ActivityManager
import android.net.ConnectivityManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.net.Network
import android.net.NetworkCapabilities
import android.os.Build
import android.view.WindowManager
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricManager.Authenticators.BIOMETRIC_WEAK
import androidx.biometric.BiometricManager.Authenticators.DEVICE_CREDENTIAL
import androidx.biometric.BiometricPrompt
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** Kunci aplikasi, widget, sambungan internet, dan besar memori HP. */
class PhoneChannel(private val activity: FlutterFragmentActivity) {
    private val network by lazy { activity.getSystemService(ConnectivityManager::class.java) }
    private val location = LocationFinder(activity)
    private var channel: MethodChannel? = null
    private var watching = false

    private val changes = object : ConnectivityManager.NetworkCallback() {
        override fun onCapabilitiesChanged(network: Network, capabilities: NetworkCapabilities) = tell(capabilities.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET))
        override fun onLost(network: Network) = tell(false)
    }
    private var told: Boolean? = null

    fun attach(messenger: BinaryMessenger) {
        channel = MethodChannel(messenger, "istiqomah/hp").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "verify" -> verify(result)
                    "hide" -> hide(call.arguments<Boolean>() == true).also { result.success(null) }
                    "folder" -> result.success(activity.filesDir.path)
                    "buzz" -> buzz(call.arguments<Int>()!!).also { result.success(null) }
                    "locate" -> location.find(result)
                    "widget" -> TodayWidget.save(activity, call.arguments<String>()!!).also { result.success(null) }
                    "small" -> result.success(small())
                    "page" -> (activity as MainActivity).run { result.success(page.orEmpty()); page = null }
                    "watchNetwork" -> result.success(connected()).also { watch() }
                    else -> result.notImplemented()
                }
            }
        }
    }

    /** Hasil: "ok", "no" jika dibatalkan, atau "none" jika HP tidak memakai kunci layar. */
    private fun verify(result: MethodChannel.Result) {
        val ways = BIOMETRIC_WEAK or DEVICE_CREDENTIAL // PIN atau pola HP sebagai cadangan
        val state = BiometricManager.from(activity).canAuthenticate(ways)
        if (state == BiometricManager.BIOMETRIC_ERROR_NONE_ENROLLED || state == BiometricManager.BIOMETRIC_ERROR_NO_HARDWARE) return result.success("none")
        try {
            val prompt = BiometricPrompt(activity, ContextCompat.getMainExecutor(activity), object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(success: BiometricPrompt.AuthenticationResult) = result.success("ok")
                override fun onAuthenticationError(code: Int, message: CharSequence) = result.success(if (code == BiometricPrompt.ERROR_NO_DEVICE_CREDENTIAL) "none" else "no")
            })
            prompt.authenticate(BiometricPrompt.PromptInfo.Builder().setTitle("Buka Istiqomah").setSubtitle("Gunakan sidik jari, wajah, atau kunci layar HP").setAllowedAuthenticators(ways).build())
        } catch (error: RuntimeException) {
            result.success("no")
        }
    }

    /** Menyembunyikan isi aplikasi dari daftar aplikasi terakhir. */
    private fun hide(on: Boolean) {
        if (Build.VERSION.SDK_INT >= 33) activity.setRecentsScreenshotEnabled(!on)
        else if (on) activity.window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        else activity.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
    }

    private fun buzz(length: Int) {
        activity.getSystemService(Vibrator::class.java)?.vibrate(VibrationEffect.createOneShot(length.toLong(), VibrationEffect.DEFAULT_AMPLITUDE))
    }

    /** RAM 3 GB ke bawah. Animasi latar dimatikan supaya ringan. */
    private fun small(): Boolean {
        val info = ActivityManager.MemoryInfo()
        activity.getSystemService(ActivityManager::class.java).getMemoryInfo(info)
        return info.totalMem < 3_300_000_000L
    }

    private fun connected() = network.getNetworkCapabilities(network.activeNetwork)?.hasCapability(NetworkCapabilities.NET_CAPABILITY_INTERNET) == true

    private fun watch() {
        told = connected()
        if (watching) return
        network.registerDefaultNetworkCallback(changes)
        watching = true
    }

    /** Dikirim hanya saat berubah, karena Android sering mengulang kabar yang sama. */
    private fun tell(on: Boolean) = activity.runOnUiThread {
        if (told == on) return@runOnUiThread
        told = on
        channel?.invokeMethod("network", on)
    }

    fun close() {
        location.close()
        if (watching) network.unregisterNetworkCallback(changes)
        watching = false
    }
}
