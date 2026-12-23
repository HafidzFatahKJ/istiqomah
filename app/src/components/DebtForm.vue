<script setup>
import { computed, reactive, ref } from 'vue'
import AppSheet from './AppSheet.vue'
import MoneyField from './MoneyField.vue'
import { dayKey } from '../lib/logic'
import { debtOf, now, openWallets, payDebt, removeDebt, rupiah, saveDebt } from '../lib/store'

// Tanpa debt: membuat utang atau piutang baru. Dengan debt: mencatat pembayaran, mengubah, atau menghapus.
const props = defineProps({ debt: Object })
const emit = defineEmits(['close'])
const sheet = ref()
const editing = ref(!props.debt)
const { id, kind = 'owe', person = '', amount = null, date = dayKey(now.value), due = '', note = '' } = props.debt ?? {}
const form = reactive({ id, kind, person, amount, date, due, note })
const status = computed(() => props.debt && debtOf(props.debt))
const wallets = computed(() => openWallets.value.filter((item) => item.kind !== 'trading' && item.kind !== 'goal'))
const wallet = ref(wallets.value[0]?.id ?? '')
const paid = ref(status.value?.left || null)
const payDate = ref(dayKey(now.value))
const owe = computed(() => form.kind === 'owe')
const tooMuch = computed(() => paid.value > status.value?.left)

function save() {
  if (!form.amount) return
  saveDebt({ ...form, person: form.person.trim(), note: form.note.trim() }, wallet.value)
  sheet.value.close()
}
function pay() {
  if (!paid.value || tooMuch.value) return
  payDebt(props.debt, { amount: paid.value, wallet: wallet.value, date: payDate.value })
  sheet.value.close()
}
function remove() {
  removeDebt(props.debt.id)
  sheet.value.close()
}
</script>

<template>
  <AppSheet ref="sheet" :title="debt ? `${owe ? 'Utang ke' : 'Piutang dari'} ${debt.person}` : 'Utang piutang baru'" @close="emit('close')">
    <form v-if="!editing" @submit.prevent="pay">
      <div class="stack tight">
        <div class="head"><span>Sisa</span><span class="strong">{{ rupiah(status.left) }}</span></div>
        <div class="bar" aria-hidden="true"><i :style="{ width: `${status.part * 100}%` }"></i></div>
        <p class="soft small">Sudah dibayar {{ rupiah(status.paid) }} dari {{ rupiah(debt.amount) }}</p>
        <p v-if="debt.note" class="soft">{{ debt.note }}</p>
      </div>
      <template v-if="status.left">
        <MoneyField v-model="paid" :label="owe ? 'Bayar sekarang' : 'Uang yang diterima'" big />
        <p v-if="tooMuch" class="down small" role="alert">Jumlahnya lebih besar dari sisa {{ rupiah(status.left) }}.</p>
        <div class="pair">
          <label class="field"><span>{{ owe ? 'Bayar dari' : 'Masuk ke' }}</span><select v-model="wallet"><option v-for="item in wallets" :key="item.id" :value="item.id">{{ item.name }}</option><option value="">Tidak lewat dompet</option></select></label>
          <label class="field"><span>Tanggal</span><input v-model="payDate" type="date" required min="2000-01-01" :max="dayKey(now)" /></label>
        </div>
        <button class="btn wide" :disabled="!paid || tooMuch">Catat pembayaran</button>
      </template>
      <p v-else class="up strong">Lunas</p>
      <div class="actions"><button type="button" class="btn alt" @click="editing = true">Ubah</button><button type="button" class="btn alt bad" @click="remove">Hapus</button></div>
    </form>
    <form v-else @submit.prevent="save">
      <div v-if="!debt" class="segment"><label :class="{ on: owe }"><input v-model="form.kind" class="hidden-input" type="radio" name="jenis" value="owe" />Saya meminjam</label><label :class="{ on: !owe }"><input v-model="form.kind" class="hidden-input" type="radio" name="jenis" value="lend" />Saya meminjamkan</label></div>
      <label class="field"><span>{{ owe ? 'Pinjam dari siapa' : 'Dipinjam siapa' }}</span><input v-model="form.person" required pattern=".*\S.*" maxlength="40" autocomplete="off" /></label>
      <MoneyField v-model="form.amount" label="Jumlah" big />
      <label v-if="!debt" class="field"><span>{{ owe ? 'Uangnya masuk ke' : 'Uangnya diambil dari' }}</span><select v-model="wallet"><option v-for="item in wallets" :key="item.id" :value="item.id">{{ item.name }}</option><option value="">Jangan ubah dompet</option></select><span class="soft small">Pilih Jangan ubah dompet jika pinjamannya sudah lama.</span></label>
      <div class="pair">
        <label class="field"><span>Tanggal pinjam</span><input v-model="form.date" type="date" required min="2000-01-01" :max="dayKey(now)" /></label>
        <label class="field"><span>Jatuh tempo <span class="small soft">(boleh kosong)</span></span><input v-model="form.due" type="date" min="2000-01-01" max="2076-12-31" /></label>
      </div>
      <p class="soft small">Pengingat muncul jam 09.00 pada tanggal jatuh tempo.</p>
      <label class="field"><span>Catatan <span class="small soft">(boleh kosong)</span></span><input v-model="form.note" maxlength="200" autocomplete="off" /></label>
      <button class="btn wide" :disabled="!form.amount">Simpan</button>
    </form>
  </AppSheet>
</template>

<style scoped>
.tight { gap: 8px; }
</style>
