<script setup>
import { computed, ref } from 'vue'
import AppSheet from './AppSheet.vue'
import MoneyField from './MoneyField.vue'
import { WALLET_KINDS } from '../lib/finance'
import { dayKey } from '../lib/logic'
import { addWallet, correctBalance, now, removeWallet, saldo, saveItem, state, trading, walletMoney } from '../lib/store'

// Dipakai untuk dompet dan target tabungan (kind 'goal').
const props = defineProps({ wallet: Object, kind: { type: String, default: 'cash' } })
const emit = defineEmits(['close'])
const sheet = ref()
const balance = props.wallet ? saldo.value[props.wallet.id] : null
const name = ref(props.wallet?.name ?? (props.kind === 'trading' ? 'Akun trading' : ''))
const kind = ref(props.wallet?.kind ?? props.kind)
const start = ref(balance === null ? null : Math.abs(balance))
const negative = ref(balance < 0)
const target = ref(props.wallet?.target ?? null)
const due = ref(props.wallet?.due ?? '')
const goal = computed(() => kind.value === 'goal')
const currency = computed(() => (kind.value === 'trading' ? state.currency : 'IDR'))
const kinds = computed(() => Object.entries(WALLET_KINDS).filter(([id]) => id !== 'trading' || !trading.value))
const title = computed(() => `${props.wallet ? 'Ubah' : 'Tambah'} ${goal.value ? 'target' : 'dompet'}`)

function save() {
  const label = name.value.trim()
  if (goal.value && !target.value) return
  if (props.wallet) {
    saveItem('wallets', { id: props.wallet.id, name: label, ...(goal.value && { target: target.value, due: due.value }) })
    if (!goal.value && start.value !== null) correctBalance(props.wallet.id, negative.value ? -start.value : start.value)
  } else addWallet({ name: label, kind: kind.value, start: start.value ?? 0, target: target.value, due: due.value })
  sheet.value.close()
}
function remove() {
  removeWallet(props.wallet.id)
  sheet.value.close()
}
</script>

<template>
  <AppSheet ref="sheet" :title="title" @close="emit('close')">
    <form @submit.prevent="save">
      <label class="field"><span>Nama</span><input v-model="name" required pattern=".*\S.*" maxlength="40" autocomplete="off" :placeholder="goal ? 'Misalnya Umrah' : 'Misalnya Uang tunai'" /></label>
      <fieldset v-if="!goal && !wallet" class="field">
        <legend>Jenis</legend>
        <div class="chips"><label v-for="[id, label] in kinds" :key="id" class="chip" :class="{ on: kind === id }"><input v-model="kind" class="hidden-input" type="radio" name="jenis" :value="id" />{{ label }}</label></div>
      </fieldset>
      <template v-if="goal">
        <MoneyField v-model="target" label="Jumlah yang ingin dicapai" />
        <label class="field"><span>Tercapai sebelum <span class="small soft">(boleh kosong)</span></span><input v-model="due" type="date" :min="dayKey(now)" max="2076-12-31" /></label>
        <p v-if="wallet && balance" class="soft small">Terkumpul {{ walletMoney(wallet, balance) }}. Untuk menghapus target ini, pindahkan dulu uangnya ke dompet lain.</p>
      </template>
      <template v-else>
        <MoneyField v-model="start" label="Uang yang ada sekarang" :currency="currency" big :optional="!wallet" :hint="wallet ? 'Isi sesuai uang yang benar-benar ada. Selisihnya dicatat sebagai penyesuaian.' : 'Belum punya uang? Kosongkan atau isi 0.'" />
        <label v-if="balance < 0" class="item" :class="{ on: negative }"><input v-model="negative" class="hidden-input" type="checkbox" /><i class="box" aria-hidden="true"></i><span class="label">Saldonya masih minus</span></label>
        <p v-if="kind === 'trading'" class="soft small">PnL yang kamu catat mulai {{ wallet ? 'dompet ini dibuat' : 'hari ini' }} menambah atau mengurangi dompet ini.</p>
      </template>
      <div class="actions">
        <button class="btn">Simpan</button>
        <button v-if="wallet && (!goal || !balance)" type="button" class="btn alt bad" @click="remove">Hapus</button>
      </div>
    </form>
  </AppSheet>
</template>
