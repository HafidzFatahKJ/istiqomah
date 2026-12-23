<script setup>
import { computed, ref } from 'vue'
import AppSheet from './AppSheet.vue'
import MoneyField from './MoneyField.vue'
import { dateText, fromKey } from '../lib/logic'
import { removePnl, savePnl, state, trading } from '../lib/store'

const props = defineProps({ day: String })
const emit = defineEmits(['close'])

const saved = state.pnl[props.day]
const sheet = ref()
const kind = ref(saved?.amount < 0 ? 'loss' : 'profit')
const size = ref(saved ? Math.abs(saved.amount) : null)
const note = ref(saved?.note ?? '')
const title = computed(() => `PnL ${dateText(fromKey(props.day), { weekday: 'long', day: 'numeric', month: 'long' })}`)

function save() {
  if (size.value === null) return
  savePnl(props.day, size.value && kind.value === 'loss' ? -size.value : size.value, note.value)
  sheet.value.close()
}
function remove() {
  removePnl(props.day)
  sheet.value.close()
}
</script>

<template>
  <AppSheet ref="sheet" :title="title" @close="emit('close')">
    <form @submit.prevent="save">
      <div class="segment">
        <label :class="{ on: kind === 'profit', profit: kind === 'profit' }"><input v-model="kind" class="hidden-input" type="radio" name="kind" value="profit" />Untung</label>
        <label :class="{ on: kind === 'loss', loss: kind === 'loss' }"><input v-model="kind" class="hidden-input" type="radio" name="kind" value="loss" />Rugi</label>
      </div>
      <MoneyField v-model="size" label="Total hari itu" :currency="state.currency" big hint="Isi tanpa tanda minus. Impas diisi 0." />
      <label class="field"><span>Catatan <span class="small soft">(boleh kosong)</span></span><input v-model="note" maxlength="200" autocomplete="off" /></label>
      <p v-if="trading" class="soft small">{{ day >= trading.created ? `Saldo ${trading.name} ikut berubah.` : `Saldo ${trading.name} tidak berubah, karena dompetnya dibuat setelah tanggal ini.` }}</p>
      <div class="actions">
        <button class="btn" :disabled="size === null">Simpan</button>
        <button v-if="saved" type="button" class="btn alt bad" @click="remove">Hapus</button>
      </div>
    </form>
  </AppSheet>
</template>

<style scoped>
.profit { background: var(--up) !important; }
.loss { background: var(--down) !important; }
</style>
