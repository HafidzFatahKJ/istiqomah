<script setup>
import { computed } from 'vue'
import HabitRow from '../components/HabitRow.vue'
import PixelIcon from '../components/PixelIcon.vue'
import VerseCard from '../components/VerseCard.vue'
import { FASTING } from '../lib/explain'
import { fasting, hijriEvent, hijriText } from '../lib/hijri'
import { addDays, dateText, dayKey, isPlanned } from '../lib/logic'
import { TIMES, cityName, nextSalat } from '../lib/online'
import { khatamState, verseName } from '../lib/quran'
import { connected, khatam, nextText, now, online, state, syncing } from '../lib/store'

const emit = defineEmits(['open'])
const today = computed(() => dayKey(now.value))
const schedule = computed(() => online.value.schedule[today.value])
const next = computed(() => nextSalat(online.value.schedule, now.value))
const habits = computed(() => state.habits.filter((habit) => habit.group === 'ibadah' && isPlanned(habit, now.value)))
const fast = computed(() => fasting(now.value, state.settings.hijriShift))
const progress = computed(() => khatam.value && khatamState(khatam.value, today.value))
const last = computed(() => state.settings.quran.last)
const menu = computed(() => [
  ['quran', "Al-Qur'an", progress.value?.todo ? `Target hari ini tinggal ${progress.value.todo} halaman` : last.value ? `Terakhir ${verseName(last.value.surah, last.value.ayat)}` : 'Per ayat atau per halaman', 'buku'],
  ['dzikir', 'Dzikir dan tasbih', 'Pagi, petang, dan setelah salat', 'tasbih'],
  ['qibla', 'Arah kiblat', 'Kompas dan arah dari tempatmu', 'kiblat'],
])
/** Puasa dan hari besar dalam 30 hari ke depan, paling banyak 5. Puasa Ramadan cukup ditandai hari pertamanya. */
const upcoming = computed(() => Array.from({ length: 30 }, (_, index) => addDays(now.value, index + 1)).map((date) => {
  const found = fasting(date, state.settings.hijriShift)
  return { date, event: hijriEvent(date, state.settings.hijriShift), fast: found?.kind === 'sunnah' ? found.text : '' }
}).filter((day) => day.event || day.fast).slice(0, 5))
</script>

<template>
  <div class="stack">
    <div><h1>Ibadah</h1><p class="soft">Sekitar {{ hijriText(now, state.settings.hijriShift) }}</p></div>
    <section class="card"><ul class="rows"><li v-for="[id, name, detail, icon] in menu" :key="id"><button class="item" @click="emit('open', id)"><span class="badge"><PixelIcon :name="icon" /></span><span class="label"><span class="strong">{{ name }}</span><span class="sub">{{ detail }}</span></span><span class="soft" aria-hidden="true">&rsaquo;</span></button></li></ul></section>
    <section class="card">
      <div class="head"><h2>Jadwal salat{{ online.city ? ` ${cityName(online.city)}` : '' }}</h2><button v-if="online.city" class="link" @click="emit('open', 'settings')">Ganti kota</button></div>
      <template v-if="schedule">
        <p v-if="nextText" class="strong">{{ nextText }}</p>
        <dl><div v-for="name in TIMES" :key="name" :class="{ next: next && dayKey(next.at) === today && next.id === name }"><dt>{{ name }}</dt><dd>{{ schedule[name] }}</dd></div></dl>
      </template>
      <template v-else-if="!online.city"><p class="soft">Pilih kotamu supaya jam salat muncul di sini.</p><button class="btn wide" @click="emit('open', 'settings')">Pilih kota</button></template>
      <p v-else class="soft">{{ syncing ? 'Sedang mengunduh jadwal.' : connected ? 'Jadwal hari ini belum tersedia. Coba perbarui di Pengaturan.' : 'Sambungkan internet untuk mengunduh jadwal hari ini.' }}</p>
    </section>

    <section v-if="fast" class="card"><h2>{{ fast.text }}</h2><p>{{ FASTING[fast.kind] }}</p></section>

    <section class="card">
      <div class="head"><h2>Ibadah hari ini</h2><button class="link" @click="emit('open', 'habits')">Atur</button></div>
      <p v-if="state.excused[today]" class="soft">Sedang berhalangan. Ibadah hari ini tidak dihitung.</p>
      <ul v-if="habits.length" class="rows"><li v-for="habit in habits" :key="habit.id"><HabitRow :habit="habit" :day="today" /></li></ul>
      <p v-else class="soft">Belum ada habit ibadah untuk hari ini.</p>
    </section>

    <VerseCard @open="(id, go) => emit('open', id, go)" />

    <section v-if="upcoming.length" class="card">
      <h2>Yang akan datang</h2>
      <ul class="rows"><li v-for="day in upcoming" :key="dayKey(day.date)" class="item"><span class="label"><span class="strong">{{ day.event || day.fast }}</span><span v-if="day.event && day.fast" class="sub">{{ day.fast }}</span></span><span class="end soft">{{ dateText(day.date, { weekday: 'short', day: 'numeric', month: 'short' }) }}</span></li></ul>
      <p class="soft small">Tanggalnya perkiraan. Ikuti pengumuman Kemenag.</p>
    </section>
  </div>
</template>

<style scoped>
dl { display: grid; grid-template-columns: repeat(auto-fit, minmax(130px, 1fr)); gap: 4px 16px; }
dl div { display: flex; justify-content: space-between; gap: 8px; padding: 8px 10px; border-radius: 10px; }
dt { text-transform: capitalize; }
dd { font-weight: 650; }
.next { background: var(--tint); color: var(--accent); font-weight: 700; }
.link { margin: -10px 0; }
</style>
