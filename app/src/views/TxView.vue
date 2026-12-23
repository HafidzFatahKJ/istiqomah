<script setup>
import { computed, ref } from 'vue'
import AppSheet from '../components/AppSheet.vue'
import MonthNav from '../components/MonthNav.vue'
import SubTabs from '../components/SubTabs.vue'
import TxForm from '../components/TxForm.vue'
import TxRow from '../components/TxRow.vue'
import { MONEY_TABS, byDay, flow } from '../lib/finance'
import { dateText, dayKey, fromKey } from '../lib/logic'
import { now, openWallets, removeTx, rupiah, state } from '../lib/store'

const emit = defineEmits(['open'])
const month = ref(new Date(now.value.getFullYear(), now.value.getMonth(), 1))
const wallet = ref('')
const form = ref(null)
const detail = ref(null) // penyesuaian dan utang hanya bisa dihapus
const sheet = ref()
const prefix = computed(() => dayKey(month.value).slice(0, 7))
const days = computed(() => byDay(state.tx, (item) => item.date.startsWith(prefix.value) && (!wallet.value || item.wallet === wallet.value || item.to === wallet.value)))
const sum = computed(() => flow(days.value.flatMap(([, items]) => items), prefix.value))
const spent = (items) => items.reduce((total, item) => (item.type === 'out' ? total + item.amount : total), 0)
const open = (item) => (['in', 'out', 'move'].includes(item.type) ? (form.value = item) : (detail.value = item))
function remove() {
  removeTx(detail.value.id)
  sheet.value.close()
}
</script>

<template>
  <div class="stack">
    <SubTabs :tabs="MONEY_TABS" current="tx" @open="emit('open', $event)" />
    <MonthNav v-model="month" />
    <label v-if="state.wallets.length > 1" class="field"><span>Dompet</span><select v-model="wallet"><option value="">Semua dompet</option><option v-for="item in state.wallets" :key="item.id" :value="item.id">{{ item.name }}{{ item.archived ? ' (dihapus)' : '' }}</option></select></label>
    <section class="card sum"><div><span class="soft small">Masuk</span><br /><span class="strong up">{{ rupiah(sum.in) }}</span></div><div><span class="soft small">Keluar</span><br /><span class="strong">{{ rupiah(sum.out) }}</span></div></section>
    <button class="btn wide" @click="openWallets.length ? (form = { type: 'out' }) : emit('open', 'money')">{{ openWallets.length ? 'Catat uang' : 'Buat dompet dulu' }}</button>
    <section v-for="[day, items] in days" :key="day" class="card">
      <div class="head"><h2>{{ dateText(fromKey(day), { weekday: 'long', day: 'numeric', month: 'short' }) }}</h2><span v-if="spent(items)" class="soft">Keluar {{ rupiah(spent(items)) }}</span></div>
      <ul class="rows"><li v-for="item in items" :key="item.id"><TxRow :tx="item" @click="open(item)" /></li></ul>
    </section>
    <p v-if="!days.length" class="card soft">Belum ada catatan pada bulan ini.</p>
    <TxForm v-if="form" :tx="form" @close="form = null" />
    <AppSheet v-if="detail" ref="sheet" :title="detail.type === 'adjust' ? 'Penyesuaian saldo' : 'Catatan utang piutang'" @close="detail = null">
      <div class="stack">
        <TxRow :tx="detail" disabled />
        <p class="soft">{{ detail.type === 'adjust' ? 'Dibuat saat kamu menyamakan saldo dompet. Jika dihapus, saldonya kembali seperti sebelumnya.' : 'Jika dihapus, saldo dompet dan sisa utangnya ikut berubah.' }}</p>
        <button class="btn alt bad wide" @click="remove">Hapus catatan</button>
      </div>
    </AppSheet>
  </div>
</template>

<style scoped>
.sum { grid-template-columns: repeat(auto-fit, minmax(120px, 1fr)); }
</style>
