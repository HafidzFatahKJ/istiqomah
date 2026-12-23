<script setup>
import { onBeforeUnmount, onMounted, ref } from 'vue'
import AppSheet from './AppSheet.vue'
import { QARI, stop } from '../lib/murottal'
import { PAGES, countFonts, downloadFonts, removeFonts } from '../lib/quran'
import { connected, state } from '../lib/store'

const emit = defineEmits(['close'])
const quran = state.settings.quran
const saved = ref(0)
const loading = ref(false)
const message = ref('')
let control
onMounted(async () => (saved.value = await countFonts()))
onBeforeUnmount(() => control?.abort())

async function download() {
  loading.value = true
  message.value = ''
  control = new AbortController()
  try {
    await downloadFonts((count) => (saved.value = count), control.signal)
  } catch {
    message.value = 'Unduhan terhenti. Yang sudah terunduh tetap tersimpan. Coba lagi saat internet lancar.'
  }
  loading.value = false
  saved.value = await countFonts()
}
async function clear() {
  await removeFonts()
  saved.value = 0
}
</script>

<template>
  <AppSheet title="Tampilan dan qari" @close="emit('close')">
    <div class="stack">
      <label class="field"><span>Ukuran huruf Arab per ayat</span><input v-model.number="quran.size" type="range" min="22" max="48" step="2" /></label>
      <p class="arab" lang="ar" dir="rtl" :style="{ fontSize: `${quran.size}px` }">اَلْحَمْدُ لِلّٰهِ رَبِّ الْعٰلَمِيْنَ</p>
      <label class="item" :class="{ on: quran.latin }"><input v-model="quran.latin" class="hidden-input" type="checkbox" /><i class="box" aria-hidden="true"></i><span class="label">Tampilkan bacaan latin</span></label>
      <label class="item" :class="{ on: quran.arti }"><input v-model="quran.arti" class="hidden-input" type="checkbox" /><i class="box" aria-hidden="true"></i><span class="label">Tampilkan terjemahan</span></label>
      <label class="field"><span>Qari murottal</span><select v-model="quran.qari" @change="stop()"><option v-for="[id, name] in QARI" :key="id" :value="id">{{ name }}</option></select><span class="soft small">Murottal diputar langsung dari internet.</span></label>
      <section class="field">
        <span>Huruf mushaf per halaman</span>
        <div class="bar" aria-hidden="true"><i :style="{ width: `${(saved / PAGES) * 100}%` }"></i></div>
        <p class="soft" role="status">{{ saved }} dari {{ PAGES }} halaman tersimpan. Halaman yang dibuka diunduh sendiri, sekitar 66 KB.</p>
        <p v-if="message" class="down" role="alert">{{ message }}</p>
        <button v-if="loading" type="button" class="btn alt" @click="control.abort()">Berhenti</button>
        <button v-else-if="saved < PAGES" type="button" class="btn alt" :disabled="!connected" @click="download">Unduh semua (sekitar 39 MB)</button>
        <button v-if="saved && !loading" type="button" class="link" @click="clear">Hapus huruf yang tersimpan</button>
      </section>
      <p class="soft small">Teks, terjemahan, dan tafsir: Kementerian Agama RI melalui EQuran.id. Huruf dan susunan mushaf: Kompleks Percetakan Al-Qur'an Raja Fahd melalui Quran Foundation. Huruf per ayat: Scheherazade New, SIL OFL 1.1.</p>
    </div>
  </AppSheet>
</template>
