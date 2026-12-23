<script setup>
import { computed, ref } from 'vue'
import JournalForm from '../components/JournalForm.vue'
import MonthNav from '../components/MonthNav.vue'
import PixelIcon from '../components/PixelIcon.vue'
import { MOODS, dateText, dayKey, fromKey } from '../lib/logic'
import { now, state } from '../lib/store'

const emit = defineEmits(['open'])
const month = ref(new Date(now.value.getFullYear(), now.value.getMonth(), 1))
const editing = ref('')
const today = computed(() => dayKey(now.value))
const entries = computed(() => Object.entries(state.journal).filter(([key]) => key.startsWith(dayKey(month.value).slice(0, 7))).sort().reverse())
const moods = computed(() => MOODS.map(([name, icon, tone], index) => ({ name, icon, tone, count: entries.value.filter(([, item]) => item.mood === index + 1).length })).filter(({ count }) => count))
</script>

<template>
  <div class="stack">
    <div class="back"><button class="btn alt step" aria-label="Kembali ke Lainnya" @click="emit('open', 'more')">&lsaquo;</button><h1>Jurnal</h1></div>
    <button class="btn wide" @click="editing = today">{{ state.journal[today] ? 'Ubah jurnal hari ini' : 'Tulis jurnal hari ini' }}</button>
    <MonthNav v-model="month" />
    <section v-if="moods.length" class="card"><h2>Suasana hati bulan ini</h2><div class="chips"><span v-for="item in moods" :key="item.name" class="chip" :style="{ '--tone': `var(--tone-${item.tone})` }"><PixelIcon :name="item.icon" />{{ item.name }} {{ item.count }} hari</span></div></section>
    <section v-if="entries.length" class="card"><ul class="rows"><li v-for="[key, item] in entries" :key="key"><button class="item" @click="editing = key"><span class="badge" :style="{ '--tone': `var(--tone-${MOODS[item.mood - 1]?.[2] ?? 1})` }"><PixelIcon :name="MOODS[item.mood - 1]?.[1] ?? 'pena'" /></span><span class="label"><span class="strong">{{ dateText(fromKey(key), { weekday: 'long', day: 'numeric', month: 'short' }) }}</span><span class="sub text">{{ item.text || MOODS[item.mood - 1]?.[0] }}</span></span></button></li></ul></section>
    <p v-else class="soft">Belum ada jurnal di bulan ini.</p>
    <JournalForm v-if="editing" :key="editing" :day="editing" @close="editing = ''" />
  </div>
</template>

<style scoped>
.text { display: -webkit-box; overflow: hidden; white-space: pre-line; -webkit-box-orient: vertical; -webkit-line-clamp: 3; }
</style>
