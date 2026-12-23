<script setup>
import { computed, onUnmounted, ref } from 'vue'
import AppSheet from '../components/AppSheet.vue'
import { allowed, askPermission, groups as categories, online, setSound, setSticky, state } from '../lib/store'
import { Reminder } from '../lib/native'
import { SOUNDS, soundOf } from '../lib/reminders'

const emit = defineEmits(['open'])
const dialog = ref()
const editing = ref(null) // { id, title, group }
const playing = ref('')
const error = ref('')
const busy = ref(false)
const groups = computed(() => [
  ...categories.value.map(({ name, habits }) => ({ name, items: habits })),
  { name: 'Agenda', items: [{ id: 'agenda', title: 'Semua agenda' }] },
  { name: 'Utang piutang', items: [{ id: 'utang', title: 'Jatuh tempo' }] },
].filter((group) => group.items.length))
const choices = computed(() => [...SOUNDS.map(([id, name]) => ({ id, name })), ...state.settings.sounds.files.map((file) => ({ ...file, own: true }))])
const current = (item) => soundOf(state.settings.sounds, item.id, item.group)
const timed = (item) => !item.group || item.time || (item.group === 'salat' && state.settings.autoSalat && Object.keys(online.value.schedule).length)
const ended = Reminder.addListener('ended', () => (playing.value = ''))

function open(item) {
  error.value = ''
  editing.value = item
}
async function stop() {
  playing.value = ''
  await Reminder.stop().catch(() => {})
}
async function listen(id) {
  if (playing.value === id) return stop()
  error.value = ''
  playing.value = id
  await Reminder.play({ id }).catch((reason) => {
    playing.value = ''
    error.value = reason.message
  })
}
function choose(id) {
  setSound(editing.value.id, id)
}
async function pick() {
  error.value = ''
  busy.value = true
  try {
    const file = await Reminder.pickSound()
    if (file?.id) {
      state.settings.sounds.files.push({ id: file.id, name: file.name })
      choose(file.id)
    }
  } catch (reason) {
    error.value = reason.message
  }
  busy.value = false
}
/** Habit yang memakai suara ini kembali ke suara bawaannya. */
async function remove(id) {
  await stop()
  const { byId, files } = state.settings.sounds
  files.splice(files.findIndex((file) => file.id === id), 1)
  for (const key in byId) if (byId[key] === id) delete byId[key]
  setSound()
  await Reminder.removeSound({ id })
}
onUnmounted(async () => {
  stop()
  ;(await ended).remove()
})
</script>

<template>
  <div class="stack">
    <div class="back"><button class="btn alt step" aria-label="Kembali ke Lainnya" @click="emit('open', 'more')">&lsaquo;</button><h1>Suara pengingat</h1></div>
    <section v-if="!allowed" class="card">
      <p class="down" role="alert">Notifikasi belum diizinkan, jadi pengingat tidak akan muncul.</p>
      <button class="btn wide" @click="askPermission()">Izinkan notifikasi</button>
      <button class="btn alt wide" @click="Reminder.openSettings()">Buka pengaturan HP</button>
    </section>
    <section class="card">
      <label class="item" :class="{ on: state.settings.sticky }"><input class="hidden-input" type="checkbox" :checked="state.settings.sticky" @change="setSticky($event.target.checked)" /><i class="box" aria-hidden="true"></i><span class="label">Tetap tampil sampai dikerjakan<br /><span class="soft">Hilang setelah kamu menekan Sudah di notifikasi, mencentangnya di aplikasi, atau hari berganti.</span></span></label>
    </section>
    <p>Ketuk salah satu untuk mengganti suaranya.</p>
    <section v-for="group in groups" :key="group.name" class="card">
      <h2>{{ group.name }}</h2>
      <ul class="rows"><li v-for="item in group.items" :key="item.id"><button class="item" @click="open(item)"><span class="label">{{ item.title }}<span v-if="!timed(item)" class="soft"><br />Belum aktif, jamnya belum diatur</span></span><span class="end soft">{{ current(item).soundName }}</span></button></li></ul>
    </section>
    <p class="soft">Jam salat mengikuti kota yang dipilih di Pengaturan. Jam habit diisi di menu Habit.</p>
    <button class="btn alt wide" @click="emit('open', 'habits')">Atur jam habit</button>
    <section class="card">
      <h2>Pengingat tidak muncul?</h2>
      <p>Beberapa HP menutup aplikasi untuk menghemat baterai. Buka pengaturan HP, pilih Baterai, lalu pilih Tanpa batasan.</p>
      <button class="btn alt wide" @click="Reminder.openSettings()">Buka pengaturan HP</button>
    </section>

    <AppSheet v-if="editing" ref="dialog" :title="`Suara ${editing.title}`" @close="stop(), (editing = null)">
      <div class="stack">
        <ul class="rows">
          <li v-for="choice in choices" :key="choice.id" class="choice">
            <label class="item" :class="{ on: current(editing).sound === choice.id }"><input class="hidden-input" type="radio" name="suara" :checked="current(editing).sound === choice.id" @change="choose(choice.id)" /><i class="box" aria-hidden="true"></i><span class="label">{{ choice.name }}</span></label>
            <button v-if="choice.id !== 'senyap'" class="btn alt" :aria-label="`${playing === choice.id ? 'Hentikan' : 'Dengar'} ${choice.name}`" @click="listen(choice.id)">{{ playing === choice.id ? 'Stop' : 'Dengar' }}</button>
            <button v-if="choice.own" class="btn alt bad step" :aria-label="`Hapus ${choice.name}`" @click="remove(choice.id)">&times;</button>
          </li>
        </ul>
        <p v-if="error" class="down" role="alert">{{ error }}</p>
        <button class="btn alt wide" :disabled="busy" @click="pick">{{ busy ? 'Menyiapkan suara...' : 'Pilih dari HP' }}</button>
        <p class="soft">Punya rekaman adzan favorit, misalnya dari Makkah? Simpan filenya di HP, lalu pilih di sini.</p>
        <p v-if="editing.id === 'subuh'" class="soft">Adzan bawaan sama untuk semua waktu. Untuk adzan Subuh yang lengkap, pilih rekamanmu sendiri.</p>
        <button class="btn wide" @click="dialog.close()">Selesai</button>
      </div>
    </AppSheet>
  </div>
</template>

<style scoped>
.choice { display: flex; align-items: center; gap: 6px; padding: 3px 0; }
.choice .item { flex: 1; min-width: 0; }
.choice .btn { flex: none; padding: 6px 10px; }
</style>
