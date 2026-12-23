<script setup>
import { computed, reactive, ref, watch } from 'vue'
import AppSheet from './AppSheet.vue'
import MoneyField from './MoneyField.vue'
import PixelIcon from './PixelIcon.vue'
import { toRupiah } from '../lib/finance'
import { dayKey } from '../lib/logic'
import { now, openWallets, rate, removeTx, saldo, saveTx, state, walletMoney } from '../lib/store'

// tx: catatan yang diubah, atau isian awal seperti { type: 'out', category: 'sedekah' }.
const props = defineProps({ tx: { type: Object, default: () => ({}) } })
const emit = defineEmits(['close'])
const TYPES = [['out', 'Keluar'], ['in', 'Masuk'], ['move', 'Pindah']]
const sheet = ref()
const everyday = computed(() => openWallets.value.filter(({ kind }) => kind !== 'trading' && kind !== 'goal'))
/** Dompet yang terakhir dipakai, supaya tidak perlu memilih ulang setiap kali. */
const lastUsed = () => Object.values(state.tx).filter((item) => (item.type === 'out' || item.type === 'in') && everyday.value.some(({ id }) => id === item.wallet)).reduce((last, item) => (!last || item.at > last.at ? item : last), null)?.wallet
const { id, type = 'out', amount = null, received = null, to = '', category = '', date = dayKey(now.value), note = '' } = props.tx
const form = reactive({ type, amount, received, to, category, date, note, wallet: props.tx.wallet ?? lastUsed() ?? everyday.value[0]?.id ?? '' })

const find = (key) => state.wallets.find((wallet) => wallet.id === key)
// Dompet yang sudah dihapus tetap muncul di catatan lama yang memakainya.
const options = computed(() => [...(form.type === 'move' ? openWallets.value : everyday.value), ...state.wallets.filter((wallet) => wallet.archived && (wallet.id === props.tx.wallet || wallet.id === to))])
const targets = computed(() => options.value.filter((wallet) => wallet.id !== form.wallet))
const categories = computed(() => state.moneyCats.filter((item) => item.type === form.type && (!item.hidden || item.id === form.category)))
const unit = (key) => (find(key)?.kind === 'trading' ? state.currency : 'IDR')
const from = computed(() => unit(form.wallet))
const into = computed(() => unit(form.to))
const exchange = computed(() => form.type === 'move' && !!form.to && from.value !== into.value)
/** Saldo setelah dicatat, jika hasilnya minus. */
const short = computed(() => {
  if (form.type === 'in' || !form.amount || !form.wallet) return null
  const before = id && type !== 'in' && props.tx.wallet === form.wallet ? amount : 0
  const left = saldo.value[form.wallet] + before - form.amount
  return left < 0 ? left : null
})
const invalid = computed(() => !form.amount || !form.wallet || (form.type === 'move' ? !form.to || (exchange.value && !form.received) : !form.category))

watch(() => form.type, () => {
  if (!categories.value.some((item) => item.id === form.category)) form.category = ''
  if (!options.value.some((item) => item.id === form.wallet)) form.wallet = options.value[0]?.id ?? ''
}, { immediate: true })
watch(() => form.wallet, (key) => form.to === key && (form.to = ''))
// Jumlah yang diterima diperkirakan dari kurs, lalu bisa disesuaikan dengan yang benar-benar masuk.
watch(() => [form.amount, form.wallet, form.to], () => {
  if (!exchange.value || !rate.value || !form.amount) return
  form.received = into.value === 'IDR' ? toRupiah(form.amount, from.value, rate.value) : Math.round((form.amount / (rate.value / (into.value === 'USC' ? 100 : 1))) * 100) / 100
})

function save() {
  if (invalid.value) return
  const { type, amount, received, to, category, wallet, date, note } = form
  saveTx({ ...(id && { id }), type, amount, wallet, date, note: note.trim(), ...(type === 'move' ? { to, received: exchange.value ? received : amount } : { category }) })
  sheet.value.close()
}
function remove() {
  removeTx(id)
  sheet.value.close()
}
</script>

<template>
  <AppSheet ref="sheet" :title="id ? 'Ubah catatan' : 'Catat uang'" @close="emit('close')">
    <form @submit.prevent="save">
      <div class="segment"><label v-for="[key, name] in TYPES" :key="key" :class="{ on: form.type === key }"><input v-model="form.type" class="hidden-input" type="radio" name="tipe" :value="key" />{{ name }}</label></div>
      <template v-if="form.type === 'move'">
        <p v-if="openWallets.length < 2" class="soft">Pindah uang memerlukan minimal dua dompet. Tambah dompet dulu di Keuangan.</p>
        <div class="pair">
          <label class="field"><span>Dari</span><select v-model="form.wallet" required><option v-for="item in options" :key="item.id" :value="item.id">{{ item.name }}</option></select></label>
          <label class="field"><span>Ke</span><select v-model="form.to" required><option value="" disabled>Pilih tujuan</option><option v-for="item in targets" :key="item.id" :value="item.id">{{ item.name }}</option></select></label>
        </div>
      </template>
      <MoneyField v-model="form.amount" :label="exchange ? 'Jumlah yang dipindahkan' : 'Jumlah'" :currency="from" big />
      <p v-if="short !== null" class="down small" role="status">Uangnya kurang. Saldo {{ find(form.wallet).name }} akan menjadi {{ walletMoney(find(form.wallet), short) }}.</p>
      <MoneyField v-if="exchange" :key="into" v-model="form.received" label="Jumlah yang diterima" :currency="into" :hint="rate ? 'Perkiraan dari kurs. Ganti dengan jumlah yang benar-benar masuk.' : 'Isi jumlah yang benar-benar masuk.'" />
      <template v-if="form.type !== 'move'">
        <fieldset class="field">
          <legend>Kategori</legend>
          <div class="chips"><label v-for="item in categories" :key="item.id" class="chip" :class="{ on: form.category === item.id }"><input v-model="form.category" class="hidden-input" type="radio" name="kategori" :value="item.id" /><PixelIcon :name="item.icon" />{{ item.name }}</label></div>
        </fieldset>
        <fieldset class="field">
          <legend>{{ form.type === 'out' ? 'Bayar dari' : 'Masuk ke' }}</legend>
          <div v-if="options.length" class="chips"><label v-for="item in options" :key="item.id" class="chip" :class="{ on: form.wallet === item.id }"><input v-model="form.wallet" class="hidden-input" type="radio" name="dompet" :value="item.id" />{{ item.name }}</label></div>
          <p v-else class="soft">Tambah dompet tunai, bank, atau digital dulu di Keuangan.</p>
        </fieldset>
      </template>
      <div class="pair">
        <label class="field"><span>Tanggal</span><input v-model="form.date" type="date" required min="2000-01-01" :max="dayKey(now)" /></label>
        <label class="field"><span>Catatan <span class="small soft">(boleh kosong)</span></span><input v-model="form.note" maxlength="200" autocomplete="off" /></label>
      </div>
      <div class="actions">
        <button class="btn" :disabled="invalid">Simpan</button>
        <button v-if="id" type="button" class="btn alt bad" @click="remove">Hapus</button>
      </div>
    </form>
  </AppSheet>
</template>
