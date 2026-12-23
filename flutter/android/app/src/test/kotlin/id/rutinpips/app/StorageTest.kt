package id.rutinpips.app

import android.app.Application
import android.content.Context
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config

@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], application = Application::class)
class StorageTest {
    private val context: Context = RuntimeEnvironment.getApplication()
    private val old = context.getSharedPreferences("CapacitorStorage", Context.MODE_PRIVATE)

    @Test
    fun copiesOldDataOnceAndKeepsTheOriginal() {
        old.edit().putString("rutin-pips", "data 4.2").putString("istiqomah-online", "jadwal").commit()
        val storage = Storage(context)
        assertEquals("data 4.2", storage.read("rutin-pips"))
        assertEquals("jadwal", storage.read("istiqomah-online"))
        assertNull(storage.read("istiqomah-sebelum-pulih"))

        storage.write("rutin-pips", "data 5.0")
        storage.remove("istiqomah-online")
        val reopened = Storage(context)
        assertEquals("data 5.0", reopened.read("rutin-pips")) // tidak ditimpa data lama
        assertNull(reopened.read("istiqomah-online"))
        assertEquals("data 4.2", old.getString("rutin-pips", null)) // asli tetap utuh
        assertEquals("jadwal", old.getString("istiqomah-online", null))
    }

    @Test
    fun newInstallStartsEmpty() = assertNull(Storage(context).read("rutin-pips"))
}
