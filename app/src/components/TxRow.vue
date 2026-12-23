<script setup>
import { computed } from 'vue'
import PixelIcon from './PixelIcon.vue'
import { rupiah, state, walletMoney } from '../lib/store'

const props = defineProps({ tx: Object })
const find = (id) => state.wallets.find((wallet) => wallet.id === id)
const name = (id) => find(id)?.name ?? 'Dompet lama'
const row = computed(() => {
  const { type, amount, wallet, to, category, note, dir, pay, debt } = props.tx
  const own = (value) => (find(wallet) ? walletMoney(find(wallet), value) : rupiah(value))
  if (type === 'move') return { icon: 'pindah', title: `${name(wallet)} ke ${name(to)}`, sub: ['Pindah uang', note], text: own(amount), tone: 'soft' }
  if (type === 'adjust') return { icon: 'roda', title: 'Penyesuaian saldo', sub: [name(wallet)], text: `${amount > 0 ? '+' : ''}${own(amount)}`, tone: 'soft' }
  if (type === 'debt') {
    const lend = state.debts.find((item) => item.id === debt)?.kind === 'lend'
    return { icon: 'pesan', title: pay ? `Pembayaran ${lend ? 'piutang' : 'utang'}` : lend ? 'Piutang' : 'Utang', sub: [note, wallet && name(wallet)], text: `${dir > 0 ? '+' : '-'}${rupiah(amount)}`, tone: 'soft' }
  }
  const found = state.moneyCats.find((item) => item.id === category)
  return { icon: found?.icon, title: found?.name ?? 'Lainnya', sub: [name(wallet), note], text: `${type === 'in' ? '+' : '-'}${rupiah(amount)}`, tone: type === 'in' ? 'up' : '' }
})
</script>

<template><button class="item"><span class="badge"><PixelIcon :name="row.icon" /></span><span class="label"><span class="strong">{{ row.title }}</span><span class="sub">{{ row.sub.filter(Boolean).join(', ') }}</span></span><span class="end strong num" :class="row.tone">{{ row.text }}</span></button></template>
