<script setup>
import { computed } from 'vue'
import PixelIcon from '../components/PixelIcon.vue'
import { dayKey } from '../lib/logic'
import { cityName } from '../lib/online'
import { APP_VERSION, active, connected, now, online, state, syncing } from '../lib/store'

const emit = defineEmits(['open'])
const items = computed(() => [
  ['journal', 'Jurnal', state.journal[dayKey(now.value)] ? 'Sudah ditulis hari ini' : 'Cerita singkat dan suasana hati', 'pena'],
  ['habits', 'Habit', `${active.value.length} habit aktif`, 'lentera'],
  ['categories', 'Kategori habit', 'Nama, ikon, dan warna', 'bintang'],
  ['sounds', 'Suara pengingat', 'Adzan, lonceng, dan suara sendiri', 'lonceng'],
  ['backup', 'Cadangan data', state.settings.lastBackup ? 'Simpan atau kembalikan dari Excel' : 'Belum pernah dibuat', 'simpan'],
  ['settings', 'Pengaturan', online.value.city ? `${cityName(online.value.city)}, tampilan, dan internet` : 'Kota, tampilan, dan internet', 'roda'],
])
</script>

<template>
  <div class="stack">
    <h1>Lainnya</h1>
    <section class="card"><ul class="rows"><li v-for="[id, name, detail, icon] in items" :key="id"><button class="item" @click="emit('open', id)"><span class="badge"><PixelIcon :name="icon" /></span><span class="label"><span class="strong">{{ name }}</span><span class="sub">{{ detail }}</span></span><span class="soft" aria-hidden="true">&rsaquo;</span></button></li></ul></section>
    <p class="soft small status"><i class="dot" :class="{ up: connected, busy: syncing }" aria-hidden="true"></i>{{ syncing ? 'Memperbarui data' : connected ? 'Tersambung internet' : 'Tanpa internet. Catatanmu tetap bisa dipakai.' }}</p>
    <p class="soft small">Istiqomah {{ APP_VERSION }}. Semua catatanmu hanya tersimpan di HP ini.</p>
  </div>
</template>

<style scoped>
.status { display: flex; align-items: center; gap: 8px; }
</style>
