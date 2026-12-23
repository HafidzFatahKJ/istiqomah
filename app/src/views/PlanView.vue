<script setup>
import { computed, ref } from 'vue'
import CategoryForm from '../components/CategoryForm.vue'
import DebtForm from '../components/DebtForm.vue'
import MoneyField from '../components/MoneyField.vue'
import PixelIcon from '../components/PixelIcon.vue'
import SubTabs from '../components/SubTabs.vue'
import TxForm from '../components/TxForm.vue'
import WalletForm from '../components/WalletForm.vue'
import { MONEY_TABS, flow, goalState, limitState, zakat } from '../lib/finance'
import { dateText, dayKey, fromKey } from '../lib/logic'
import { debtOf, now, online, openWallets, rate, rupiah, saldo, state, total } from '../lib/store'

const emit = defineEmits(['open'])
const category = ref(null)
const goal = ref(null)
const debt = ref(null)
const form = ref(null)
const manage = ref(false) // tampilkan semua kategori uang
const today = computed(() => dayKey(now.value))
const date = (key) => dateText(fromKey(key), { day: 'numeric', month: 'short', year: 'numeric' })
const month = computed(() => flow(state.tx, today.value.slice(0, 7)))
const limits = computed(() => state.moneyCats.filter((item) => item.type === 'out' && item.limit && !item.hidden).map((item) => ({ item, spent: month.value.byCategory[item.id] ?? 0, ...limitState(month.value.byCategory[item.id] ?? 0, item.limit) })))
const goals = computed(() => openWallets.value.filter(({ kind }) => kind === 'goal').map((item) => ({ item, saved: saldo.value[item.id], ...goalState(item, saldo.value[item.id], today.value) })))
const debts = computed(() => state.debts.map((item) => ({ item, ...debtOf(item) })).sort((a, b) => !a.left - !b.left || (a.item.due || '9').localeCompare(b.item.due || '9')))
const open = (kind) => debts.value.reduce((sum, { item, left }) => (item.kind === kind ? sum + left : sum), 0)
const source = computed(() => openWallets.value.find(({ kind }) => kind !== 'goal' && kind !== 'trading')?.id)
const given = computed(() => ({ month: month.value.byCategory.sedekah ?? 0, year: flow(state.tx, today.value.slice(0, 4)).byCategory.sedekah ?? 0 }))
const estimate = computed(() => zakat({ money: total.value.total, receivable: open('lend'), debts: open('owe'), gold: state.settings.gold }))
</script>

<template>
  <div class="stack">
    <SubTabs :tabs="MONEY_TABS" current="plan" @open="emit('open', $event)" />
    <h1 class="sr">Rencana keuangan</h1>

    <section class="card">
      <div class="head"><h2>Batas belanja bulan ini</h2><button class="link" @click="manage = !manage">{{ manage ? 'Selesai' : 'Atur' }}</button></div>
      <ul v-if="limits.length" class="list">
        <li v-for="{ item, spent, left, part, level } in limits" :key="item.id">
          <div class="head"><span class="strong">{{ item.name }}</span><span class="num">{{ rupiah(spent) }} <span class="soft">/ {{ rupiah(item.limit) }}</span></span></div>
          <div class="bar" :class="level" aria-hidden="true"><i :style="{ width: `${part * 100}%` }"></i></div>
          <span class="small" :class="level === 'over' ? 'down' : 'soft'">{{ level === 'over' ? `Terlewati ${rupiah(-left)}` : `Sisa ${rupiah(left)}` }}</span>
        </li>
      </ul>
      <p v-else-if="!manage" class="soft">Belum ada batas. Ketuk Atur, pilih kategori, lalu isi batas per bulan.</p>
      <template v-if="manage">
        <div v-for="[type, name] in [['out', 'Pengeluaran'], ['in', 'Pemasukan']]" :key="type" class="stack tight">
          <h3>{{ name }}</h3>
          <div class="chips"><button v-for="item in state.moneyCats.filter((entry) => entry.type === type)" :key="item.id" class="chip" :class="{ off: item.hidden }" @click="category = { item }"><PixelIcon :name="item.icon" />{{ item.name }}{{ item.hidden ? ' (disembunyikan)' : '' }}</button><button class="chip" @click="category = { type }">+ Tambah</button></div>
        </div>
      </template>
    </section>

    <section class="card">
      <div class="head"><h2>Target tabungan</h2><button class="link" @click="goal = { kind: 'goal' }">+ Tambah</button></div>
      <ul v-if="goals.length" class="list">
        <li v-for="{ item, saved, left, part, perMonth, late } in goals" :key="item.id">
          <div class="head"><span class="strong">{{ item.name }}</span><span>{{ Math.floor(part * 100) }}%</span></div>
          <div class="bar" aria-hidden="true"><i :style="{ width: `${part * 100}%` }"></i></div>
          <span class="small soft">{{ rupiah(saved) }} dari {{ rupiah(item.target) }}{{ item.due ? `, sebelum ${date(item.due)}` : '' }}</span>
          <span v-if="!left" class="small up strong">Alhamdulillah, tercapai.</span>
          <span v-else-if="perMonth" class="small">Sisihkan sekitar {{ rupiah(perMonth) }} per bulan.</span>
          <span v-else-if="late" class="small down">Tanggalnya sudah lewat. Ubah tanggal atau lanjutkan menabung.</span>
          <div class="actions"><button class="btn" :disabled="!source" @click="form = { type: 'move', wallet: source, to: item.id }">Tabung</button><button class="btn alt" @click="goal = { wallet: item }">Ubah</button></div>
        </li>
      </ul>
      <p v-else class="soft">Misalnya umrah, laptop, atau dana darurat. Uangnya disisihkan dari dompetmu.</p>
      <p v-if="goals.length && !source" class="soft small">Untuk menabung, buat dompet dulu di Ringkasan.</p>
    </section>

    <section class="card">
      <div class="head"><h2>Utang dan piutang</h2><button class="link" @click="debt = {}">+ Tambah</button></div>
      <p v-if="open('owe') || open('lend')" class="soft">Utangmu {{ rupiah(open('owe')) }}. Uangmu di orang lain {{ rupiah(open('lend')) }}.</p>
      <ul v-if="debts.length" class="rows">
        <li v-for="{ item, left } in debts" :key="item.id"><button class="item" @click="debt = { debt: item }"><span class="label"><span class="strong">{{ item.person }}</span><span class="sub" :class="{ down: left && item.due && item.due < today }">{{ item.kind === 'owe' ? 'Utangmu' : 'Dipinjam darimu' }}{{ left && item.due ? `, jatuh tempo ${date(item.due)}` : '' }}</span></span><span class="end strong" :class="{ up: !left }">{{ left ? rupiah(left) : 'Lunas' }}</span></button></li>
      </ul>
      <p v-else class="soft">Belum ada utang atau piutang.</p>
    </section>

    <section class="card">
      <h2>Sedekah</h2>
      <div class="pair"><div><span class="soft small">Bulan ini</span><br /><span class="strong">{{ rupiah(given.month) }}</span></div><div><span class="soft small">Tahun ini</span><br /><span class="strong">{{ rupiah(given.year) }}</span></div></div>
      <button class="btn alt wide" :disabled="!source" @click="form = { type: 'out', category: 'sedekah' }">Catat sedekah</button>
    </section>

    <section class="card">
      <h2>Perkiraan zakat mal</h2>
      <MoneyField v-model="state.settings.gold" label="Harga emas per gram hari ini" optional hint="Isi harga emas yang sedang berlaku." />
      <dl v-if="state.settings.gold">
        <div class="head"><dt>Uang, tabungan, dan piutang</dt><dd>{{ rupiah(total.total + open('lend')) }}</dd></div>
        <div class="head"><dt>Dikurangi utang</dt><dd>{{ rupiah(open('owe')) }}</dd></div>
        <div class="head"><dt>Nisab (85 gram emas)</dt><dd>{{ rupiah(estimate.nisab) }}</dd></div>
        <div class="head strong"><dt>{{ estimate.reached ? 'Zakat 2,5%' : 'Belum mencapai nisab' }}</dt><dd>{{ rupiah(estimate.due) }}</dd></div>
      </dl>
      <button v-if="estimate.reached" class="btn wide" :disabled="!source" @click="form = { type: 'out', category: 'zakat', amount: estimate.due }">Catat pembayaran zakat</button>
      <p v-if="total.partial" class="down small">Dompet trading belum ikut dihitung karena kurs belum ada.</p>
      <p class="soft small">Ini hanya perkiraan. Zakat mal wajib jika harta mencapai nisab dan sudah dimiliki satu tahun Hijriah. Untuk kepastian, tanyakan ke BAZNAS atau ustaz.</p>
    </section>

    <section v-if="state.currency !== 'IDR'" class="card">
      <h2>Kurs dolar</h2>
      <p>{{ online.rate ? `Kurs otomatis ${rupiah(online.rate.value)} per USD, ${date(online.rate.date || online.rate.day)}.` : 'Kurs otomatis diunduh setelah ada dompet trading dan internet.' }}</p>
      <MoneyField v-model="state.settings.rate" label="Pakai kurs sendiri untuk 1 USD" optional hint="Kosongkan untuk memakai kurs otomatis." />
      <p class="soft small">Dipakai hanya untuk memperkirakan total. Saat menarik uang, yang dicatat adalah rupiah yang kamu terima{{ rate ? '' : ', dan kamu mengisinya sendiri' }}.</p>
    </section>

    <CategoryForm v-if="category" list="moneyCats" v-bind="category" @close="category = null" />
    <WalletForm v-if="goal" v-bind="goal" @close="goal = null" />
    <DebtForm v-if="debt" v-bind="debt" @close="debt = null" />
    <TxForm v-if="form" :tx="form" @close="form = null" />
  </div>
</template>

<style scoped>
.list { display: grid; gap: 18px; padding: 0; list-style: none; }
.list li { display: grid; gap: 6px; }
.list .actions { margin-top: 4px; }
.tight { gap: 8px; }
.off { opacity: 0.6; }
dl { display: grid; gap: 8px; }
.link { margin: -10px 0; }
</style>
