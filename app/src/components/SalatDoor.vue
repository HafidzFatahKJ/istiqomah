<script setup>
import { onUnmounted, ref, watch } from 'vue'
import { motion } from '../lib/device'
import { art } from '../lib/pixel'

const props = defineProps({ id: String, open: Boolean, day: String })
const step = ref(props.open ? 4 : 0)
let timer

// Daun pintu bergeser dalam 4 gambar, hanya saat dicentang. Pindah tanggal langsung berganti.
watch(() => [props.open, props.day], ([open, day], [, before]) => {
  clearInterval(timer)
  if (!open || day !== before || motion.value === 'off') {
    step.value = open ? 4 : 0
    return
  }
  timer = setInterval(() => ++step.value >= 4 && clearInterval(timer), 60)
})
onUnmounted(() => clearInterval(timer))
</script>

<template><img :src="art('door', id, step)" width="60" height="90" alt="" /></template>
