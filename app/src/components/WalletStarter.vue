<script setup>
import { computed, reactive } from 'vue'
import MoneyField from './MoneyField.vue'
import { addWallet, state } from '../lib/store'

// Isian cepat dompet pertama. Dompet dibuat untuk setiap baris yang dipilih, saldonya boleh 0.
const emit = defineEmits(['done'])
defineProps({ button: { type: String, default: 'Buat dompet' } })
const rows = reactive([
  { kind: 'cash', name: 'Uang tunai', on: true, start: null },
  { kind: 'bank', name: 'Rekening bank', on: false, start: null },
  { kind: 'ewallet', name: 'Dompet digital', on: false, start: null },
  { kind: 'trading', name: 'Akun trading', on: false, start: null },
])
const chosen = computed(() => rows.filter((row) => row.on))
function create() {
  for (const { kind, name, start } of chosen.value) addWallet({ kind, name, start: start ?? 0 })
  emit('done')
}
</script>

<template>
  <form @submit.prevent="create">
    <div v-for="row in rows" :key="row.kind">
      <label class="item" :class="{ on: row.on }"><input v-model="row.on" class="hidden-input" type="checkbox" /><i class="box" aria-hidden="true"></i><span class="label strong">{{ row.name }}<span v-if="row.kind === 'trading'" class="sub">Terhubung dengan PnL</span></span></label>
      <MoneyField v-if="row.on" v-model="row.start" label="Uang sekarang" :currency="row.kind === 'trading' ? state.currency : 'IDR'" optional hint="Belum punya uang? Kosongkan saja." />
    </div>
    <button class="btn wide" :disabled="!chosen.length">{{ button }}</button>
  </form>
</template>
