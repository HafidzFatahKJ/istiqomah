<script setup>
import { computed, ref } from 'vue'
import PixelIcon from '../components/PixelIcon.vue'
import PnlForm from '../components/PnlForm.vue'
import SubTabs from '../components/SubTabs.vue'
import TxForm from '../components/TxForm.vue'
import TxRow from '../components/TxRow.vue'
import WalletForm from '../components/WalletForm.vue'
import WalletStarter from '../components/WalletStarter.vue'
import { MONEY_TABS, WALLET_KINDS, byDay, flow, toRupiah } from '../lib/finance'
import { dateText, dayKey, fromKey } from '../lib/logic'
import { now, online, openWallets, rate, rupiah, saldo, state, total, trading, walletMoney } from '../lib/store'

const emit = defineEmits(['open'])
const ICONS = { cash: 'dinar', bank: 'rumah', ewallet: 'dompet', trading: 'grafik' }
const form = ref(null) // catatan uang
const wallet = ref(null) // { wallet } atau { kind }
const pnl = ref(false)
const today = computed(() => dayKey(now.value))
const wallets = computed(() => openWallets.value.filter(({ kind }) => kind !== 'goal'))
const saved = computed(() => openWallets.value.filter(({ kind }) => kind === 'goal').reduce((sum, { id }) => sum + saldo.value[id], 0))
const month = computed(() => flow(state.tx, today.value.slice(0, 7)))
const spending = computed(() => {
  const list = state.moneyCats.filter((item) => item.type === 'out' && month.value.byCategory[item.id]).map((item) => ({ id: item.id, name: item.name, amount: month.value.byCategory[item.id] })).sort((a, b) => b.amount - a.amount)
  return list.slice(0, 5).map((item) => ({ ...item, part: item.amount / list[0].amount }))
})
const recent = computed(() => byDay(state.tx, (item) => ['in', 'out', 'move'].includes(item.type), 5).flatMap(([, items]) => items))
const foreign = computed(() => trading.value && state.currency !== 'IDR')
const estimate = computed(() => foreign.value && toRupiah(saldo.value[trading.value.id], state.currency, rate.value))
const rateText = computed(() => {
  if (!foreign.value) return ''
  if (!rate.value) return 'Dompet trading belum ikut dihitung karena kurs belum ada. Sambungkan internet, atau isi kursnya di Rencana.'
  const source = state.settings.rate ? 'isian kamu' : dateText(fromKey(online.value.rate.date || online.value.rate.day), { day: 'numeric', month: 'short' })
  return `Perkiraan, dengan kurs ${rupiah(rate.value)} per USD (${source}).`
})
</script>

<template>
  <div class="stack">
    <SubTabs :tabs="MONEY_TABS" current="money" @open="emit('open', $event)" />
    <h1 class="sr">Keuangan</h1>
    <section v-if="!wallets.length" class="card">
      <h2>Mulai dari uang yang kamu punya</h2>
      <p>Pilih tempat kamu menyimpan uang, lalu isi jumlahnya sekarang. Semuanya bisa diubah nanti.</p>
      <WalletStarter />
    </section>
    <template v-else>
      <section class="card">
        <div><span class="soft">Total uangmu</span><p class="total">{{ rupiah(total.total) }}</p><p v-if="rateText" class="soft small">{{ rateText }}</p></div>
        <div class="flow">
          <div><span class="soft small">Masuk bulan ini</span><span class="strong up">{{ rupiah(month.in) }}</span></div>
          <div><span class="soft small">Keluar bulan ini</span><span class="strong">{{ rupiah(month.out) }}</span></div>
        </div>
      </section>
      <div class="quick">
        <button class="btn" @click="form = { type: 'out' }">Catat uang</button>
        <button class="btn alt" @click="trading ? (pnl = true) : (wallet = { kind: 'trading' })">{{ trading ? 'Catat PnL' : 'Hubungkan PnL' }}</button>
      </div>

      <section class="card">
        <div class="head"><h2>Dompet kita</h2><button class="link" @click="wallet = { kind: 'cash' }">+ Tambah</button></div>
        <ul class="rows">
          <li v-for="item in wallets" :key="item.id"><button class="item" @click="wallet = { wallet: item }">
            <span class="badge"><PixelIcon :name="ICONS[item.kind]" /></span><span class="label"><span class="strong">{{ item.name }}</span><span class="sub">{{ WALLET_KINDS[item.kind] }}</span></span>
            <span class="end"><span class="strong" :class="{ down: saldo[item.id] < 0 }">{{ walletMoney(item, saldo[item.id]) }}</span><span v-if="item.kind === 'trading' && estimate" class="sub">sekitar {{ rupiah(estimate) }}</span></span>
          </button></li>
          <li v-if="saved"><button class="item" @click="emit('open', 'plan')"><span class="badge"><PixelIcon name="target" /></span><span class="label"><span class="strong">Target tabungan</span><span class="sub">Lihat di Rencana</span></span><span class="end strong">{{ rupiah(saved) }}</span></button></li>
        </ul>
        <button v-if="trading && wallets.length > 1" class="btn alt wide" @click="form = { type: 'move', wallet: trading.id, to: wallets.find((item) => item.id !== trading.id).id }">Tarik uang dari trading</button>
      </section>

      <section v-if="spending.length" class="card">
        <h2>Pengeluaran terbesar bulan ini</h2>
        <ul class="spend"><li v-for="item in spending" :key="item.id"><div class="head"><span>{{ item.name }}</span><span class="strong num">{{ rupiah(item.amount) }}</span></div><div class="bar" aria-hidden="true"><i :style="{ width: `${item.part * 100}%` }"></i></div></li></ul>
      </section>

      <section class="card">
        <div class="head"><h2>Catatan terbaru</h2><button v-if="recent.length" class="link" @click="emit('open', 'tx')">Lihat semua</button></div>
        <ul v-if="recent.length" class="rows"><li v-for="item in recent" :key="item.id"><TxRow :tx="item" @click="form = item" /></li></ul>
        <p v-else class="soft">Belum ada catatan. Ketuk Catat uang setiap kali ada uang keluar atau masuk.</p>
      </section>
    </template>
    <TxForm v-if="form" :tx="form" @close="form = null" />
    <WalletForm v-if="wallet" v-bind="wallet" @close="wallet = null" />
    <PnlForm v-if="pnl" :day="today" @close="pnl = false" />
  </div>
</template>

<style scoped>
.flow { display: grid; grid-template-columns: repeat(auto-fit, minmax(120px, 1fr)); gap: 12px; padding-top: 12px; border-top: 1px solid var(--line); }
.flow span { display: block; }
.quick { display: grid; grid-template-columns: repeat(auto-fit, minmax(130px, 1fr)); gap: 8px; }
.spend { display: grid; gap: 14px; padding: 0; list-style: none; }
.spend li { display: grid; gap: 6px; }
.link { margin: -10px 0; }
</style>
