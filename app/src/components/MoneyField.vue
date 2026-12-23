<script setup>
import { computed, ref, watch } from 'vue'
import { parseAmount } from '../lib/logic'

// Isian uang. Nilainya angka, atau null jika belum terbaca.
const props = defineProps({ label: String, currency: { type: String, default: 'IDR' }, modelValue: Number, hint: String, optional: Boolean, big: Boolean })
const emit = defineEmits(['update:modelValue'])
const show = (value) => (value === null || value === undefined ? '' : value.toLocaleString('id-ID', { maximumFractionDigits: props.currency === 'IDR' ? 0 : 2 }))
const text = ref(show(props.modelValue))
const read = computed(() => (text.value.trim() ? parseAmount(text.value, props.currency) : null))
watch(read, (value) => emit('update:modelValue', value))
// Saran dari luar, misalnya hasil kurs, ikut tampil.
watch(() => props.modelValue, (value) => value !== read.value && (text.value = show(value)))
const message = computed(() => {
  if (text.value.trim() && read.value === null) return props.currency === 'IDR' ? 'Tulis angkanya saja, misalnya 25.000' : 'Tulis angkanya saja, misalnya 7,25'
  if (read.value !== null && read.value >= 1000) return `= ${props.currency === 'IDR' ? 'Rp' : ''}${show(read.value)}${props.currency === 'IDR' ? '' : ` ${props.currency}`}`
  return props.hint
})
</script>

<template>
  <label class="field">
    <span>{{ label }} <span class="small soft">({{ currency === 'IDR' ? 'Rp' : currency }}{{ optional ? ', boleh kosong' : '' }})</span></span>
    <input v-model="text" :class="{ amount: big }" :required="!optional" inputmode="decimal" autocomplete="off" placeholder="0" />
    <span v-if="message" class="small" role="status" :class="text.trim() && read === null ? 'down' : 'soft'">{{ message }}</span>
  </label>
</template>
