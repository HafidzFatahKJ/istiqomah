<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { loadDzikir } from '../lib/quran'
import { countDzikir, dzikirCounts, finishHabit, now, state } from '../lib/store'

const emit = defineEmits(['open'])
const PARTS = [['tasbih', 'Tasbih'], ['pagi', 'Pagi'], ['petang', 'Petang'], ['salat', 'Usai salat']]
const PHRASES = [['سُبْحَانَ اللهِ', 'Subhanallah'], ['الْحَمْدُ لِلَّهِ', 'Alhamdulillah'], ['اللهُ أَكْبَرُ', 'Allahu akbar'], ['لَا إِلَهَ إِلَّا اللهُ', 'La ilaha illallah'], ['أَسْتَغْفِرُ اللهَ', 'Astaghfirullah']]
const hour = now.value.getHours()
const part = ref(hour >= 3 && hour < 10 ? 'pagi' : hour >= 15 && hour < 19 ? 'petang' : 'tasbih')
const all = ref(null)
onMounted(async () => (all.value = await loadDzikir()))

const tasbih = state.settings.tasbih
const round = computed(() => Math.floor(tasbih.count / tasbih.target))
const buzz = (length) => navigator.vibrate?.(length)
function tap() {
  tasbih.count++
  buzz(tasbih.count % tasbih.target ? 15 : 250)
}
function pick(index) {
  tasbih.text = index
  tasbih.count = 0
}

const id = (index) => `${part.value}-${index}`
const items = computed(() => (all.value?.[part.value] ?? []).map((item, index) => ({ ...item, read: Math.min(item.count, dzikirCounts.value[id(index)] ?? 0) })))
const done = computed(() => items.value.filter((item) => item.read >= item.count).length)
function add(index) {
  const item = items.value[index]
  if (item.read >= item.count) return
  countDzikir(id(index), item.read + 1)
  buzz(item.read + 1 >= item.count ? 120 : 15)
  if (done.value === items.value.length && part.value !== 'salat') finishHabit(`Dzikir ${part.value}`)
}
function restart() {
  state.settings.dzikir = { ...state.settings.dzikir, counts: Object.fromEntries(Object.entries(dzikirCounts.value).filter(([key]) => !key.startsWith(part.value))) }
}
watch(part, () => window.scrollTo(0, 0))
</script>

<template>
  <div class="stack">
    <div class="back"><button class="btn alt step" aria-label="Kembali ke Ibadah" @click="emit('open', 'worship')">&lsaquo;</button><h1>Dzikir</h1></div>
    <div class="segment" role="group" aria-label="Jenis dzikir"><button v-for="[key, name] in PARTS" :key="key" :class="{ on: part === key }" :aria-pressed="part === key" @click="part = key">{{ name }}</button></div>

    <template v-if="part === 'tasbih'">
      <button class="card tap" :aria-label="`Tambah hitungan ${PHRASES[tasbih.text][1]}, sekarang ${tasbih.count}`" @click="tap">
        <span class="arab" lang="ar" dir="rtl">{{ PHRASES[tasbih.text][0] }}</span><span>{{ PHRASES[tasbih.text][1] }}</span>
        <span class="count">{{ tasbih.count - (tasbih.count && tasbih.count % tasbih.target === 0 ? round - 1 : round) * tasbih.target }}</span>
        <span class="soft">dari {{ tasbih.target }}{{ round ? `, sudah ${round} putaran` : '' }}</span>
        <span class="soft small">Ketuk di mana saja pada kotak ini</span>
      </button>
      <div class="pair"><label class="field"><span>Target</span><select v-model.number="tasbih.target" @change="tasbih.count = 0"><option v-for="value in [33, 99, 100, 1000]" :key="value" :value="value">{{ value }} kali</option></select></label><button class="btn alt reset" :disabled="!tasbih.count" @click="tasbih.count = 0">Ulang dari 0</button></div>
      <div class="chips"><button v-for="(phrase, index) in PHRASES" :key="phrase[1]" class="chip" :class="{ on: tasbih.text === index }" :aria-pressed="tasbih.text === index" @click="pick(index)">{{ phrase[1] }}</button></div>
    </template>

    <template v-else-if="all">
      <section class="card">
        <div class="head"><h2>{{ done === items.length ? 'Alhamdulillah, selesai' : part === 'salat' ? 'Dzikir setelah salat' : `Dzikir ${part}` }}</h2><span class="strong num">{{ done }} dari {{ items.length }}</span></div>
        <div class="bar" aria-hidden="true"><i :style="{ width: `${(done / items.length) * 100}%` }"></i></div>
        <button v-if="items.some((item) => item.read)" class="link" @click="restart">Ulangi dari awal</button>
      </section>
      <section v-for="(item, index) in items" :key="id(index)" class="card" :class="{ finished: item.read >= item.count }">
        <h2>{{ item.title }}</h2>
        <p v-if="item.note" class="soft small">{{ item.note }}</p>
        <p class="arab" lang="ar" dir="rtl">{{ item.arab }}</p>
        <p class="soft">{{ item.latin }}</p>
        <p>{{ item.arti }}</p>
        <details><summary>Sumber</summary><p class="soft small">{{ item.source }}</p></details>
        <button class="btn wide" :class="{ alt: item.read >= item.count }" :disabled="item.read >= item.count" @click="add(index)">{{ item.read >= item.count ? 'Selesai' : item.count === 1 ? 'Sudah dibaca' : `Baca (${item.read} dari ${item.count})` }}</button>
      </section>
      <p class="soft small">Disusun dari kumpulan Dua and Dhikr oleh Fitrahive (lisensi MIT), dengan perbaikan penulisan. Jika bacaannya berbeda dari yang diajarkan gurumu, ikuti gurumu.</p>
    </template>
  </div>
</template>

<style scoped>
.tap { justify-items: center; gap: 4px; width: 100%; padding: 24px 16px; border-color: var(--accent); text-align: center; touch-action: manipulation; user-select: none; }
.tap .arab { text-align: center; font-size: 34px; line-height: 1.8; }
.count { font-size: 72px; font-weight: 750; line-height: 1.15; }
.reset { align-self: end; }
.arab { white-space: pre-line; }
.finished { border-color: var(--accent); }
.link { padding: 4px 0; }
summary { padding: 8px 0; color: var(--accent); font-weight: 650; cursor: pointer; }
</style>
