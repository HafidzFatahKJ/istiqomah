<script setup>
import { computed, ref, watch } from 'vue'
import { dailyVerse, loadSurah, verseName } from '../lib/quran'
import { now } from '../lib/store'

const emit = defineEmits(['open'])
const place = computed(() => dailyVerse(now.value).join(':')) // teks, supaya hanya berubah saat harinya berganti
const verse = ref(null)
watch(place, async (key) => {
  const [surah, ayat] = key.split(':').map(Number)
  const list = await loadSurah(surah).catch(() => null)
  if (key === place.value) verse.value = list && { surah, ayat, arab: list[ayat - 1][0], arti: list[ayat - 1][2] }
}, { immediate: true })
</script>

<template>
  <section v-if="verse" class="card">
    <div class="head"><h2>Ayat hari ini</h2><button class="link" @click="emit('open', 'read', { mode: 'ayat', surah: verse.surah, ayat: verse.ayat, peek: true })">Buka surahnya</button></div>
    <p class="arab" lang="ar" dir="rtl">{{ verse.arab }}</p>
    <p>{{ verse.arti }}</p>
    <p class="soft small">{{ verseName(verse.surah, verse.ayat) }}</p>
  </section>
</template>

<style scoped>
.link { margin: -10px 0; }
</style>
