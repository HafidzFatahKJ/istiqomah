<script setup>
import { computed, ref } from 'vue'
import AppSheet from './AppSheet.vue'
import { dayKey } from '../lib/logic'
import { PAGES, khatamDue, khatamState } from '../lib/quran'
import { khatam, now, removeKhatam, startKhatam } from '../lib/store'

const emit = defineEmits(['close'])
const sheet = ref()
const today = dayKey(now.value)
const current = khatam.value
const due = ref(current && current.due >= today ? current.due : khatamDue(today, 30))
const from = ref(0)
const start = computed(() => Math.min(PAGES - 1, Math.max(0, Math.round(from.value || 0))))
const plan = computed(() => (due.value >= today ? khatamState({ log: {}, from: start.value, ...current, due: due.value }, today) : null))
const perDay = computed(() => plan.value && Math.ceil((PAGES - plan.value.page) / plan.value.left))
function save() {
  if (current) current.due = due.value
  else startKhatam(due.value, start.value)
  sheet.value.close()
}
function remove() {
  removeKhatam(current.id)
  sheet.value.close()
}
</script>

<template>
  <AppSheet ref="sheet" :title="current ? 'Ubah target khatam' : 'Target khatam'" @close="emit('close')">
    <form @submit.prevent="save">
      <div class="field"><span>Selesai dalam</span><div class="chips"><button v-for="length in [30, 60, 90, 180]" :key="length" type="button" class="chip" :class="{ on: due === khatamDue(today, length) }" :aria-pressed="due === khatamDue(today, length)" @click="due = khatamDue(today, length)">{{ length }} hari</button></div></div>
      <label class="field"><span>Tanggal selesai</span><input v-model="due" type="date" :min="today" required /></label>
      <label v-if="!current" class="field"><span>Halaman yang sudah dibaca</span><input v-model.number="from" type="number" inputmode="numeric" min="0" :max="PAGES - 1" /><span class="soft small">Isi 0 jika mulai dari awal.</span></label>
      <p v-if="plan" class="strong">Sekitar {{ perDay }} halaman setiap hari.</p>
      <div class="actions"><button class="btn" :disabled="!plan">Simpan</button><button v-if="current" type="button" class="btn alt bad" @click="remove">Hapus</button></div>
    </form>
  </AppSheet>
</template>
