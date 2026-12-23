<script setup>
import { computed, reactive, ref } from 'vue'
import AppSheet from '../components/AppSheet.vue'
import DaySheet from '../components/DaySheet.vue'
import SubTabs from '../components/SubTabs.vue'
import { CALENDAR_TABS } from '../lib/logic'
import { HIJRI_MONTHS, fasting, fixedHoliday, hijriCells, hijriEvent, hijriMonthStart, hijriText, toHijri } from '../lib/hijri'
import { addDays, dateText, dayKey, dayRate, fromKey, monthCells } from '../lib/logic'
import { DAYS, now, online, removeAgenda, saveAgenda, state } from '../lib/store'

const emit = defineEmits(['open'])
const KINDS = { masehi: 'Masehi', hijri: 'Hijriah' }
const today = computed(() => dayKey(now.value))
const chosen = ref(today.value) // tanggal terakhir yang diketuk
const start = ref() // hari pertama bulan yang ditampilkan
const slide = ref('') // arah geser saat berganti bulan
const opened = ref(false)
const dialog = ref()
const editing = ref(false)
const warning = ref('')
const form = reactive({})

const shift = computed(() => state.settings.hijriShift)
const islamic = computed(() => state.settings.calendar === 'hijri')
const firstOf = (date) => (islamic.value ? hijriMonthStart(date, shift.value) : new Date(date.getFullYear(), date.getMonth(), 1))
start.value = firstOf(fromKey(today.value))

/** Semua keterangan untuk satu tanggal. Libur resmi dipakai jika sudah tersimpan. */
function dayInfo(date) {
  const key = dayKey(date)
  const official = online.value.holidays[date.getFullYear()]
  const holiday = official ? official[key] : fixedHoliday(date) && { name: fixedHoliday(date) }
  return { date, key, holiday, event: hijriEvent(date, shift.value), fast: fasting(date, shift.value), agenda: state.agenda.filter((item) => item.date === key).sort((a, b) => a.time.localeCompare(b.time)) }
}
const cells = computed(() => (islamic.value ? hijriCells(start.value, shift.value) : monthCells(start.value)).map((date) => {
  if (!date) return null
  const info = dayInfo(date)
  const hijri = toHijri(date, shift.value)
  const rate = info.key <= today.value ? dayRate(state, date) : null
  const notes = [info.holiday?.name, info.event, info.agenda.length && `${info.agenda.length} agenda`, rate !== null && `${Math.round(rate * 100)}% habit selesai`].filter(Boolean)
  return { ...info, rate, main: islamic.value ? hijri.day : date.getDate(), side: islamic.value ? `${date.getDate()}/${date.getMonth() + 1}` : hijri.day, red: date.getDay() === 0 || !!info.holiday, label: [dateText(date, { weekday: 'long', day: 'numeric', month: 'long' }), hijriText(date, shift.value), ...notes].join(', ') }
}))
const days = computed(() => cells.value.filter(Boolean))
const monthName = (date, long) => dateText(date, { month: long ? 'long' : 'short', year: 'numeric' })
const hijriName = (date) => `${HIJRI_MONTHS[toHijri(date, shift.value).month - 1]} ${toHijri(date, shift.value).year}`
const title = computed(() => (islamic.value ? `${hijriName(start.value)} H` : monthName(start.value, true)))
const subtitle = computed(() => {
  const name = islamic.value ? monthName : (date) => `${hijriName(date)} H`
  const [from, to] = [name(days.value[0].date), name(days.value.at(-1).date)]
  if (from === to) return from
  const year = to.slice(to.indexOf(' ')) // tahun yang sama cukup ditulis sekali
  return `${from.endsWith(year) ? from.slice(0, -year.length) : from} - ${to}`
})
const important = computed(() => days.value.filter((day) => day.holiday || day.event || day.agenda.length))
const info = computed(() => dayInfo(fromKey(chosen.value)))
const away = computed(() => !days.value.some((day) => day.key === today.value))
const short = (date) => dateText(date, { weekday: 'short', day: 'numeric', month: 'short' })

function move(step) {
  slide.value = step < 0 ? 'from-left' : 'from-right'
  start.value = firstOf(step < 0 ? addDays(start.value, -1) : addDays(days.value.at(-1).date, 1))
}
function goTo(key) {
  const next = firstOf(fromKey(key))
  slide.value = next < start.value ? 'from-left' : 'from-right'
  start.value = next
}
function setKind(kind) {
  const anchor = days.value.some((day) => day.key === chosen.value) ? fromKey(chosen.value) : start.value
  slide.value = ''
  state.settings.calendar = kind
  start.value = firstOf(anchor)
}
function show(key) {
  chosen.value = key
  opened.value = true
}

let touch = null
const swipeStart = (event) => (touch = event.changedTouches[0])
function swipeEnd(event) {
  const { clientX, clientY } = event.changedTouches[0]
  const across = clientX - touch.clientX
  if (Math.abs(across) > 60 && Math.abs(across) > 2 * Math.abs(clientY - touch.clientY)) move(across > 0 ? -1 : 1)
}

function edit(item) {
  Object.assign(form, { id: item.id, date: item.date ?? chosen.value, title: item.title ?? '', time: item.time ?? '' })
  editing.value = true
}
async function finish(task) {
  dialog.value.close()
  const allowed = await task.catch(() => false)
  warning.value = allowed ? '' : 'Agenda tersimpan, tetapi pengingat belum aktif. Izinkan notifikasi untuk Istiqomah di pengaturan Android.'
}
function save() {
  chosen.value = form.date
  goTo(form.date)
  finish(saveAgenda({ ...form, title: form.title.trim() }))
}
</script>

<template>
  <div class="stack">
    <SubTabs :tabs="CALENDAR_TABS" current="calendar" @open="emit('open', $event)" />
    <div class="chips kinds">
      <label v-for="(name, id) in KINDS" :key="id" class="chip" :class="{ on: state.settings.calendar === id }"><input class="hidden-input" type="radio" name="kalender" :checked="state.settings.calendar === id" @change="setKind(id)" />{{ name }}</label>
    </div>
    <div class="head month">
      <div><h1>{{ title }}</h1><p class="soft">{{ subtitle }}</p></div>
      <div class="steps">
        <button class="btn alt step" aria-label="Bulan sebelumnya" @click="move(-1)">&lsaquo;</button>
        <button class="btn alt step" aria-label="Bulan berikutnya" @click="move(1)">&rsaquo;</button>
      </div>
    </div>

    <div class="frame" @touchstart.passive="swipeStart" @touchend.passive="swipeEnd">
      <div :key="`${state.settings.calendar}${start.getTime()}`" class="calendar" :class="slide">
        <span v-for="(name, index) in DAYS" :key="name" :class="index === 6 ? 'down' : 'soft'">{{ name }}</span>
        <template v-for="(cell, index) in cells" :key="index">
          <span v-if="!cell"></span>
          <button v-else class="day" :class="{ today: cell.key === today }" :aria-label="cell.label" @click="show(cell.key)">
            <span :class="{ down: cell.red }">{{ cell.main }}</span><small class="tight soft">{{ cell.side }}</small>
            <span class="marks" aria-hidden="true"><i v-if="cell.holiday" class="holiday"></i><i v-if="cell.event" class="event"></i><i v-if="cell.agenda.length" class="agenda"></i></span>
            <span v-if="cell.rate" class="progress" :style="{ width: `${cell.rate * 100}%` }" aria-hidden="true"></span>
          </button>
        </template>
      </div>
    </div>
    <p>Ketuk tanggal untuk melihat libur, habit, dan uang hari itu.</p>
    <div class="legend soft"><span><i class="holiday"></i>Libur</span><span><i class="event"></i>Hari besar Islam</span><span><i class="agenda"></i>Agenda</span><span><i class="line"></i>Habit selesai</span></div>
    <button v-if="away" class="btn alt wide" @click="goTo(today)">Kembali ke bulan ini</button>
    <p v-if="warning" class="card" role="alert">{{ warning }}</p>

    <section class="card">
      <h2>Hari penting bulan ini</h2>
      <ul v-if="important.length" class="rows">
        <li v-for="day in important" :key="day.key"><button class="item" @click="show(day.key)">
          <span class="when soft">{{ short(day.date) }}</span>
          <span class="label"><span v-if="day.holiday" class="down block">{{ day.holiday.name }}{{ day.holiday.leave ? ' (cuti bersama)' : '' }}</span><span v-if="day.event" class="block">{{ day.event }}</span><span v-for="item in day.agenda" :key="item.id" class="block">{{ item.title }}</span></span>
        </button></li>
      </ul>
      <p v-else class="soft">Tidak ada hari libur, hari besar Islam, atau agenda.</p>
      <p class="soft small">Hari besar Islam di sini adalah perkiraan. Ikuti pengumuman Kemenag.</p>
      <p v-if="!online.holidays[start.getFullYear()]" class="soft">Daftar libur tahun ini belum lengkap. Akan dilengkapi otomatis jika tersedia saat ada internet.</p>
    </section>

    <DaySheet v-if="opened" :info="info" @close="opened = false" @agenda="edit" @open="(...target) => emit('open', ...target)" />
    <AppSheet v-if="editing" ref="dialog" :title="form.id ? 'Ubah agenda' : 'Agenda baru'" @close="editing = false">
      <form @submit.prevent="save">
        <label class="field"><span>Nama acara</span><input v-model="form.title" required pattern=".*\S.*" maxlength="80" autocomplete="off" /></label>
        <label class="field"><span>Tanggal</span><input v-model="form.date" type="date" required min="2000-01-01" max="2076-12-31" /></label>
        <label class="field"><span>Ingatkan pada jam (opsional)</span><input v-model="form.time" type="time" /></label>
        <div class="actions">
          <button class="btn">Simpan</button>
          <button v-if="form.id" type="button" class="btn alt bad" @click="finish(removeAgenda(form.id))">Hapus</button>
        </div>
      </form>
    </AppSheet>
  </div>
</template>

<style scoped>
.month > div:first-child { flex: 1 1 150px; }
.frame { overflow: hidden; }
.day { position: relative; min-height: 60px; }
.marks { display: flex; gap: 2px; min-height: 6px; margin-top: 2px; }
.marks i, .legend i { flex: none; width: 6px; height: 6px; border-radius: 50%; }
.legend { font-size: 13px; }
.progress { position: absolute; left: 0; bottom: 0; height: 4px; background: var(--up); }
.holiday { background: var(--down); }
.event { background: var(--gold); }
.agenda { background: var(--accent); }
.legend { display: flex; flex-wrap: wrap; gap: 4px 14px; }
.legend span { display: inline-flex; align-items: center; gap: 6px; }
.legend .line { width: 14px; height: 4px; border-radius: 2px; background: var(--up); }
.when { flex: 0 0 92px; }
.block { display: block; }
.big-text .when { flex-basis: 100%; }
</style>
