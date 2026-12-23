<script setup>
import { onMounted, ref } from 'vue'
import { toast } from '../lib/store'

// Lembar dari bawah layar yang dipakai semua form.
defineProps({ title: String })
const emit = defineEmits(['close'])
const dialog = ref()
const id = `sheet-${Math.random().toString(36).slice(2, 8)}`
onMounted(() => dialog.value.showModal())
/** Peristiwa close dari browser bisa terlambat, lalu ikut menutup lembar yang dibuka berikutnya. Jadi langsung ditutup di sini. */
function close() {
  dialog.value.close()
  emit('close')
}
defineExpose({ close })
</script>

<template>
  <dialog ref="dialog" :aria-labelledby="id" @close="$event.target === dialog && emit('close')">
    <div class="top"><h2 :id="id">{{ title }}</h2><button type="button" class="btn alt step" aria-label="Tutup" @click="close">&times;</button></div>
    <slot />
    <div v-if="toast" class="undo" role="status"><span>{{ toast.text }}</span><button v-if="toast.undo" class="btn" @click="toast.undo()">Urungkan</button></div>
  </dialog>
</template>

<style scoped>
.top { display: flex; align-items: center; justify-content: space-between; gap: 12px; margin-bottom: 16px; }
h2 { font-size: 20px; }
.undo { position: sticky; bottom: 0; display: flex; align-items: center; justify-content: space-between; gap: 10px; margin-top: 16px; padding: 8px 8px 8px 16px; border: 1px solid var(--line); border-radius: 14px; background: var(--card); }
</style>
