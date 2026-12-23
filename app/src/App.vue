<script setup>
import { App as Native } from '@capacitor/app'
import { Capacitor, SystemBarType, SystemBars, SystemBarsStyle } from '@capacitor/core'
import { computed, onMounted, ref, watchEffect } from 'vue'
import PixelIcon from './components/PixelIcon.vue'
import SkyScene from './components/SkyScene.vue'
import BackupView from './views/BackupView.vue'
import CalendarView from './views/CalendarView.vue'
import CategoriesView from './views/CategoriesView.vue'
import DzikirView from './views/DzikirView.vue'
import HabitsView from './views/HabitsView.vue'
import JournalView from './views/JournalView.vue'
import MoneyView from './views/MoneyView.vue'
import MoreView from './views/MoreView.vue'
import PlanView from './views/PlanView.vue'
import PnlView from './views/PnlView.vue'
import QiblaView from './views/QiblaView.vue'
import QuranView from './views/QuranView.vue'
import ReadView from './views/ReadView.vue'
import RecapView from './views/RecapView.vue'
import SettingsView from './views/SettingsView.vue'
import SetupView from './views/SetupView.vue'
import SoundView from './views/SoundView.vue'
import TodayView from './views/TodayView.vue'
import TxView from './views/TxView.vue'
import WorshipView from './views/WorshipView.vue'
import { dayKey, skyAt } from './lib/logic'
import { motion, theme } from './lib/device'
import { flush, guard, load, locked, now, ready, refreshReminders, saveFailed, state, sync, toast, unlock } from './lib/store'

const TABS = [['today', 'Hari ini', 'pintu'], ['worship', 'Ibadah', 'kubah'], ['money', 'Keuangan', 'dompet'], ['calendar', 'Kalender', 'kalender'], ['more', 'Lainnya', 'menu']]
const VIEWS = { today: TodayView, worship: WorshipView, qibla: QiblaView, quran: QuranView, read: ReadView, dzikir: DzikirView, journal: JournalView, money: MoneyView, tx: TxView, pnl: PnlView, plan: PlanView, calendar: CalendarView, recap: RecapView, more: MoreView, habits: HabitsView, categories: CategoriesView, settings: SettingsView, sounds: SoundView, backup: BackupView }
// Halaman di dalam menu lain. Tombol kembali menuju induknya.
const PARENT = { qibla: 'worship', quran: 'worship', read: 'quran', dzikir: 'worship', journal: 'more', tx: 'money', pnl: 'money', plan: 'money', recap: 'calendar', habits: 'more', categories: 'habits', settings: 'more', sounds: 'more', backup: 'more' }
const tab = ref('today')
const date = ref(new Date()) // tanggal yang sedang dilihat di tab Hari ini
const sky = computed(() => skyAt(now.value))
const root = computed(() => PARENT[PARENT[tab.value]] ?? PARENT[tab.value] ?? tab.value) // tombol menu yang menyala

const go = ref(null) // tujuan di dalam halaman, misalnya surah dan ayat
function open(id, target) {
  go.value = target instanceof Date ? null : target
  tab.value = id
  date.value = target instanceof Date ? target : now.value
  window.scrollTo(0, 0)
}

/** Setelah lewat tengah malam, tampilan ikut pindah ke hari baru. Saat ditinggalkan, data langsung disimpan. */
function refresh() {
  guard(document.visibilityState === 'visible')
  if (document.visibilityState === 'hidden') return flush()
  const followed = dayKey(date.value) === dayKey(now.value)
  now.value = new Date()
  if (followed) date.value = now.value
  sync()
  refreshReminders()
}

/** Tombol kembali Android: tutup form, lalu ke Hari ini, lalu keluar. */
function back() {
  if (locked.value) return Native.exitApp()
  const dialog = [...document.querySelectorAll('dialog[open]')].pop() // yang paling atas
  if (dialog) dialog.querySelector('[aria-label="Tutup"]').click()
  else if (PARENT[tab.value]) open(PARENT[tab.value])
  else if (tab.value !== 'today') open('today')
  else Native.exitApp()
}

watchEffect(() => {
  document.documentElement.dataset.theme = theme.value
  document.documentElement.dataset.motion = motion.value
  if (Capacitor.isNativePlatform()) SystemBars.setStyle({ style: theme.value === 'dark' ? SystemBarsStyle.Dark : SystemBarsStyle.Light, bar: SystemBarType.NavigationBar })
})

onMounted(async () => {
  await load()
  if (locked.value) unlock()
  document.addEventListener('visibilitychange', refresh)
  setInterval(refresh, 30000)
  if (Capacitor.isNativePlatform()) {
    Native.addListener('backButton', back)
    SystemBars.setStyle({ style: SystemBarsStyle.Dark, bar: SystemBarType.StatusBar }) // ikon terang di atas pita gelap
  }
})
</script>

<template>
  <div v-if="ready && locked" class="lock">
    <PixelIcon name="kunci" /><h1>Istiqomah terkunci</h1><p class="soft">Gunakan sidik jari, wajah, atau kunci layar HP.</p><button class="btn" @click="unlock()">Buka</button>
  </div>
  <div v-else-if="ready">
    <header aria-hidden="true">
      <SkyScene v-if="tab === 'today'" :sky="sky" :lively="motion === 'full'" />
      <div class="strip"></div>
    </header>
    <main :class="{ setup: !state.settings.onboarded }">
      <p v-if="saveFailed" class="card down" role="alert">Perubahan gagal disimpan. Kosongkan sedikit penyimpanan HP, lalu coba lagi.</p>
      <SetupView v-if="!state.settings.onboarded" @open="open" />
      <component :is="VIEWS[tab]" v-else :key="tab" v-model:date="date" class="page" v-bind="tab === 'read' ? { go } : {}" @open="open" />
    </main>
    <div role="status"><div v-if="toast" class="toast"><span>{{ toast.text }}</span><button v-if="toast.undo" class="btn" @click="toast.undo()">Urungkan</button></div></div>
    <nav v-if="state.settings.onboarded" aria-label="Menu utama">
      <button v-for="[id, label, icon] in TABS" :key="id" :class="{ on: root === id }" :aria-current="tab === id ? 'page' : null" @click="open(id)"><PixelIcon :name="icon" />{{ label }}</button>
    </nav>
  </div>
</template>

<style scoped>
header { padding-top: var(--top); background: #1c2350; }
main { display: grid; grid-template-columns: minmax(0, 1fr); gap: 16px; max-width: 560px; margin: 0 auto; padding: 20px 16px calc(96px + var(--bottom)); }
.lock { display: grid; align-content: center; justify-items: center; gap: 12px; min-height: 100vh; padding: 24px; text-align: center; }
.lock svg { width: 56px; height: 56px; color: var(--accent); }
main.setup { padding-bottom: calc(24px + var(--bottom)); }
nav { position: fixed; inset: auto 0 0; display: grid; grid-template-columns: repeat(5, minmax(0, 1fr)); padding: 4px 4px calc(4px + var(--bottom)); border-top: 1px solid var(--line); background: var(--card); }
nav button { display: grid; justify-items: center; align-content: center; gap: 4px; min-height: 58px; padding: 4px 0; border: 0; border-radius: 14px; background: none; color: var(--soft); font-size: calc(11.5px * var(--cap)); font-weight: 600; line-height: 1.2; white-space: nowrap; }
nav button svg { width: 22px; height: 22px; }
nav button:focus-visible { outline-offset: -3px; }
nav .on { background: var(--tint); color: var(--accent); font-weight: 750; }
.toast { position: fixed; inset: auto 12px calc(80px + var(--bottom)); display: flex; align-items: center; justify-content: space-between; gap: 10px; max-width: 528px; min-height: 56px; margin: 0 auto; padding: 8px 8px 8px 16px; border: 1px solid var(--line); border-radius: 14px; background: var(--card); box-shadow: 0 4px 16px rgb(8 11 36 / 22%); }
</style>
