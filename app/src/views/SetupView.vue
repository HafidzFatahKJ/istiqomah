<script setup>
import { computed, reactive, ref } from 'vue'
import CityPicker from '../components/CityPicker.vue'
import PixelIcon from '../components/PixelIcon.vue'
import WalletStarter from '../components/WalletStarter.vue'
import { IDEAS, STARTERS, finishSetup, online, setAutoSalat, state } from '../lib/store'

const emit = defineEmits(['open'])
const STEPS = ['Habit', 'Kota', 'Uang', 'Mulai']
const step = ref(1)
const remind = ref(true)
const chosen = reactive(new Set(STARTERS))
const picked = computed(() => IDEAS.filter((idea) => chosen.has(idea.title)))
const flip = (title) => (chosen.has(title) ? chosen.delete(title) : chosen.add(title))

function go(next) {
  step.value = next
  window.scrollTo(0, 0)
}
/** Saat ada cadangan, habit pilihan tidak dibuat supaya tidak dobel dengan isi file. */
function finish(tab) {
  finishSetup(tab === 'backup' ? [] : picked.value)
  if (online.value.city && remind.value) setAutoSalat(true).catch(() => {})
  emit('open', tab)
}
</script>

<template>
  <div class="stack">
    <ol class="path"><li v-for="(name, index) in STEPS" :key="name" :class="{ on: index < step }" :aria-current="index + 1 === step ? 'step' : null">{{ index + 1 }}. {{ name }}</li></ol>
    <div :key="step" class="stack page">
      <template v-if="step === 1">
        <div><h1>Assalamu'alaikum</h1><p>Salat 5 waktu sudah siap. Pilih habit lain yang ingin kamu jaga setiap hari.</p></div>
        <details v-for="{ id, name, icon, tone } in state.categories" :key="id" class="card" :open="id === 'ibadah'" :style="{ '--tone': `var(--tone-${tone})` }">
          <summary><span class="badge"><PixelIcon :name="icon" /></span><h2>{{ name }}</h2><span class="soft num">{{ picked.filter((idea) => idea.group === id).length }} dipilih</span></summary>
          <label v-for="idea in IDEAS.filter((item) => item.group === id)" :key="idea.title" class="item" :class="{ on: chosen.has(idea.title) }">
            <input class="hidden-input" type="checkbox" :checked="chosen.has(idea.title)" @change="flip(idea.title)" /><i class="box" aria-hidden="true"></i><span class="label">{{ idea.title }}<span v-if="idea.target" class="sub">{{ idea.target }} {{ idea.unit }} per hari</span></span>
          </label>
        </details>
        <button class="btn wide" @click="go(2)">Lanjut</button>
      </template>
      <template v-else-if="step === 2">
        <div><h1>Kamu tinggal di mana?</h1><p>Kota dipakai untuk menampilkan jam salat. Boleh dilewati dan dipilih nanti.</p></div>
        <section class="card">
          <CityPicker />
          <label v-if="online.city" class="item" :class="{ on: remind }"><input v-model="remind" class="hidden-input" type="checkbox" /><i class="box" aria-hidden="true"></i><span class="label">Ingatkan setiap waktu salat</span></label>
        </section>
        <div class="actions"><button class="btn" @click="go(3)">{{ online.city ? 'Lanjut' : 'Lewati' }}</button><button class="btn alt" @click="go(1)">Kembali</button></div>
      </template>
      <template v-else-if="step === 3">
        <div><h1>Uangmu sekarang</h1><p>Dipakai untuk mencatat belanja dan tabungan. Boleh kosong, dan boleh dilewati.</p></div>
        <section v-if="!state.wallets.length" class="card"><WalletStarter button="Simpan dan lanjut" @done="go(4)" /></section>
        <section v-else class="card"><p>{{ state.wallets.length }} dompet sudah dibuat. Kamu bisa mengubahnya di menu Keuangan.</p></section>
        <div class="actions"><button class="btn alt" @click="go(4)">{{ state.wallets.length ? 'Lanjut' : 'Lewati' }}</button><button class="btn alt" @click="go(2)">Kembali</button></div>
      </template>
      <template v-else>
        <div><h1>Siap dimulai</h1><p>Begini cara memakainya:</p></div>
        <section class="card"><ul class="tips"><li>Ketuk pintu saat selesai salat.</li><li>Ketuk tanggal di Kalender untuk melihat catatan hari itu.</li><li>Catat belanja dan PnL di Keuangan.</li></ul></section>
        <button class="btn wide" @click="finish('today')">Mulai</button>
        <section class="card"><p>Punya file cadangan dari HP lain?</p><button class="btn alt wide" @click="finish('backup')">Kembalikan data lama</button></section>
        <button class="btn alt wide" @click="go(3)">Kembali</button>
      </template>
    </div>
  </div>
</template>

<style scoped>
.path { display: grid; grid-template-columns: repeat(4, minmax(0, 1fr)); gap: 6px; padding: 0; list-style: none; }
.path li { padding-bottom: 4px; border-bottom: 4px solid var(--line); font-size: calc(13px * var(--cap)); font-weight: 650; color: var(--soft); overflow-wrap: anywhere; }
.path .on { border-color: var(--accent); color: var(--ink); }
.tips { display: grid; gap: 10px; padding-left: 22px; }
.tips li::marker { color: var(--accent); }
summary { display: flex; align-items: center; gap: 12px; cursor: pointer; list-style: none; }
summary::-webkit-details-marker { display: none; }
summary h2 { flex: 1; }
details.card { display: block; }
details[open] summary { margin-bottom: 8px; }
</style>
