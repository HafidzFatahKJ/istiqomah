package id.rutinpips.app

import android.app.Application
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import org.json.JSONObject
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.RuntimeEnvironment
import org.robolectric.annotation.Config
import org.xmlpull.v1.XmlPullParser
import java.io.File

/** Pembaruan dari 4.2: data, widget, dan file cadangan. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34], application = Application::class)
class UpgradeTest {
    private val context: Context = RuntimeEnvironment.getApplication()

    @Test
    fun largeDataFrom42ArrivesUnchanged() {
        val sample = JSONObject(File("../../test/samples/hasil-4.2.json").readText())
        val sets = sample.getJSONArray("sets")
        for (i in 0 until sets.length()) {
            val data = sets.getJSONObject(i).getJSONObject("data").put("version", 3).put("catatan", "Syukur 🌙\n\"kutip\" <b> بِسْمِ").toString()
            val online = sample.getJSONObject("online").toString()
            context.getSharedPreferences("istiqomah", Context.MODE_PRIVATE).edit().clear().commit()
            val old = context.getSharedPreferences("CapacitorStorage", Context.MODE_PRIVATE)
            old.edit().putString("rutin-pips", data).putString("istiqomah-online", online).putString("istiqomah-sebelum-pulih", data).commit()
            val storage = Storage(context)
            assertEquals(data, storage.read("rutin-pips"))
            assertEquals(data, storage.read("istiqomah-sebelum-pulih"))
            assertEquals(online, storage.read("istiqomah-online"))
            assertEquals(data, old.getString("rutin-pips", null))
        }
    }

    @Test
    fun widgetAndReminderKeepTheirNames() {
        // Android mengenali widget yang sudah terpasang dari nama kelas ini.
        val widget = ComponentName("id.rutinpips.app", "id.rutinpips.app.TodayWidget")
        assertNotNull(context.packageManager.getReceiverInfo(widget, 0))
        val provider = AppWidgetManager.getInstance(context).installedProviders.firstOrNull { it.provider == widget }
        if (provider != null) assertEquals(R.layout.widget, provider.initialLayout)
        val replaced = Intent(Intent.ACTION_MY_PACKAGE_REPLACED).setPackage(context.packageName)
        assertEquals(listOf("id.rutinpips.app.ReminderReceiver"), context.packageManager.queryBroadcastReceivers(replaced, 0).map { it.activityInfo.name })
    }

    @Test
    fun sharesOnlyTheLatestBackup() {
        val first = BackupChannel.save(context, "lama.xlsx", byteArrayOf(1))
        val file = BackupChannel.save(context, "../istiqomah-cadangan.xlsx", byteArrayOf(1, 2, 3))
        assertFalse(first.exists())
        assertEquals(File(context.cacheDir, "cadangan"), file.parentFile)
        assertArrayEquals(byteArrayOf(1, 2, 3), file.readBytes())
        // FileProvider tidak bisa dijalankan di Windows karena garis miring path-nya, jadi izinnya diperiksa dari berkasnya.
        val paths = context.resources.getXml(R.xml.file_paths)
        val shared = mutableListOf<String>()
        while (paths.next() != XmlPullParser.END_DOCUMENT) {
            if (paths.eventType == XmlPullParser.START_TAG && paths.name == "cache-path") shared += paths.getAttributeValue(null, "path")
        }
        assertEquals(listOf("cadangan/"), shared)
    }
}
