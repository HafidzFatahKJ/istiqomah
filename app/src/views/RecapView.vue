<script setup>
import { computed, ref } from 'vue'
import MonthNav from '../components/MonthNav.vue'
import SubTabs from '../components/SubTabs.vue'
import { CALENDAR_TABS, dateText, dayKey, dayRate, fromKey, monthCells, monthCount, monthSummary, streak } from '../lib/logic'
import { DAYS, groups as categories, now, state } from '../lib/store'

const emit = defineEmits(['open'])
const month = ref(new Date(now.value.getFullYear(), now.value.getMonth(), 1))
const today = computed(() => dayKey(now.value))
const cells = computed(() => monthCells(month.value).map((date) => {
  if (!date) return null
  const key = dayKey(date)
  const past = key <= today.value
  const rate = past ? dayRate(state, date) : null
  const excused = past && !!state.excused[key]
  const status = excused ? 'berhalangan' : rate === null ? 'tidak ada catatan' : `${Math.round(rate * 100)}% selesai`
  return { date, key, excused, rate, label: `${dateText(date, { day: 'numeric', month: 'long' })}, ${status}`, tone: excused ? 'excused' : rate === 1 ? 'full' : rate > 0.7 ? 'high' : rate > 0.4 ? 'mid' : '' }
}))
const groups = computed(() => categories.value.map(({ id, name }) => ({
  name,
  habits: state.habits.filter((habit) => habit.group === id && habit.archived !== habit.created)
    .map((habit) => ({ ...habit, ...monthCount(habit, state, month.value, fromKey(today.value)), streak: streak(habit, state, fromKey(today.value)) })).filter((habit) => habit.due),
})).filter((group) => group.habits.length))
const summary = computed(() => {
  const end = fromKey(today.value)
  const before = monthSummary(state, new Date(month.value.getFullYear(), month.value.getMonth() - 1, 1), end).average
  const { average, perfect } = monthSummary(state, month.value, end)
  const change = average === null || before === null ? null : Math.round(average * 100) - Math.round(before * 100)
  return { average, perfect, change }
})
</script>

<template>
  <div class="stack">
    <SubTabs :tabs="CALENDAR_TABS" current="recap" @open="emit('open', $event)" />
    <MonthNav v-model="month" />
    <section v-if="summary.average !== null" class="card">
      <div><span class="soft">Rata-rata habit selesai</span><p class="total">{{ Math.round(summary.average * 100) }}%</p></div>
      <span v-if="summary.change !== null" :class="summary.change > 0 ? 'up' : 'soft'">{{ summary.change > 0 ? `Naik ${summary.change} poin dari bulan lalu` : summary.change < 0 ? `Turun ${-summary.change} poin dari bulan lalu` : 'Sama seperti bulan lalu' }}</span>
      <span>{{ summary.perfect }} hari semua habit selesai</span>
    </section>
    <div class="calendar">
      <span v-for="name in DAYS" :key="name" class="soft">{{ name }}</span>
      <template v-for="(cell, index) in cells" :key="index">
        <span v-if="!cell"></span>
        <button v-else class="day" :class="[cell.tone, { today: cell.key === today }]" :disabled="cell.rate === null && !cell.excused" :aria-label="cell.label" @click="emit('open', 'today', cell.date)">
          <span>{{ cell.date.getDate() }}</span><small v-if="cell.excused" class="tight">udzur</small><small v-else-if="cell.rate !== null && cell.rate < 1">{{ Math.round(cell.rate * 100) }}%</small>
        </button>
      </template>
    </div>
    <p class="soft">Ada yang lupa dicentang? Ketuk tanggalnya untuk melengkapi.</p>
    <section v-for="group in groups" :key="group.name" class="card">
      <h2>{{ group.name }}</h2>
      <ul class="rows list">
        <li v-for="habit in group.habits" :key="habit.id">
          <div class="head"><span>{{ habit.title }}</span><span class="num">{{ habit.done }}/{{ habit.due }}</span></div>
          <div class="bar" aria-hidden="true"><i :style="{ width: `${(habit.done / habit.due) * 100}%` }"></i></div>
          <span v-if="habit.streak && !habit.archived" class="soft small">{{ habit.streak }} hari beruntun</span>
        </li>
      </ul>
    </section>
    <p v-if="!groups.length" class="card">Belum ada catatan pada bulan ini.</p>
  </div>
</template>

<style scoped>
.mid { background: var(--mid); }
.high { background: var(--high); }
.excused { background: var(--off); }
/* Hari 100% menjadi ubin bintang. */
.full { align-content: center; padding: 0; background: var(--tile) center / 48px; image-rendering: pixelated; }
.full span { padding: 2px 6px; border-radius: 6px; background: #fff3cf; color: #1c2350; }
.list { gap: 14px; }
.list li + li { border: 0; }
.list li { display: grid; gap: 6px; }
</style>
