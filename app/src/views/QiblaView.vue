<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import PixelIcon from '../components/PixelIcon.vue'
import { compassName, distanceTo, qiblaAngle, turnTo } from '../lib/qibla'
import { state } from '../lib/store'

const emit = defineEmits(['open'])
const place = computed(() => state.settings.place) // { lat, lon }, dibulatkan sekitar 1 km dan hanya disimpan di HP
const angle = computed(() => place.value && qiblaAngle(place.value.lat, place.value.lon))
const heading = ref(null)
const tilted = ref(false)
const waited = ref(false)
const locating = ref(false)
const message = ref('')
const turn = computed(() => (heading.value === null || angle.value === null ? null : turnTo(heading.value, angle.value)))
const facing = computed(() => turn.value !== null && Math.abs(turn.value) <= 4)

let dial = 0 // sudut putar terus bertambah supaya jarum tidak berputar balik saat melewati utara
const rotation = ref(0)
let sinus = 0
let cosinus = 0
function moved({ alpha, beta, gamma, absolute }) {
  if (alpha === null || !absolute) return
  tilted.value = Math.abs(beta) > 45 || Math.abs(gamma) > 45
  const raw = ((360 - alpha) * Math.PI) / 180
  // Dihaluskan supaya jarum tidak bergetar.
  const first = heading.value === null
  sinus = first ? Math.sin(raw) : sinus * 0.8 + Math.sin(raw) * 0.2
  cosinus = first ? Math.cos(raw) : cosinus * 0.8 + Math.cos(raw) * 0.2
  heading.value = ((Math.atan2(sinus, cosinus) * 180) / Math.PI + 360) % 360
  dial += turnTo(((dial % 360) + 360) % 360, (360 - heading.value) % 360)
  rotation.value = dial
}
function locate() {
  locating.value = true
  message.value = ''
  navigator.geolocation.getCurrentPosition(({ coords }) => {
    locating.value = false
    state.settings.place = { lat: Math.round(coords.latitude * 100) / 100, lon: Math.round(coords.longitude * 100) / 100 }
  }, ({ code }) => {
    locating.value = false
    message.value = code === 1 ? 'Izin lokasi belum diberikan. Izinkan lokasi untuk Istiqomah di pengaturan Android.' : 'Lokasi belum ditemukan. Nyalakan lokasi HP, lalu coba lagi.'
  }, { timeout: 20000, maximumAge: 36e5 })
}
let timer
onMounted(() => {
  window.addEventListener('deviceorientationabsolute', moved)
  timer = setTimeout(() => (waited.value = true), 2500)
})
onBeforeUnmount(() => {
  window.removeEventListener('deviceorientationabsolute', moved)
  clearTimeout(timer)
})
</script>

<template>
  <div class="stack">
    <div class="back"><button class="btn alt step" aria-label="Kembali ke Ibadah" @click="emit('open', 'worship')">&lsaquo;</button><h1>Arah kiblat</h1></div>
    <p v-if="message" class="card down" role="alert">{{ message }}</p>
    <section v-if="angle === null" class="card">
      <p>Arah kiblat dihitung dari tempatmu. Lokasinya hanya disimpan di HP ini dan tidak dikirim ke mana pun.</p>
      <button class="btn wide" :disabled="locating" @click="locate">{{ locating ? 'Mencari lokasi...' : 'Gunakan lokasi HP' }}</button>
    </section>
    <section v-else class="card center">
      <span class="front" aria-hidden="true"></span>
      <div class="dial" :class="{ facing }" :style="{ transform: `rotate(${rotation}deg)` }" aria-hidden="true">
        <span v-for="(name, index) in ['U', 'T', 'S', 'B']" :key="name" class="point" :style="{ transform: `rotate(${index * 90}deg)` }"><b :class="{ north: !index }">{{ name }}</b></span>
        <span class="needle" :style="{ transform: `rotate(${angle}deg)` }"><i></i><PixelIcon name="kubah" /></span>
      </div>
      <h2 role="status">{{ turn === null ? `${Math.round(angle)}° dari utara` : facing ? 'Kamu sudah menghadap kiblat' : `Putar ke ${turn > 0 ? 'kanan' : 'kiri'} ${Math.round(Math.abs(turn))}°` }}</h2>
      <p class="soft">Kiblat ada di {{ Math.round(angle) }}° dari utara, arah {{ compassName(angle) }}, sekitar {{ Math.round(distanceTo(place.lat, place.lon)).toLocaleString('id-ID') }} km ke Makkah.</p>
      <p v-if="turn === null && waited" class="soft">HP ini tidak punya kompas. Anggap bagian atas gambar sebagai utara, lalu cocokkan dengan kompas lain.</p>
      <p v-else-if="tilted" class="soft">Letakkan HP mendatar supaya arahnya tepat.</p>
      <p v-else class="soft">Jauhkan dari logam dan magnet. Jika arahnya terasa salah, gerakkan HP membentuk angka 8 beberapa kali.</p>
      <button class="btn alt wide" :disabled="locating" @click="locate">{{ locating ? 'Mencari lokasi...' : 'Perbarui lokasi' }}</button>
    </section>
  </div>
</template>

<style scoped>
.center { justify-items: center; overflow: hidden; text-align: center; }
/* Segitiga penunjuk arah depan HP. */
.front { width: 0; height: 0; margin-bottom: -12px; border: 10px solid transparent; border-top: 14px solid var(--gold); border-bottom: 0; }
.dial { position: relative; width: min(260px, 70vw); aspect-ratio: 1; margin: 8px; border: 4px solid var(--line); border-radius: 50%; background: var(--bg); }
.dial.facing { border-color: var(--accent); background: var(--tint); }
.point, .needle { position: absolute; inset: 0; display: grid; justify-items: center; align-content: start; }
.point { padding-top: 8px; color: var(--soft); font-size: 15px; }
.north { color: var(--down); }
.needle { padding-top: 32px; color: var(--accent); }
.needle svg { width: 36px; height: 36px; }
.needle i { position: absolute; top: 74px; bottom: 50%; width: 6px; border-radius: 3px; background: var(--accent); }
</style>
