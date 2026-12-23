<script setup>
import { computed, onMounted, ref } from 'vue'
import AppSheet from './AppSheet.vue'
import { play } from '../lib/murottal'
import { loadSurah, loadTafsir, verseName } from '../lib/quran'
import { removeMark, saveMark, state } from '../lib/store'

const props = defineProps({ surah: Number, ayat: Number })
const emit = defineEmits(['close'])
const sheet = ref()
const verse = ref(null)
const id = `${props.surah}:${props.ayat}`
const mark = computed(() => state.marks.find((item) => item.id === id))
const noting = ref(false)
const note = ref('')
const tafsir = ref(null) // null = belum dibuka, 'load', 'fail', atau daftar paragraf
onMounted(async () => (verse.value = (await loadSurah(props.surah))[props.ayat - 1]))

async function explain() {
  tafsir.value = 'load'
  tafsir.value = await loadTafsir(props.surah, props.ayat).catch(() => 'fail')
}
function listen() {
  play(state.settings.quran.qari, props.surah, props.ayat)
  sheet.value.close()
}
function write() {
  note.value = mark.value?.note ?? ''
  noting.value = true
}
function saveNote() {
  saveMark(props.surah, props.ayat, note.value)
  noting.value = false
}
function unmark() {
  noting.value = false
  removeMark(id)
}
</script>

<template>
  <AppSheet ref="sheet" :title="verseName(surah, ayat)" @close="emit('close')">
    <div class="stack">
      <template v-if="verse"><p class="arab" lang="ar" dir="rtl">{{ verse[0] }}</p><p class="soft">{{ verse[1] }}</p><p>{{ verse[2] }}</p></template>
      <div class="actions">
        <button class="btn" @click="listen">Putar murottal</button>
        <button class="btn alt" @click="mark ? unmark() : saveMark(surah, ayat)">{{ mark ? 'Hapus simpanan' : 'Simpan ayat' }}</button>
      </div>
      <form v-if="noting" @submit.prevent="saveNote">
        <label class="field"><span>Catatan</span><textarea v-model="note" rows="3" maxlength="1000"></textarea></label>
        <button class="btn">Simpan catatan</button>
      </form>
      <div v-else><p v-if="mark?.note" class="note">{{ mark.note }}</p><button class="link" @click="write">{{ mark?.note ? 'Ubah catatan' : 'Tulis catatan' }}</button></div>
      <section>
        <button v-if="!tafsir" class="btn alt wide" @click="explain">Baca tafsir</button>
        <p v-else-if="tafsir === 'load'" class="soft" role="status">Mengunduh tafsir...</p>
        <template v-else-if="tafsir === 'fail'"><p class="soft" role="alert">Tafsir belum bisa diunduh. Sambungkan internet, lalu coba lagi.</p><button class="btn alt wide" @click="explain">Coba lagi</button></template>
        <template v-else><h3>Tafsir Kemenag</h3><p v-for="(text, index) in tafsir" :key="index">{{ text }}</p></template>
      </section>
    </div>
  </AppSheet>
</template>

<style scoped>
section { display: grid; grid-template-columns: minmax(0, 1fr); gap: 10px; }
.note { white-space: pre-line; }
</style>
