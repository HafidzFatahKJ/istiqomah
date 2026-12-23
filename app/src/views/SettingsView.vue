<script setup>
import { computed, ref } from 'vue'
import CityPicker from '../components/CityPicker.vue'
import { hijriText } from '../lib/hijri'
import { dateText, fromKey } from '../lib/logic'
import { lastScheduled } from '../lib/online'
import { CURRENCIES, connected, now, online, setAutoSalat, setLock, state, sync, syncError, syncing } from '../lib/store'

const emit = defineEmits(['open'])
const message = ref('')
const lockNote = ref('')
const last = computed(() => lastScheduled(online.value.schedule))
const date = (value) => dateText(value, { day: 'numeric', month: 'short', year: 'numeric' })
const status = computed(() => (syncing.value ? 'Sedang memperbarui data...' : connected.value ? 'Tersambung internet' : 'Tanpa internet'))

async function lock(event) {
  const wanted = event.target.checked
  const result = await setLock(wanted)
  event.target.checked = state.settings.lock
  lockNote.value = result === 'none' && wanted ? 'HP ini belum memakai kunci layar. Pasang PIN, pola, atau sidik jari di pengaturan Android dulu.' : result === 'no' ? 'Belum berhasil diperiksa. Coba lagi.' : ''
}
async function remind(event) {
  const allowed = await setAutoSalat(event.target.checked).catch(() => false)
  message.value = allowed ? '' : 'Pengingat belum aktif. Izinkan notifikasi untuk Istiqomah di pengaturan Android.'
}
</script>

<template>
  <div class="stack">
    <div class="back"><button class="btn alt step" aria-label="Kembali ke Lainnya" @click="emit('open', 'more')">&lsaquo;</button><h1>Pengaturan</h1></div>
    <p v-if="message" class="card down" role="alert">{{ message }}</p>

    <section class="card">
      <h2>Jadwal salat</h2>
      <p v-if="!online.city">Pilih kotamu supaya jam salat muncul di Hari ini.</p>
      <CityPicker />
      <template v-if="last">
          <label class="item" :class="{ on: state.settings.autoSalat }"><input class="hidden-input" type="checkbox" :checked="state.settings.autoSalat" @change="remind" /><i class="box" aria-hidden="true"></i><span class="label">Ingatkan setiap waktu salat<br /><span class="soft">Jamnya mengikuti jadwal kotamu.</span></span></label>
        <p v-if="state.settings.autoSalat" class="soft">Buka aplikasi minimal sebulan sekali supaya pengingat terus berjalan.</p>
      </template>
    </section>

    <section class="card">
      <h2>Tampilan</h2>
      <label class="field"><span>Warna</span>
        <select v-model="state.settings.theme"><option value="auto">Mengikuti HP</option><option value="light">Siang (terang)</option><option value="dark">Malam (gelap)</option></select>
      </label>
      <label class="field"><span>Animasi</span>
        <select v-model="state.settings.motion"><option value="auto">Menyesuaikan HP</option><option value="full">Lengkap</option><option value="light">Ringan</option></select>
        <span class="soft">Pilih Ringan jika HP terasa lambat.</span>
      </label>
      <label class="field"><span>Mata uang PnL</span>
        <select v-model="state.currency"><option v-for="code in CURRENCIES" :key="code">{{ code }}</option></select>
        <span class="soft">Angka yang sudah dicatat tidak ikut dihitung ulang.</span>
      </label>
      <label class="field"><span>Sesuaikan tanggal Hijriah</span>
        <select v-model.number="state.settings.hijriShift"><option :value="-2">Mundur 2 hari</option><option :value="-1">Mundur 1 hari</option><option :value="0">Sudah sesuai</option><option :value="1">Maju 1 hari</option><option :value="2">Maju 2 hari</option></select>
        <span class="soft">Hari ini: {{ hijriText(now, state.settings.hijriShift) }}. Samakan dengan pengumuman Kemenag.</span>
      </label>
    </section>

    <section class="card">
      <h2>Kunci aplikasi</h2>
      <label class="item" :class="{ on: state.settings.lock }"><input class="hidden-input" type="checkbox" :checked="state.settings.lock" @change="lock" /><i class="box" aria-hidden="true"></i><span class="label">Minta sidik jari atau kunci layar<span class="sub">Saat aplikasi dibuka, atau setelah ditinggalkan lebih dari 1 menit.</span></span></label>
      <p v-if="lockNote" class="down" role="alert">{{ lockNote }}</p>
      <p class="soft small">Kunci ini hanya menutup layar aplikasi. File cadangan Excel dan widget tidak ikut terkunci.</p>
    </section>

    <section class="card">
      <h2>Internet</h2>
      <p role="status"><i class="dot" :class="{ up: connected, busy: syncing }" aria-hidden="true"></i> {{ status }}</p>
      <p class="soft">Saat ada internet, jadwal salat, hari libur, dan kurs diperbarui sendiri. Tanpa internet, data yang sudah tersimpan tetap bisa dipakai.</p>
      <p v-if="syncError" class="down" role="alert">{{ syncError }}</p>
      <p>{{ online.updated ? `Terakhir diperbarui ${date(new Date(online.updated))}` : 'Belum pernah diperbarui' }}<span v-if="last" class="soft"><br />Jadwal salat tersimpan sampai {{ date(fromKey(last)) }}</span></p>
      <button class="btn alt wide" :disabled="!connected || syncing" @click="sync({ force: true })">Perbarui sekarang</button>
      <p class="soft">Habit, keuangan, jurnal, dan lokasimu tetap di HP ini. Yang dikirim hanya kode kota dan bulan ke myQuran dan Tanggal Merah, permintaan kurs ke Frankfurter, serta nomor surah, ayat, dan halaman ke EQuran.id dan Quran Foundation saat kamu membuka tafsir, murottal, atau huruf mushaf.</p>
      <p class="soft">Adzan bawaan: "Beautiful adhan" oleh Adam-synagda, Wikimedia Commons, CC0.</p>
    </section>
  </div>
</template>
