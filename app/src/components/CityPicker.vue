<script setup>
import { computed, ref, shallowRef } from 'vue'
import { cityName, fetchCities } from '../lib/online'
import { connected, online, setCity, syncing } from '../lib/store'

const cities = shallowRef([])
const choosing = ref(false)
const failed = ref(false)
const query = ref('')
const found = computed(() => {
  const words = query.value.toLowerCase().split(/\s+/).filter(Boolean)
  return words.length ? cities.value.filter(({ name }) => words.every((word) => name.toLowerCase().includes(word))).slice(0, 8) : []
})

async function choose() {
  failed.value = false
  choosing.value = true
  try {
    if (!cities.value.length) cities.value = await fetchCities()
  } catch {
    choosing.value = false
    failed.value = true
  }
}
function pick(city) {
  choosing.value = false
  query.value = ''
  setCity(city)
}
</script>

<template>
  <div class="picker">
    <template v-if="choosing">
      <p v-if="!cities.length" role="status" class="soft">Mengambil daftar kota...</p>
      <label v-else class="field"><span>Ketik nama kota atau kabupaten</span><input v-model="query" autocomplete="off" placeholder="misalnya Bandung" /></label>
      <ul v-if="found.length" class="rows"><li v-for="city in found" :key="city.id"><button type="button" class="item" @click="pick(city)"><span class="label">{{ cityName(city) }}</span><span class="end soft">Pilih</span></button></li></ul>
      <p v-else-if="cities.length && query.trim()" role="status">Kota tidak ditemukan. Coba nama lain.</p>
      <button type="button" class="btn alt wide" @click="choosing = false">Batal</button>
    </template>
    <template v-else>
      <p v-if="online.city">{{ cityName(online.city) }}<span v-if="syncing" class="soft"><br />Mengambil jadwal salat...</span></p>
      <button type="button" class="btn wide" :class="{ alt: online.city }" :disabled="!connected || syncing" @click="choose">{{ online.city ? 'Ganti kota' : 'Pilih kota' }}</button>
      <p v-if="!connected" class="soft">Sambungkan internet untuk {{ online.city ? 'mengganti' : 'memilih' }} kota.</p>
      <p v-if="failed" class="down" role="alert">Daftar kota gagal diambil. Periksa internet, lalu coba lagi.</p>
    </template>
  </div>
</template>

<style scoped>
.picker { display: grid; grid-template-columns: minmax(0, 1fr); gap: 10px; }
</style>
