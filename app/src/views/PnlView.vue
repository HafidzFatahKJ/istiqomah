<script setup>
import { computed, ref } from 'vue'
import MonthNav from '../components/MonthNav.vue'
import PnlForm from '../components/PnlForm.vue'
import SubTabs from '../components/SubTabs.vue'
import TxForm from '../components/TxForm.vue'
import WalletForm from '../components/WalletForm.vue'
import { MONEY_TABS } from '../lib/finance'
import { dateText, dayKey, fromKey, monthCells, pnlSummary } from '../lib/logic'
import { DAYS, money, now, openWallets, saldo, state, tone, trading, walletMoney } from '../lib/store'

const emit = defineEmits(['open'])
const adding = ref(false)
const moving = ref(false)
const target = computed(() => openWallets.value.find(({ kind }) => kind !== 'trading' && kind !== 'goal'))
const month = ref(new Date(now.value.getFullYear(), now.value.getMonth(), 1))
const editing = ref(null)
const today = computed(() => dayKey(now.value))
const prefix = computed(() => dayKey(month.value).slice(0, 7))
const summary = computed(() => pnlSummary(state.pnl, prefix.value))
const notes = computed(() => Object.entries(state.pnl).filter(([key]) => key.startsWith(prefix.value)).sort().reverse())
const cells = computed(() => monthCells(month.value).map((date) => {
  if (!date) return null
  const key = dayKey(date)
  const entry = state.pnl[key]
  return { date, key, entry, text: entry && compact(entry.amount), label: `${dateText(date, { day: 'numeric', month: 'long' })}, ${entry ? `${money(entry.amount)} ${state.currency}` : 'belum dicatat'}` }
}))

/** Angka ringkas untuk kotak kalender. */
function compact(value) {
  const size = Math.abs(value)
  const text = size.toLocaleString('id-ID', size >= 1000 ? { notation: 'compact', maximumFractionDigits: 0 } : { maximumFractionDigits: size < 1 ? 1 : 0 })
  return `${value < 0 ? '-' : value > 0 ? '+' : ''}${text.replace(/\s/g, '')}`
}
</script>

<template>
  <div class="stack">
    <SubTabs :tabs="MONEY_TABS" current="pnl" @open="emit('open', $event)" />
    <MonthNav v-model="month" />
    <section class="card">
      <div><span class="soft">PnL bulan ini</span><br /><span class="total" :class="tone(summary.total)">{{ money(summary.total) }} {{ state.currency }}</span><br /><span>{{ summary.up }} hari untung, {{ summary.down }} hari rugi</span></div>
    </section>
    <button class="btn wide" @click="editing = today">Catat PnL hari ini</button>
    <section class="card">
      <template v-if="trading">
        <div class="head"><h2>Saldo {{ trading.name }}</h2><span class="strong">{{ walletMoney(trading, saldo[trading.id]) }}</span></div>
        <p class="soft">PnL harian mengubah saldo ini. Uangnya baru bisa dibelanjakan setelah kamu mencatat penarikan.</p>
        <button v-if="target" class="btn alt wide" @click="moving = true">Tarik ke dompet</button>
      </template>
      <template v-else><h2>Hubungkan ke keuangan</h2><p class="soft">Buat dompet trading supaya PnL ikut dihitung dalam total uangmu.</p><button class="btn alt wide" @click="adding = true">Buat dompet trading</button></template>
    </section>
    <div class="calendar">
      <span v-for="name in DAYS" :key="name" class="soft">{{ name }}</span>
      <template v-for="(cell, index) in cells" :key="index">
        <span v-if="!cell"></span>
        <button v-else class="day" :class="[cell.entry && tone(cell.entry.amount), { today: cell.key === today }]" :disabled="cell.key > today" :aria-label="cell.label" @click="editing = cell.key">
          <span>{{ cell.date.getDate() }}</span><small v-if="cell.entry" :class="{ tight: cell.text.length > 4 }">{{ cell.text }}</small>
        </button>
      </template>
    </div>
    <p class="soft">Ketuk tanggal untuk mengisi atau mengubah.</p>
    <section v-if="notes.length" class="card">
      <h2>Catatan</h2>
      <hr />
      <ul class="rows">
        <li v-for="[key, entry] in notes" :key="key">
          <button class="item" @click="editing = key">
            <span>{{ dateText(fromKey(key), { weekday: 'short', day: 'numeric', month: 'short' }) }}<span v-if="entry.note" class="soft"><br />{{ entry.note }}</span></span>
            <span class="end" :class="tone(entry.amount)">{{ money(entry.amount) }}</span>
          </button>
        </li>
      </ul>
    </section>
    <WalletForm v-if="adding" kind="trading" @close="adding = false" />
    <TxForm v-if="moving" :tx="{ type: 'move', wallet: trading.id, to: target.id }" @close="moving = false" />
    <PnlForm v-if="editing" :day="editing" @close="editing = null" />
  </div>
</template>

<style scoped>
.day.up { background: var(--win); color: var(--ink); }
.day.down { background: var(--lose); color: var(--ink); }
</style>
