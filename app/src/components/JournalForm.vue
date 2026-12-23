<script setup>
import { ref } from 'vue'
import AppSheet from './AppSheet.vue'
import PixelIcon from './PixelIcon.vue'
import { MOODS, dateText, fromKey } from '../lib/logic'
import { removeJournal, saveJournal, state } from '../lib/store'

const props = defineProps({ day: String })
const emit = defineEmits(['close'])
const sheet = ref()
const saved = state.journal[props.day]
const mood = ref(saved?.mood ?? 0)
const text = ref(saved?.text ?? '')
function save() {
  saveJournal(props.day, mood.value, text.value)
  sheet.value.close()
}
function remove() {
  removeJournal(props.day)
  sheet.value.close()
}
</script>

<template>
  <AppSheet ref="sheet" :title="`Jurnal ${dateText(fromKey(day), { weekday: 'long', day: 'numeric', month: 'short' })}`" @close="emit('close')">
    <form @submit.prevent="save">
      <fieldset class="field">
        <legend>Suasana hati</legend>
        <div class="moods"><button v-for="[name, icon, tone], index in MOODS" :key="name" type="button" :class="{ on: mood === index + 1 }" :style="{ '--tone': `var(--tone-${tone})` }" :aria-pressed="mood === index + 1" @click="mood = mood === index + 1 ? 0 : index + 1"><PixelIcon :name="icon" />{{ name }}</button></div>
      </fieldset>
      <label class="field"><span>Catatan</span><textarea v-model="text" rows="7" maxlength="5000" placeholder="Apa yang kamu syukuri hari ini?"></textarea></label>
      <div class="actions"><button class="btn" :disabled="!mood && !text.trim()">Simpan</button><button v-if="saved" type="button" class="btn alt bad" @click="remove">Hapus</button></div>
    </form>
  </AppSheet>
</template>

<style scoped>
.moods { display: grid; grid-template-columns: repeat(5, minmax(0, 1fr)); gap: 6px; }
.moods button { display: grid; justify-items: center; align-content: start; gap: 6px; min-height: 68px; padding: 10px 2px; border: 1px solid var(--line); border-radius: 12px; background: var(--bg); font-size: calc(12px * var(--cap)); font-weight: 600; line-height: 1.25; }
.moods svg { width: 24px; height: 24px; color: var(--tone); }
.moods .on { border-color: var(--accent); background: var(--tint); box-shadow: inset 0 0 0 1px var(--accent); }
</style>
