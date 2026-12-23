package id.rutinpips.app

import android.app.Activity
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.EventChannel
import kotlin.math.PI
import kotlin.math.abs

/** Arah atas layar dari utara. Sensornya hanya menyala saat layar kiblat terbuka. */
class Compass(private val activity: Activity) : EventChannel.StreamHandler, SensorEventListener {
    private val sensors by lazy { activity.getSystemService(SensorManager::class.java) }
    private var sink: EventChannel.EventSink? = null
    private val matrix = FloatArray(9)
    private val angles = FloatArray(3)

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        resume()
    }

    override fun onCancel(arguments: Any?) = close()

    fun resume() {
        if (sink == null) return
        val sensor = sensors.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR) ?: sensors.getDefaultSensor(Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR) ?: return // HP tanpa kompas
        sensors.unregisterListener(this)
        sensors.registerListener(this, sensor, SensorManager.SENSOR_DELAY_UI)
    }

    fun pause() {
        if (sink != null) sensors.unregisterListener(this)
    }

    fun close() {
        pause()
        sink = null
    }

    override fun onSensorChanged(event: SensorEvent) {
        SensorManager.getRotationMatrixFromVector(matrix, event.values.copyOf(minOf(event.values.size, 4)))
        SensorManager.getOrientation(matrix, angles)
        val screen = ContextCompat.getDisplayOrDefault(activity).rotation * 90 // layar yang diputar mendatar
        sink?.success(heading(angles, screen))
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    companion object {
        /** [arah 0 sampai 360, terlalu miring]. Sudut dari Android dalam radian: arah, angguk, guling. */
        fun heading(angles: FloatArray, screen: Int): List<Any> {
            val (turn, pitch, roll) = angles.map { it * 180 / PI }
            return listOf((turn + screen + 720) % 360, abs(pitch) > 45 || abs(roll) > 45)
        }
    }
}
