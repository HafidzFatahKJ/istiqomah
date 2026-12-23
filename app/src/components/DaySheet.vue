<script setup>
import { computed, onMounted, ref } from 'vue'
import JournalForm from './JournalForm.vue'
import PnlForm from './PnlForm.vue'
import { flow } from '../lib/finance'
import { FASTING, explainEvent, explainHoliday } from '../lib/explain'
import { hijriText } from '../lib/hijri'
import { MOODS, dateText, dayKey, habitCount, isDue, isPlanned } from '../lib/logic'
import { TIMES, cityName } from '../lib/online'
import { money, now, online, rupiah, state, toast, tone } from '../lib/store'

// info: hasil dayInfo() dari kalender { date, key, holiday, event, fast, agenda }
const props = defineProps({ info: Object })
const emit = defineEmits(['close', 'open', 'agenda'])

const dialog = ref()
const editing = ref(false)
const writing = ref(false)
const today = computed(() => dayKey(now.value))
const future = computed(() => props.info.key > today.value)
const excused = computed(() => !!state.excused[props.info.key])
const schedule = computed(() => online.value.schedule[props.info.key])
const pnl = computed(() => state.pnl[props.info.key])
const habits = computed(() => {
  const done = state.log[props.info.key] ?? []
  return state.habits.filter((habit) => isPlanned(habit, props.info.date)).map((habit) => ({ id: habit.id, title: habit.target > 1 ? `${habit.title} (${habitCount(habit, state, props.info.key)}/${habit.target})` : habit.title, done: done.includes(habit.id), due: isDue(habit, props.info.date, state.excused) }))
})
const cash = computed(() => flow(state.tx, props.info.key))
const done = computed(() => habits.value.filter((habit) => habit.done).length)

onMounted(() => dialog.value.showModal())

/** Mengetuk area gelap di luar lembar akan menutupnya. */
const outside = (event) => event.target === dialog.value && close()
function close() {
  dialog.value.close()
  emit('close')
}
</script>

<template>
  <dialog ref="dialog" aria-labelledby="day-title" @close="$event.target === dialog && emit('close')" @click="outside">
    <div class="stack">
      <div class="top">
        <div><h2 id="day-title">{{ dateText(info.date, { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }) }}</h2><p class="soft">Sekitar {{ hijriText(info.date, state.settings.hijriShift) }}</p></div>
        <button class="btn alt step" aria-label="Tutup" @click="close">&times;</button>
      </div>

      <section v-if="info.holiday" class="note red"><h3>{{ info.holiday.name }}</h3><p>{{ explainHoliday(info.holiday) }}</p></section>
      <section v-if="info.event" class="note gold"><h3>{{ info.event }}</h3><p>{{ explainEvent(info.event) }}</p></section>
      <section v-if="info.fast" class="note" :class="info.fast.kind === 'forbidden' ? 'red' : 'teal'"><h3>{{ info.fast.text }}</h3><p>{{ FASTING[info.fast.kind] }}</p></section>

      <section>
        <div class="head"><h3>Habit</h3><span v-if="!future && habits.length" class="soft">{{ done }} dari {{ habits.length }} selesai</span></div>
        <p v-if="excused" class="soft">Sedang berhalangan. Salat dan ibadah tidak dihitung.</p>
        <p v-if="!habits.length" class="soft">Belum ada habit pada tanggal ini.</p>
        <p v-else-if="future" class="soft">{{ habits.length }} habit dijadwalkan. Bisa dicentang setelah harinya tiba.</p>
        <template v-else>
          <div class="bar" aria-hidden="true"><i :style="{ width: `${(done / habits.length) * 100}%` }"></i></div>
          <ul class="checks"><li v-for="habit in habits" :key="habit.id" :class="{ on: habit.done, soft: !habit.done }"><i class="box small" aria-hidden="true"></i><span>{{ habit.title }}<span class="sr">, {{ habit.done ? 'selesai' : habit.due ? 'belum' : 'tidak dihitung' }}</span></span></li></ul>
          <button class="btn alt wide" @click="emit('open', 'today', info.date)">{{ info.key === today ? 'Buka Hari ini' : 'Lengkapi habit' }}</button>
        </template>
      </section>

      <section v-if="!future">
        <h3>Uang</h3>
        <p v-if="cash.in || cash.out">Masuk <span class="up">{{ rupiah(cash.in) }}</span>, keluar {{ rupiah(cash.out) }}</p>
        <p v-else class="soft">Tidak ada uang masuk atau keluar.</p>
      </section>

      <section v-if="!future">
        <div class="head"><div><h3>PnL</h3><p v-if="pnl"><span :class="tone(pnl.amount)">{{ pnl.amount > 0 ? 'Untung' : pnl.amount < 0 ? 'Rugi' : 'Impas' }} {{ money(pnl.amount) }} {{ state.currency }}</span><span v-if="pnl.note" class="soft"><br />{{ pnl.note }}</span></p><p v-else class="soft">Belum dicatat</p></div><button class="btn alt" @click="editing = true">{{ pnl ? 'Ubah' : 'Catat' }}</button></div>
      </section>

      <section v-if="!future">
        <div class="head"><div><h3>Jurnal</h3><p v-if="state.journal[info.key]" class="entry">{{ state.journal[info.key].text || MOODS[state.journal[info.key].mood - 1]?.[0] }}</p><p v-else class="soft">Belum ditulis</p></div><button class="btn alt" @click="writing = true">{{ state.journal[info.key] ? 'Ubah' : 'Tulis' }}</button></div>
      </section>

      <section>
        <div class="head"><h3>Agenda</h3><button class="btn alt" @click="emit('agenda', {})">+ Tambah</button></div>
        <ul v-if="info.agenda.length" class="rows"><li v-for="item in info.agenda" :key="item.id"><button class="item" @click="emit('agenda', item)"><span>{{ item.title }}</span><span class="end soft">{{ item.time || 'Seharian' }}</span></button></li></ul>
        <p v-else class="soft">Belum ada agenda.</p>
      </section>

      <section v-if="schedule">
        <h3>Jadwal salat {{ cityName(online.city) }}</h3>
        <dl><div v-for="name in TIMES" :key="name" class="head"><dt>{{ name }}</dt><dd>{{ schedule[name] }}</dd></div></dl>
      </section>
    </div>
    <div v-if="toast" class="undo" role="status"><span>{{ toast.text }}</span><button v-if="toast.undo" class="btn" @click="toast.undo()">Urungkan</button></div>
    <JournalForm v-if="writing" :day="info.key" @close="writing = false" />
    <PnlForm v-if="editing" :day="info.key" @close="editing = false" />
  </dialog>
</template>

<style scoped>
.stack { gap: 18px; }
.top { display: flex; align-items: start; justify-content: space-between; gap: 12px; }
.top .btn { flex: none; }
section { display: grid; grid-template-columns: minmax(0, 1fr); gap: 8px; }
.undo { position: sticky; bottom: 0; display: flex; align-items: center; justify-content: space-between; gap: 10px; margin-top: 18px; padding: 8px 12px; background: var(--card); border: 1px solid var(--line); border-radius: 14px; }
.note { gap: 4px; padding: 10px 12px; border-radius: 12px; background: var(--bg); background: color-mix(in srgb, var(--mark) 13%, var(--card)); }
.note h3 { color: var(--mark); }
.red { --mark: var(--down); } .gold { --mark: var(--tone-5); } .teal { --mark: var(--accent); }
.checks { display: grid; grid-template-columns: repeat(auto-fit, minmax(140px, 1fr)); gap: 8px 12px; list-style: none; padding: 0; }
.checks li { display: flex; align-items: center; gap: 8px; min-width: 0; overflow-wrap: anywhere; }
.checks li > span { min-width: 0; }
.box.small { width: 20px; height: 20px; border-radius: 6px; }
.on > .box.small::after { width: 5px; height: 9px; border-width: 0 2px 2px 0; }
dl { display: grid; grid-template-columns: repeat(auto-fit, minmax(130px, 1fr)); gap: 6px 24px; }

.entry { white-space: pre-line; }
dt { text-transform: capitalize; }
</style>
