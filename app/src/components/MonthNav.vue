<script setup>
import { computed } from 'vue'
import { dateText, dayKey } from '../lib/logic'
import { now } from '../lib/store'

// Judul bulan dengan tombol maju mundur. modelValue: tanggal 1 pada bulan itu.
const props = defineProps({ modelValue: Date })
const emit = defineEmits(['update:modelValue'])
const last = computed(() => dayKey(props.modelValue).slice(0, 7) >= dayKey(now.value).slice(0, 7))
const move = (step) => emit('update:modelValue', new Date(props.modelValue.getFullYear(), props.modelValue.getMonth() + step, 1))
</script>

<template>
  <div class="head">
    <h1>{{ dateText(modelValue, { month: 'long', year: 'numeric' }) }}</h1>
    <div class="steps">
      <button class="btn alt step" aria-label="Bulan sebelumnya" @click="move(-1)">&lsaquo;</button>
      <button class="btn alt step" aria-label="Bulan berikutnya" :disabled="last" @click="move(1)">&rsaquo;</button>
    </div>
  </div>
</template>
