<script setup>
import { computed, nextTick, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import MushafPage from '../components/MushafPage.vue'
import PixelIcon from '../components/PixelIcon.vue'
import ReadSettings from '../components/ReadSettings.vue'
import VerseSheet from '../components/VerseSheet.vue'
import { dayKey } from '../lib/logic'
import { audioError, paused, play, playing, stop, togglePause } from '../lib/murottal'
import { ARABIC, PAGES, juzOf, khatamState, loadPage, loadSurah, surahName } from '../lib/quran'
import { SURAHS } from '../lib/quran-index'
import { khatam, now, readTo, state } from '../lib/store'

const props = defineProps({ go: Object }) // { mode, surah, ayat, page, peek }
const emit = defineEmits(['open'])
const quran = state.settings.quran
const mode = ref(props.go?.mode ?? 'ayat')
const surah = ref(props.go?.surah ?? 1)
const ayat = ref(props.go?.ayat ?? 1) // ayat yang sedang terlihat
const page = ref(props.go?.page ?? 1)
const verses = ref(null)
const chosen = ref(null)
const setting = ref(false)
const real = ref(true) // huruf mushaf asli sudah tampil
const peek = !!props.go?.peek // sekadar melihat, tidak mengubah posisi bacaan terakhir
const active = computed(() => (playing.value ? `${playing.value.surah}:${playing.value.ayat}` : ''))
const marked = computed(() => new Set(state.marks.map(({ id }) => id)))
const progress = computed(() => khatam.value && khatamState(khatam.value, dayKey(now.value)))
const title = computed(() => (mode.value === 'ayat' ? surahName(surah.value) : `Halaman ${page.value}`))
const detail = computed(() => (mode.value === 'ayat' ? `${SURAHS[surah.value - 1][2]}, ${SURAHS[surah.value - 1][3]} ayat` : `${surahName(surah.value)}, juz ${juzOf(surah.value, ayat.value)}`))

function remember() {
  if (!peek) quran.last = { surah: surah.value, ayat: ayat.value, page: page.value }
}
const article = (number) => document.getElementById(`ayat-${number}`)
/** Tinggi ayat yang belum tampil hanya perkiraan, jadi posisinya dirapikan beberapa kali. */
async function jump(number) {
  await nextTick()
  if (number <= 1) return window.scrollTo(0, 0)
  for (let turn = 0; turn < 5; turn++) {
    article(number)?.scrollIntoView({ block: 'start' })
    await new Promise((done) => setTimeout(done, 40))
  }
}
async function openSurah(number, verse = 1) {
  const list = await loadSurah(number)
  surah.value = number
  ayat.value = verse
  verses.value = list
  page.value = list[verse - 1][3]
  remember()
  await jump(verse)
}
/** keep: ayat yang sedang dipilih tetap diingat jika memang ada di halaman ini. */
async function openPage(number, keep = false) {
  if (number < 1 || number > PAGES) return
  const parts = (await loadPage(number)).flat().filter((item) => typeof item[0] === 'number')
  page.value = number
  if (!keep || !parts.some(([s, a]) => s === surah.value && a === ayat.value)) [surah.value, ayat.value] = parts[0]
  remember()
  window.scrollTo(0, 0)
}
function change(next) {
  if (mode.value === next) return
  mode.value = quran.mode = next
  if (next === 'ayat') openSurah(surah.value, ayat.value)
  else openPage(page.value, true)
}

let timer
function scrolled() {
  clearTimeout(timer)
  timer = setTimeout(() => {
    if (mode.value !== 'ayat' || !verses.value) return
    // Pencarian biner: ayat pertama yang masih terlihat di bagian atas layar.
    let low = 1
    let high = verses.value.length
    while (low < high) {
      const middle = (low + high) >> 1
      if (article(middle)?.getBoundingClientRect().bottom > 90) high = middle
      else low = middle + 1
    }
    ayat.value = low
    page.value = verses.value[low - 1][3]
    remember()
  }, 250)
}
// Geser: mushaf dibaca dari kanan, jadi halaman berikutnya ditarik dari kiri ke kanan.
let touch = null
function grab({ touches }) {
  touch = touches.length === 1 ? [touches[0].clientX, touches[0].clientY] : null
}
function release({ changedTouches }) {
  if (!touch) return
  const x = changedTouches[0].clientX - touch[0]
  const y = changedTouches[0].clientY - touch[1]
  touch = null
  if (Math.abs(x) > 60 && Math.abs(x) > Math.abs(y) * 2) openPage(page.value + (x > 0 ? 1 : -1))
}

// Tampilan mengikuti ayat yang sedang diputar.
watch(playing, async (verse, before) => {
  if (!verse || !before) return
  if (mode.value === 'halaman') {
    const at = (await loadSurah(verse.surah))[verse.ayat - 1][3]
    if (at !== page.value) openPage(at)
  } else if (verse.surah !== surah.value) openSurah(verse.surah, verse.ayat)
  else article(verse.ayat)?.scrollIntoView({ block: 'center', behavior: 'smooth' })
})
onMounted(() => {
  if (mode.value === 'ayat') openSurah(surah.value, ayat.value)
  else openPage(page.value, true)
  window.addEventListener('scroll', scrolled, { passive: true })
})
onBeforeUnmount(() => {
  clearTimeout(timer)
  window.removeEventListener('scroll', scrolled)
  stop()
})
</script>

<template>
  <div class="stack">
    <div class="back"><button class="btn alt step" aria-label="Kembali ke Al-Qur'an" @click="emit('open', 'quran')">&lsaquo;</button><div class="grow"><h1>{{ title }}</h1><p class="soft">{{ detail }}</p></div><button class="btn alt step" aria-label="Tampilan dan qari" @click="setting = true"><PixelIcon name="roda" class="icon" /></button></div>
    <div class="segment" role="group" aria-label="Cara membaca"><button v-for="[id, name] in [['ayat', 'Per ayat'], ['halaman', 'Per halaman']]" :key="id" :class="{ on: mode === id }" :aria-pressed="mode === id" @click="change(id)">{{ name }}</button></div>

    <template v-if="mode === 'ayat'">
      <section v-if="verses" class="card verses" :style="{ '--size': `${quran.size}px` }">
        <p v-if="surah !== 1 && surah !== 9" class="arab basmala" lang="ar" dir="rtl">بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيْمِ</p>
        <article v-for="(verse, index) in verses" :id="`ayat-${index + 1}`" :key="`${surah}:${index}`" :class="{ on: active === `${surah}:${index + 1}` }" @click="chosen = [surah, index + 1]">
          <p class="arab" lang="ar" dir="rtl">{{ verse[0] }} <span class="mark">﴿{{ ARABIC(index + 1) }}﴾</span></p>
          <p v-if="quran.latin" class="soft">{{ verse[1] }}</p>
          <p v-if="quran.arti">{{ verse[2] }}</p>
          <button class="link" :aria-label="`Pilihan ayat ${index + 1}`"><PixelIcon v-if="marked.has(`${surah}:${index + 1}`)" name="simpanan" class="icon" />Ayat {{ index + 1 }}</button>
        </article>
      </section>
      <p v-else class="soft">Menyiapkan ayat...</p>
      <div class="pair"><button class="btn alt" :disabled="surah === 1" @click="openSurah(surah - 1)">&lsaquo; {{ surah > 1 ? surahName(surah - 1) : 'Awal' }}</button><button class="btn alt" :disabled="surah === 114" @click="openSurah(surah + 1)">{{ surah < 114 ? surahName(surah + 1) : 'Akhir' }} &rsaquo;</button></div>
    </template>

    <template v-else>
      <section class="card sheet" @touchstart.passive="grab" @touchend.passive="release"><MushafPage :page="page" :active="active" @verse="(s, a) => (chosen = [s, a])" @font="real = $event" /></section>
      <p v-if="!real" class="soft small">Susunan barisnya sudah sesuai mushaf, tetapi hurufnya masih pengganti. Sambungkan internet untuk mengunduh huruf halaman ini.</p>
      <div class="pair"><button class="btn alt" :disabled="page === PAGES" @click="openPage(page + 1)">&lsaquo; Berikutnya</button><button class="btn alt" :disabled="page === 1" @click="openPage(page - 1)">Sebelumnya &rsaquo;</button></div>
      <button v-if="progress && page > progress.page" class="btn wide" @click="readTo(page)">Sudah dibaca sampai halaman {{ page }}</button>
    </template>

    <p v-if="audioError" class="card down" role="alert">{{ audioError }}</p>
    <div v-if="playing" class="player"><span class="label strong">{{ surahName(playing.surah) }} ayat {{ playing.ayat }}</span><button class="btn step" :aria-label="paused ? 'Lanjutkan' : 'Jeda'" @click="togglePause()"><PixelIcon :name="paused ? 'putar' : 'jeda'" class="icon" /></button><button class="btn alt step" aria-label="Hentikan murottal" @click="stop()">&times;</button></div>
    <button v-else class="btn alt wide" @click="play(quran.qari, surah, ayat)">Putar murottal dari ayat {{ ayat }}</button>

    <VerseSheet v-if="chosen" :surah="chosen[0]" :ayat="chosen[1]" @close="chosen = null" />
    <ReadSettings v-if="setting" @close="setting = false" />
  </div>
</template>

<style scoped>
.grow { flex: 1; min-width: 0; }
.icon { width: 18px; height: 18px; }
.verses { gap: 0; padding-block: 4px; }
article { display: grid; grid-template-columns: minmax(0, 1fr); gap: 10px; margin: 0 -8px; padding: 16px 8px 4px; border-radius: 12px; scroll-margin-top: 12px; content-visibility: auto; contain-intrinsic-size: auto 260px; cursor: pointer; }
article + article { border-top: 1px solid var(--line); }
article.on { background: var(--tint); }
.arab { font-size: var(--size); }
.basmala { padding: 12px 0 0; text-align: center; }
.mark { color: var(--tone-5); white-space: nowrap; }
.link { display: inline-flex; align-items: center; gap: 8px; justify-self: start; font-size: 13px; }
.sheet { margin: 0 -12px; padding: 10px 6px; }
.player { position: sticky; bottom: calc(80px + var(--bottom)); display: flex; align-items: center; gap: 8px; padding: 8px 8px 8px 16px; border: 1px solid var(--line); border-radius: 14px; background: var(--card); box-shadow: 0 4px 16px rgb(8 11 36 / 22%); }
.player .label { flex: 1; min-width: 0; }
</style>
