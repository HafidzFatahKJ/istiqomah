package id.rutinpips.app

import android.Manifest.permission.ACCESS_COARSE_LOCATION
import android.Manifest.permission.ACCESS_FINE_LOCATION
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationManager
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import androidx.activity.result.contract.ActivityResultContracts
import androidx.core.content.ContextCompat
import androidx.core.location.LocationManagerCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.plugin.common.MethodChannel

/** Lokasi HP sekali saja, untuk arah kiblat. Galat "izin" jika ditolak dan "lokasi" jika tidak ditemukan. */
class LocationFinder(private val activity: FlutterFragmentActivity) {
    private val manager by lazy { activity.getSystemService(LocationManager::class.java) }
    private val main = Handler(Looper.getMainLooper())
    private var waiting: MethodChannel.Result? = null
    private var signal: CancellationSignal? = null
    private val late = Runnable { finish(null) }

    // Harus didaftarkan sebelum layar tampil, jadi dibuat bersama Activity.
    private val permission = activity.registerForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) {
        if (allowed(ACCESS_COARSE_LOCATION)) search() else fail("izin")
    }

    private fun allowed(name: String) = ContextCompat.checkSelfPermission(activity, name) == PackageManager.PERMISSION_GRANTED

    fun find(result: MethodChannel.Result) {
        if (waiting != null) return result.error("lokasi", null, null)
        waiting = result
        if (allowed(ACCESS_COARSE_LOCATION)) search() else permission.launch(arrayOf(ACCESS_COARSE_LOCATION, ACCESS_FINE_LOCATION))
    }

    private fun search() {
        val providers = manager.getProviders(true).filter { it != LocationManager.PASSIVE_PROVIDER && (it != LocationManager.GPS_PROVIDER || allowed(ACCESS_FINE_LOCATION)) }
        if (providers.isEmpty()) return fail("lokasi")
        try {
            // Lokasi yang belum satu jam sudah cukup teliti untuk arah kiblat.
            val recent = providers.mapNotNull { manager.getLastKnownLocation(it) }.maxByOrNull { it.time }
            if (recent != null && System.currentTimeMillis() - recent.time < 3_600_000L) return finish(recent)
            val stop = CancellationSignal()
            signal = stop
            main.postDelayed(late, 20_000)
            for (name in providers) {
                LocationManagerCompat.getCurrentLocation(manager, name, stop, ContextCompat.getMainExecutor(activity)) { if (it != null && signal === stop) finish(it) }
            }
        } catch (error: SecurityException) {
            fail("izin")
        }
    }

    private fun finish(found: Location?) {
        if (found == null) return fail("lokasi")
        val result = take()
        result?.success(listOf(found.latitude, found.longitude))
    }

    private fun fail(code: String) {
        take()?.error(code, null, null)
    }

    private fun take(): MethodChannel.Result? {
        main.removeCallbacks(late)
        val stop = signal
        signal = null
        stop?.cancel()
        return waiting.also { waiting = null }
    }

    fun close() {
        take()
    }
}
