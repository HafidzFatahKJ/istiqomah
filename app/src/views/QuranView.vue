<script setup>
import { computed, ref } from 'vue'
import KhatamForm from '../components/KhatamForm.vue'
import PixelIcon from '../components/PixelIcon.vue'
import { dateText, dayKey, fromKey } from '../lib/logic'
import { PAGES, findSurah, juzStart, khatamState, loadSurah, surahName, verseName } from '../lib/quran'
import { SURAHS } from '../lib/quran-index'
import { khatam, now, state } from '../lib/store'

const emit = defineEmits(['open'])
const PARTS = [['surah', 'Surah'], ['juz', 'Juz'], ['page', 'Halaman'], ['marks', 'Tersimpan']]
const part = ref('surah')
const query = ref('')
const page = ref('')
const planning = ref(false)
const found = computed(() => findSurah(query.value))
const last = computed(() => state.settings.quran.last)
const progress = computed(() => khatam.value && khatamState(khatam.value, dayKey(now.value)))
const finished = computed(() => state.khatams.filter(({ end }) => end).map(({ end }) => end).sort())
const juz = Array.from({ length: 30 }, (_, index) => [index + 1, ...juzStart(index + 1)])
const long = (key) => dateText(fromKey(key), { day: 'numeric', month: 'short', year: 'numeric' })

/** Membuka bacaan. Cara membaca terakhir (per ayat atau per halaman) tetap dipakai. */
async function read(surah, ayat = 1, extra = {}) {
  const list = await loadSurah(surah).catch(() => null)
  emit('open', 'read', { mode: state.settings.quran.mode, surah, ayat, page: list?.[ayat - 1][3] ?? SURAHS[surah - 1][5], ...extra })
}
const openPage = (number) => emit('open', 'read', { mode: 'halaman', page: Math.min(PAGES, Math.max(1, Math.round(number))) })
</script>

<template>
  <div class="stack">
    <div class="back"><button class="btn alt step" aria-label="Kembali ke Ibadah" @click="emit('open', 'worship')">&lsaquo;</button><h1>Al-Qur'an</h1></div>

    <section v-if="last" class="card">
      <div><p class="soft small">Terakhir dibaca</p><h2>{{ verseName(last.surah, last.ayat) }}</h2><p class="soft">Halaman {{ last.page }}</p></div>
      <button class="btn wide" @click="emit('open', 'read', { mode: state.settings.quran.mode, ...last })">Lanjutkan membaca</button>
    </section>

    <section class="card">
      <div class="head"><h2>Target khatam</h2><button v-if="progress" class="link" @click="planning = true">Ubah</button></div>
      <template v-if="progress">
        <div class="bar" aria-hidden="true"><i :style="{ width: `${progress.percent}%` }"></i></div>
        <p><span class="strong">{{ progress.page }} dari {{ PAGES }} halaman</span><span class="soft"> ({{ progress.percent }}%)</span></p>
        <p v-if="progress.late" class="soft">Tanggal targetnya sudah lewat. Ubah tanggalnya supaya bacaan harianmu lebih ringan.</p>
        <p v-else-if="progress.todo" class="soft">Hari ini baca sampai halaman {{ progress.goal }}, tinggal {{ progress.todo }} halaman. Target selesai {{ long(khatam.due) }}.</p>
        <p v-else class="up">Target hari ini sudah tercapai.</p>
        <button class="btn alt wide" @click="openPage(progress.page + 1)">Baca halaman {{ progress.page + 1 }}</button>
      </template>
      <template v-else>
        <p class="soft">Tentukan tanggal selesai, lalu lihat berapa halaman yang perlu dibaca setiap hari.</p>
        <button class="btn alt wide" @click="planning = true">Buat target</button>
      </template>
      <p v-if="finished.length" class="soft small">Sudah khatam {{ finished.length }} kali, terakhir {{ long(finished.at(-1)) }}.</p>
    </section>

    <div class="segment" role="group" aria-label="Daftar"><button v-for="[id, name] in PARTS" :key="id" :class="{ on: part === id }" :aria-pressed="part === id" @click="part = id">{{ name }}</button></div>

    <section v-if="part === 'surah'" class="card">
      <label class="field"><span class="sr">Cari surah</span><input v-model="query" type="search" placeholder="Cari Yasin atau 2:255" autocomplete="off" /></label>
      <ul v-if="found.length" class="rows"><li v-for="{ surah, ayat, item } in found" :key="`${surah}:${ayat}`"><button class="item" @click="read(surah, ayat || 1)"><span class="badge number">{{ surah }}</span><span class="label"><span class="strong">{{ item[0] }}{{ ayat ? `: ${ayat}` : '' }}</span><span class="sub">{{ item[2] }}, {{ item[3] }} ayat</span></span><span class="end name" lang="ar" dir="rtl">{{ item[1] }}</span></button></li></ul>
      <p v-else class="soft">Tidak ditemukan. Coba nama lain, nomor surah, atau tulis seperti 2:255.</p>
    </section>

    <section v-else-if="part === 'juz'" class="card">
      <ul class="rows"><li v-for="[number, surah, ayat] in juz" :key="number"><button class="item" @click="read(surah, ayat)"><span class="badge number">{{ number }}</span><span class="label"><span class="strong">Juz {{ number }}</span><span class="sub">Mulai {{ surahName(surah) }} ayat {{ ayat }}</span></span></button></li></ul>
    </section>

    <form v-else-if="part === 'page'" class="card" @submit.prevent="page && openPage(page)">
      <label class="field"><span>Nomor halaman mushaf</span><input v-model.number="page" type="number" inputmode="numeric" min="1" :max="PAGES" :placeholder="`1 sampai ${PAGES}`" /></label>
      <button class="btn wide" :disabled="!page">Buka halaman</button>
    </form>

    <section v-else class="card">
      <ul v-if="state.marks.length" class="rows"><li v-for="item in state.marks" :key="item.id"><button class="item" @click="read(item.surah, item.ayat, { mode: 'ayat', peek: true })"><span class="badge"><PixelIcon name="simpanan" /></span><span class="label"><span class="strong">{{ verseName(item.surah, item.ayat) }}</span><span class="sub note">{{ item.note || 'Tanpa catatan' }}</span></span></button></li></ul>
      <p v-else class="soft">Belum ada ayat tersimpan. Saat membaca, ketuk sebuah ayat lalu pilih Simpan ayat.</p>
    </section>
    <KhatamForm v-if="planning" @close="planning = false" />
  </div>
</template>

<style scoped>
.number { font-weight: 700; }
.name { font: 22px/1.6 'Scheherazade New', serif; }
.note { display: -webkit-box; overflow: hidden; white-space: pre-line; -webkit-box-orient: vertical; -webkit-line-clamp: 2; }
.rows > li { content-visibility: auto; contain-intrinsic-size: auto 61px; }
.link { margin: -10px 0; }
</style>
