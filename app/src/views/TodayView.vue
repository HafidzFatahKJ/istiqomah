<script setup>
import { computed, ref, watch } from 'vue'
import HabitRow from '../components/HabitRow.vue'
import JournalForm from '../components/JournalForm.vue'
import PixelIcon from '../components/PixelIcon.vue'
import PnlForm from '../components/PnlForm.vue'
import SalatDoor from '../components/SalatDoor.vue'
import StarBurst from '../components/StarBurst.vue'
import TxForm from '../components/TxForm.vue'
import VerseCard from '../components/VerseCard.vue'
import { motion } from '../lib/device'
import { flow } from '../lib/finance'
import { hijriText } from '../lib/hijri'
import { MOODS, addDays, dateText, dayKey, isDue, isPlanned } from '../lib/logic'
import { SALAT, backupDue, groups, money, nextText, now, online, openWallets, rupiah, setExcused, snoozeBackup, state, toggle, tone, trading } from '../lib/store'

const props = defineProps({ date: Date })
const emit = defineEmits(['update:date', 'open'])

const editing = ref(false)
const form = ref(null)
const writing = ref(false)
const key = computed(() => dayKey(props.date))
const today = computed(() => dayKey(now.value))
const excused = computed(() => !!state.excused[key.value])
const first = computed(() => state.habits.reduce((early, habit) => (habit.created < early ? habit.created : early), today.value))
const planned = computed(() => state.habits.filter((habit) => isPlanned(habit, props.date)))
const salat = computed(() => SALAT.map(([id]) => planned.value.find((habit) => habit.id === id)).filter(Boolean))
const sections = computed(() => groups.value.filter(({ id }) => id !== 'salat').map((group) => ({ ...group, habits: planned.value.filter((habit) => habit.group === group.id) })).filter((group) => group.habits.length))
const isDone = (habit) => !!state.log[key.value]?.includes(habit.id)
const count = (habits) => `${habits.filter(isDone).length} dari ${habits.length}`
const due = computed(() => planned.value.filter((habit) => isDue(habit, props.date, state.excused)))
const complete = computed(() => due.value.length > 0 && due.value.every(isDone))

// Bintang hanya muncul saat habit terakhir baru saja dicentang, bukan setiap membuka halaman.
const burst = ref(0)
watch([complete, key], ([done, day], [, before]) => {
  burst.value = done && day === before && motion.value === 'full' ? burst.value + 1 : 0
})

const title = computed(() => dateText(props.date, { weekday: 'long', day: 'numeric', month: 'short' }))
const hijri = computed(() => hijriText(props.date, state.settings.hijriShift))
const schedule = computed(() => online.value.schedule[key.value])
const spent = computed(() => flow(state.tx, key.value).out)
const everyday = computed(() => openWallets.value.some(({ kind }) => kind !== 'trading' && kind !== 'goal'))
const move = (step) => emit('update:date', addDays(props.date, step))
</script>

<template>
  <div class="stack">
    <div class="head">
      <div><h1>{{ title }}</h1><p class="soft">Sekitar {{ hijri }}</p></div>
      <div class="steps">
        <button class="btn alt step" aria-label="Hari sebelumnya" :disabled="key <= first" @click="move(-1)">&lsaquo;</button>
        <button class="btn alt step" aria-label="Hari berikutnya" :disabled="key >= today" @click="move(1)">&rsaquo;</button>
      </div>
    </div>

    <section v-if="due.length" class="card progress">
      <div class="head"><h2>{{ complete ? 'Alhamdulillah, semuanya selesai' : key === today ? 'Habit hari ini' : 'Habit tanggal ini' }}</h2><span class="strong num">{{ due.filter(isDone).length }} dari {{ due.length }}</span></div>
      <div class="bar" aria-hidden="true"><i :style="{ width: `${(due.filter(isDone).length / due.length) * 100}%` }"></i></div>
      <p v-if="key === today && nextText" class="soft">Salat berikutnya {{ nextText }}</p>
      <button v-else-if="!online.city" class="link" @click="emit('open', 'settings')">Pilih kota untuk melihat jam salat</button>
      <StarBurst v-if="burst" :key="burst" />
    </section>

    <section class="card">
      <div class="head"><h2>Salat 5 waktu</h2><span class="soft num">{{ excused ? 'Berhalangan' : count(salat) }}</span></div>
      <div class="doors" :class="{ excused }">
        <button v-for="habit in salat" :key="habit.id" :aria-label="`${habit.title}, ${isDone(habit) ? 'selesai' : excused ? 'berhalangan' : 'belum'}${schedule ? `, pukul ${schedule[habit.id]}` : ''}`" @click="toggle(habit.id, key)">
          <SalatDoor :id="habit.id" :open="isDone(habit)" :day="key" /><span class="strong">{{ habit.title }}</span><span v-if="schedule" class="soft">{{ schedule[habit.id] }}</span>
        </button>
      </div>
      <hr />
      <label class="item excuse" :class="{ on: excused }">
        <input class="hidden-input" type="checkbox" :checked="excused" @change="setExcused(key, $event.target.checked)" />
        <i class="box" aria-hidden="true"></i><span class="label">Sedang berhalangan (udzur)<span v-if="excused" class="sub">Salat dan ibadah tidak dihitung, hari beruntun tetap aman.</span></span>
      </label>
    </section>

    <section v-for="group in sections" :key="group.id" class="card" :style="{ '--tone': `var(--tone-${group.tone})` }">
      <div class="head group"><span class="badge"><PixelIcon :name="group.icon" /></span><h2>{{ group.name }}</h2><span class="soft num">{{ count(group.habits) }}</span></div>
      <ul class="rows"><li v-for="habit in group.habits" :key="habit.id"><HabitRow :habit="habit" :day="key" /></li></ul>
    </section>
    <section v-if="!sections.length" class="card empty"><p class="soft">Selain salat, belum ada habit untuk hari ini.</p><button class="btn alt" @click="emit('open', 'habits')">Pilih habit</button></section>

    <section class="card">
      <div class="head"><h2>Uang {{ key === today ? 'hari ini' : 'tanggal ini' }}</h2><button class="link" @click="emit('open', 'money')">Buka Keuangan</button></div>
      <div class="pair">
        <div><span class="soft small">Pengeluaran</span><br /><span class="strong">{{ rupiah(spent) }}</span></div>
        <div><span class="soft small">PnL</span><br /><span class="strong" :class="tone(state.pnl[key]?.amount)">{{ state.pnl[key] ? `${money(state.pnl[key].amount)} ${state.currency}` : 'Belum dicatat' }}</span></div>
      </div>
      <div class="pair"><button class="btn alt" @click="everyday ? (form = { type: 'out', date: key }) : emit('open', 'money')">Catat belanja</button><button class="btn alt" @click="editing = true">{{ state.pnl[key] ? 'Ubah' : 'Catat' }} PnL</button></div>
    </section>

    <section v-if="key === today || state.journal[key]" class="card">
      <div class="head"><h2>Jurnal</h2><button class="link" @click="writing = true">{{ state.journal[key] ? 'Ubah' : 'Tulis' }}</button></div>
      <p v-if="state.journal[key]" class="entry"><PixelIcon v-if="state.journal[key].mood" :name="MOODS[state.journal[key].mood - 1][1]" />{{ state.journal[key].text || MOODS[state.journal[key].mood - 1]?.[0] }}</p>
      <p v-else class="soft">Bagaimana harimu? Tulis satu atau dua kalimat.</p>
    </section>

    <VerseCard v-if="key === today" @open="(id, go) => emit('open', id, go)" />

    <section v-if="backupDue" class="card">
      <p>Sudah 14 hari tanpa cadangan. Simpan datamu supaya aman jika HP rusak.</p>
      <div class="actions"><button class="btn" @click="emit('open', 'backup')">Buat cadangan</button><button class="btn alt" @click="snoozeBackup()">Nanti</button></div>
    </section>
    <JournalForm v-if="writing" :day="key" @close="writing = false" />
    <PnlForm v-if="editing" :day="key" @close="editing = false" />
    <TxForm v-if="form" :tx="form" @close="form = null" />
  </div>
</template>

<style scoped>
.progress { border-color: var(--accent); }
.progress .link { padding: 4px 0; }
.doors { display: grid; grid-template-columns: repeat(5, minmax(0, 1fr)); }
.doors button { display: grid; justify-items: center; gap: 2px; padding: 0 0 4px; border: 0; border-radius: 12px; background: none; font-size: calc(12.5px * var(--cap)); line-height: 1.35; white-space: nowrap; }
.doors img { margin-bottom: 6px; }
.doors.excused img { opacity: 0.4; filter: grayscale(1); }
.excuse { margin: -8px 0; }
.group h2 { flex: 1; }
.group { flex-wrap: nowrap; }
.pair { gap: 8px 12px; }
.entry { display: -webkit-box; overflow: hidden; white-space: pre-line; -webkit-box-orient: vertical; -webkit-line-clamp: 4; }
.entry svg { width: 16px; height: 16px; margin-right: 8px; color: var(--accent); vertical-align: -2px; }
.head .link { margin: -10px 0; }
</style>
