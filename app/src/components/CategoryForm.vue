<script setup>
import { ref } from 'vue'
import AppSheet from './AppSheet.vue'
import MoneyField from './MoneyField.vue'
import PixelIcon from './PixelIcon.vue'
import { CATEGORY_ICONS } from '../lib/pixel'
import { saveItem } from '../lib/store'

// list: 'categories' untuk habit, 'moneyCats' untuk uang.
const props = defineProps({ list: String, item: { type: Object, default: () => ({}) }, type: String })
const emit = defineEmits(['close'])
const sheet = ref()
const habit = props.list === 'categories'
const name = ref(props.item.name ?? '')
const icon = ref(props.item.icon ?? 'bintang')
const tone = ref(props.item.tone ?? 1)
const hidden = ref(props.item.hidden ?? false)
const limit = ref(props.item.limit || null)
const type = props.item.type ?? props.type
// Ibadah harus selalu ada, karena aturan berhalangan memakainya.
const fixed = habit && props.item.id === 'ibadah'

function save() {
  saveItem(props.list, { id: props.item.id, name: name.value.trim(), icon: icon.value, hidden: hidden.value, ...(habit ? { tone: tone.value } : { type, limit: limit.value ?? 0 }) })
  sheet.value.close()
}
</script>

<template>
  <AppSheet ref="sheet" :title="item.id ? 'Ubah kategori' : 'Kategori baru'" @close="emit('close')">
    <form @submit.prevent="save">
      <label class="field"><span>Nama</span><input v-model="name" required pattern=".*\S.*" maxlength="30" autocomplete="off" /></label>
      <MoneyField v-if="!habit && type === 'out'" v-model="limit" label="Batas belanja per bulan" optional hint="Kosongkan jika tidak perlu batas." />
      <fieldset class="field">
        <legend>Ikon</legend>
        <div class="grid"><label v-for="choice in [...new Set([item.icon, ...CATEGORY_ICONS])].filter(Boolean)" :key="choice" class="pick" :class="{ on: icon === choice }" :aria-label="`Ikon ${choice}`" :style="habit ? { '--tone': `var(--tone-${tone})` } : null"><input v-model="icon" class="hidden-input" type="radio" name="ikon" :value="choice" /><PixelIcon :name="choice" /></label></div>
      </fieldset>
      <fieldset v-if="habit" class="field">
        <legend>Warna</legend>
        <div class="grid"><label v-for="number in 8" :key="number" class="pick" :class="{ on: tone === number }" :aria-label="`Warna ${number}`"><input v-model="tone" class="hidden-input" type="radio" name="warna" :value="number" /><i :style="{ background: `var(--tone-${number})` }"></i></label></div>
      </fieldset>
      <label v-if="item.id && !fixed" class="item" :class="{ on: hidden }"><input v-model="hidden" class="hidden-input" type="checkbox" /><i class="box" aria-hidden="true"></i><span class="label">Sembunyikan kategori ini<span class="sub">{{ habit ? 'Habit yang sudah ada tetap tampil.' : 'Catatan lama tetap ada.' }}</span></span></label>
      <button class="btn wide">Simpan</button>
    </form>
  </AppSheet>
</template>

<style scoped>
.grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(48px, 1fr)); gap: 8px; }
.pick { display: grid; place-items: center; height: 48px; border: 1px solid var(--line); border-radius: 12px; background: var(--bg); color: var(--tone, var(--accent)); cursor: pointer; }
.pick svg { width: 20px; height: 20px; }
.pick i { width: 24px; height: 24px; border-radius: 50%; }
.pick.on { border-color: var(--accent); background: var(--tint); box-shadow: inset 0 0 0 1px var(--accent); }
</style>
