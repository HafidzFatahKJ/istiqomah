package id.rutinpips.app

import org.junit.Assert.assertEquals
import org.junit.Test
import kotlin.math.PI

class CompassTest {
    private fun heading(turn: Double, pitch: Double, roll: Double, screen: Int) =
        Compass.heading(floatArrayOf(turn, pitch, roll), screen).let { Math.round(it[0] as Double) % 360 to it[1] }

    private fun floatArrayOf(vararg degrees: Double) = FloatArray(degrees.size) { (degrees[it] * PI / 180).toFloat() }

    @Test
    fun turnsAnglesIntoCompassDegrees() {
        assertEquals(295L to false, heading(-65.0, 0.0, 0.0, 0)) // Android memakai -180 sampai 180
        assertEquals(90L to false, heading(90.0, 44.0, -44.0, 0))
        assertEquals(0L to false, heading(-90.0, 0.0, 0.0, 90)) // layar diputar mendatar
        assertEquals(10L to true, heading(10.0, -80.0, 0.0, 0))
    }
}
