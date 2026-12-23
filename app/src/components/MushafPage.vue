<script setup>
import { computed, nextTick, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { loadFont, loadPage, surahName } from '../lib/quran'
import { SURAHS } from '../lib/quran-index'

// Satu halaman mushaf Madinah: isi setiap baris sama dengan cetakannya.
const props = defineProps({ page: Number, active: String })
const emit = defineEmits(['verse', 'font'])
const data = ref([])
const family = ref('') // kosong = memakai huruf di dalam aplikasi
const ready = ref(false)
const short = ref([]) // baris pendek ditengahkan, tidak direntangkan
const box = ref()
let wanted = 0

const lines = computed(() => {
  let text = 0
  return data.value.map((parts) => ({ kind: typeof parts[0][0] === 'number' ? 'text' : parts[0][0], parts, at: typeof parts[0][0] === 'number' ? text++ : -1 }))
})

async function show() {
  const page = props.page
  wanted = page
  ready.value = false
  const font = loadFont(page).catch(() => '')
  // Huruf yang sudah tersimpan siap dalam sekejap. Jika perlu diunduh, halaman tampil dulu dengan huruf pengganti.
  const [quick, found] = await Promise.all([Promise.race([font, new Promise((done) => setTimeout(done, 300, ''))]), loadPage(page)])
  if (wanted !== page) return
  family.value = quick
  data.value = found
  await fit()
  const name = quick || (await font)
  if (wanted !== page) return
  emit('font', !!name)
  if (name === family.value) return
  family.value = name
  await fit()
}

/** Ukuran huruf dipilih supaya baris terpanjang tepat selebar layar. */
async function fit() {
  const page = wanted
  if (!family.value) await document.fonts.load("20px 'Scheherazade New'", 'ب').catch(() => {})
  short.value = []
  ready.value = false
  await nextTick()
  if (!box.value || wanted !== page) return
  box.value.style.setProperty('--size', '20px')
  const widths = [...box.value.querySelectorAll('.row')].map((row) => row.getBoundingClientRect().width)
  const widest = Math.max(...widths)
  if (!(widest > 0)) return
  box.value.style.setProperty('--size', `${Math.floor(((box.value.clientWidth - 2) / widest) * 200) / 10}px`)
  short.value = widths.map((width) => width < widest * (family.value ? 0.8 : 0.6))
  ready.value = true
}
let width = 0
const observer = new ResizeObserver(([{ contentRect }]) => {
  if (width && contentRect.width !== width && data.value.length) fit()
  width = contentRect.width
})
onMounted(() => observer.observe(box.value))
onBeforeUnmount(() => {
  wanted = -1
  observer.disconnect()
})
watch(() => props.page, show, { immediate: true })
</script>

<template>
  <div ref="box" class="mushaf" :class="{ plain: !family, ready }" :style="{ '--mushaf': family || `'Scheherazade New'` }" lang="ar" dir="rtl">
    <template v-for="(line, index) in lines" :key="`${page}.${index}`">
      <div v-if="line.kind === 'h'" class="title"><span aria-hidden="true">سُورَةُ {{ SURAHS[line.parts[0][1] - 1][1] }}</span><span class="sr" lang="id">Surah {{ surahName(line.parts[0][1]) }}</span></div>
      <div v-else-if="line.kind === 'b'" class="basmala">بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيْمِ</div>
      <div v-else class="text" :class="{ center: short[line.at] || page < 3 }"><span class="row"><template v-for="(part, at) in line.parts" :key="at">{{ at ? ' ' : '' }}<span class="part" :class="{ on: active === `${part[0]}:${part[1]}` }" @click="emit('verse', part[0], part[1])">{{ family ? part[2] : part[3] }}</span></template></span></div>
    </template>
  </div>
</template>

<style scoped>
.mushaf { min-height: 480px; overflow: hidden; visibility: hidden; font-family: var(--mushaf), 'Scheherazade New', serif; font-size: var(--size, 20px); line-height: 1.95; }
.mushaf.ready { visibility: visible; }
.plain { line-height: 2.3; }
.text { white-space: nowrap; }
.row { display: inline-block; }
.ready .text:not(.center) .row { display: block; white-space: normal; text-align: justify; text-align-last: justify; }
.center { text-align: center; }
.part { border-radius: 6px; cursor: pointer; }
.part.on { background: var(--tint); color: var(--accent); }
.title, .basmala { display: grid; place-items: center; font-family: 'Scheherazade New', serif; font-size: 22px; line-height: 1.7; text-align: center; }
.title { margin: 6px 0; border: 2px solid var(--gold); border-radius: 8px; background: var(--tint); }
</style>
