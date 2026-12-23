<script setup>
// Bintang kecil menyebar sekali saat semua habit selesai. Hanya memakai transform supaya ringan.
const STARS = Array.from({ length: 8 }, (_, i) => ({ '--x': `${Math.round(Math.cos((i * Math.PI) / 4) * 120)}px`, '--y': `${Math.round(Math.sin((i * Math.PI) / 4) * 56)}px` }))
</script>

<template><div class="burst" aria-hidden="true"><i v-for="(star, index) in STARS" :key="index" :style="star"></i></div></template>

<style scoped>
.burst { position: absolute; left: 50%; top: 50%; pointer-events: none; }
i { position: absolute; width: 16px; height: 16px; margin: -8px; background: var(--tile); image-rendering: pixelated; opacity: 0; animation: burst 0.9s steps(9) both; }
@keyframes burst { 0% { transform: none; opacity: 1; } 70% { opacity: 1; } 100% { transform: translate(var(--x), var(--y)); opacity: 0; } }
</style>
