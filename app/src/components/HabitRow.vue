<script setup>
import { computed } from 'vue'
import { dayKey, fromKey, habitCount, streak } from '../lib/logic'
import { addCount, now, state, toggle } from '../lib/store'

const props = defineProps({ habit: Object, day: String })
const done = computed(() => !!state.log[props.day]?.includes(props.habit.id))
const days = computed(() => streak(props.habit, state, fromKey(dayKey(now.value))))
const count = computed(() => habitCount(props.habit, state, props.day))
const step = computed(() => props.habit.step ?? 1)
const amount = computed(() => `${count.value} dari ${props.habit.target}${props.habit.unit ? ` ${props.habit.unit}` : ''}`)
</script>

<template>
  <div class="row">
    <button class="item" :class="{ on: done }" :aria-label="`${habit.title}, ${habit.target > 1 ? `${amount}, ` : ''}${done ? 'selesai' : 'belum'}`" @click="toggle(habit.id, day)">
      <i class="box" aria-hidden="true"></i>
      <span class="label">{{ habit.title }}<span v-if="habit.target > 1" class="sub">{{ amount }}</span><span v-if="days" class="sub">{{ days }} hari beruntun</span></span>
    </button>
    <span v-if="habit.target > 1" class="count">
      <button class="btn alt step" :aria-label="`Kurangi ${habit.title} ${step}`" :disabled="!count" @click="addCount(habit, day, count - step)">&minus;</button>
      <button class="btn alt step" :aria-label="`Tambah ${habit.title} ${step}`" @click="addCount(habit, day, count + step)">+</button>
    </span>
  </div>
</template>

<style scoped>
.row { display: flex; align-items: center; gap: 8px; }
.item { flex: 1; min-width: 0; flex-wrap: nowrap; }
.count { display: flex; flex: none; gap: 6px; }
</style>
