package id.rutinpips.app

import android.content.Context

/** Simpanan teks aplikasi. Data versi 4.2 disalin satu kali, dan aslinya tidak pernah diubah atau dihapus. */
class Storage(context: Context) {
    private val prefs = context.getSharedPreferences("istiqomah", Context.MODE_PRIVATE)

    init {
        if (!prefs.getBoolean(COPIED, false)) {
            val old = context.getSharedPreferences("CapacitorStorage", Context.MODE_PRIVATE)
            val edit = prefs.edit().putBoolean(COPIED, true)
            for (key in OLD_KEYS) old.getString(key, null)?.let { edit.putString(key, it) }
            // Semua atau tidak sama sekali. Jika gagal, aplikasi tidak boleh lanjut dengan data kosong.
            check(edit.commit()) { "Data versi sebelumnya gagal disalin" }
        }
    }

    fun read(key: String): String? = prefs.getString(key, null)
    fun write(key: String, value: String) = check(prefs.edit().putString(key, value).commit()) { "Data gagal disimpan" }
    fun remove(key: String) = check(prefs.edit().remove(key).commit()) { "Data gagal dihapus" }

    private companion object {
        const val COPIED = "sudah-disalin-dari-4"
        val OLD_KEYS = listOf("rutin-pips", "istiqomah-sebelum-pulih", "istiqomah-online")
    }
}
