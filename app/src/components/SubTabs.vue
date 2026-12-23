<script setup>
// Pindah antarhalaman di dalam satu menu, misalnya Ringkasan, Riwayat, PnL, Rencana.
defineProps({ tabs: Array, current: String })
defineEmits(['open'])
</script>

<template><div class="segment" role="group" aria-label="Bagian"><button v-for="[id, name] in tabs" :key="id" :class="{ on: id === current }" :aria-current="id === current ? 'page' : null" @click="$emit('open', id)">{{ name }}</button></div></template>
