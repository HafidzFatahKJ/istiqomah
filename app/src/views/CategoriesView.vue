<script setup>
import { ref } from 'vue'
import CategoryForm from '../components/CategoryForm.vue'
import PixelIcon from '../components/PixelIcon.vue'
import { groups, state } from '../lib/store'

const emit = defineEmits(['open'])
const editing = ref(null)
const count = (id) => groups.value.find((group) => group.id === id).habits.length
</script>

<template>
  <div class="stack">
    <div class="back"><button class="btn alt step" aria-label="Kembali ke Habit" @click="emit('open', 'habits')">&lsaquo;</button><h1>Kategori habit</h1></div>
    <p>Ketuk kategori untuk mengganti nama, ikon, atau warnanya. Yang tidak dipakai bisa disembunyikan.</p>
    <section class="card"><ul class="rows"><li v-for="item in state.categories" :key="item.id"><button class="item" :style="{ '--tone': `var(--tone-${item.tone})` }" @click="editing = item"><span class="badge"><PixelIcon :name="item.icon" /></span><span class="label"><span class="strong">{{ item.name }}</span><span class="sub">{{ item.hidden ? 'Disembunyikan' : `${count(item.id)} habit` }}</span></span><span class="soft" aria-hidden="true">&rsaquo;</span></button></li></ul></section>
    <button class="btn wide" @click="editing = {}">Tambah kategori</button>
    <CategoryForm v-if="editing" list="categories" :item="editing" @close="editing = null" />
  </div>
</template>
