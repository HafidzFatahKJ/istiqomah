<script setup>
import { computed, ref } from 'vue'
import { BackupError, fileName, readBackup, summarize, writeBackup } from '../lib/backup'
import { shareFile } from '../lib/file'
import { dateText, fromKey } from '../lib/logic'
import { canUndoRestore, markBackedUp, restore, snapshot, state, undoRestore } from '../lib/store'

const emit = defineEmits(['open'])
const busy = ref(false)
const message = ref(null) // { text, bad }
const picked = ref(null) // { data, summary, exportedAt }
const replace = ref(false)
const input = ref()
const current = computed(() => summarize(state))
const date = (value) => dateText(value, { day: 'numeric', month: 'short', year: 'numeric' })
const last = computed(() => (state.settings.lastBackup ? date(new Date(state.settings.lastBackup)) : 'belum pernah'))
const rows = computed(() => {
  const { summary, exportedAt } = picked.value
  const made = new Date(exportedAt)
  return [
    ['Dibuat', Number.isNaN(made.getTime()) ? 'tidak diketahui' : date(made)],
    ['Rentang', summary.first ? `${date(fromKey(summary.first))} - ${date(fromKey(summary.last))}` : 'kosong'],
    ['Habit', summary.habits], ['Habit selesai', summary.checks], ['Berhalangan', summary.excused], ['PnL', `${summary.pnl} (${summary.currency})`], ['Agenda', summary.agenda], ['Dompet dan target', summary.wallets], ['Catatan uang', summary.tx], ['Jurnal', summary.journal], ['Ayat tersimpan', summary.marks],
  ]
})

/** Menjalankan satu pekerjaan dan menampilkan penyebabnya jika gagal. */
async function run(task, fallback) {
  busy.value = true
  message.value = null
  try {
    await task()
  } catch (error) {
    if (!(error instanceof BackupError)) console.error(error)
    message.value = { bad: true, text: `${error instanceof BackupError ? error.message : fallback} Data di HP tidak berubah.` }
  } finally {
    busy.value = false
  }
}

const create = () => run(async () => {
  const time = new Date()
  if (!(await shareFile(fileName(time), await writeBackup(snapshot(), time)))) return
  markBackedUp()
  message.value = { text: 'Cadangan dibuat. Simpan di Google Drive agar aman jika HP rusak.' }
}, 'Cadangan gagal dibuat. Pastikan penyimpanan HP masih cukup, lalu coba lagi.')

const pick = (event) => run(async () => {
  const file = event.target.files[0]
  if (!file) return
  if (file.size > 20e6) throw new BackupError('File terlalu besar untuk cadangan Istiqomah.')
  const { data, exportedAt } = await readBackup(await file.arrayBuffer())
  // HP yang masih kosong biasanya HP baru, jadi Ganti semua lebih cocok.
  replace.value = !current.value.checks && !current.value.pnl && !current.value.agenda && !current.value.wallets && !current.value.journal && !current.value.marks
  picked.value = { data, exportedAt, summary: summarize(data) }
}, 'File gagal dibaca. Coba pilih file lagi.')

const apply = () => run(async () => {
  const allowed = await restore(picked.value.data, replace.value)
  picked.value = null
  message.value = { text: `Data sudah dikembalikan.${allowed ? '' : ' Pengingat belum aktif. Izinkan notifikasi untuk Istiqomah di pengaturan Android.'}` }
}, 'Data gagal dikembalikan. Pastikan penyimpanan HP masih cukup, lalu coba lagi.')

const revert = () => run(async () => {
  await undoRestore()
  message.value = { text: 'Dibatalkan. Data kembali seperti sebelumnya.' }
}, 'Gagal dibatalkan. Coba lagi.')
</script>

<template>
  <div class="stack">
    <div class="back"><button class="btn alt step" aria-label="Kembali ke Lainnya" @click="emit('open', 'more')">&lsaquo;</button><h1>Cadangan</h1></div>
    <p v-if="message" class="card" :class="{ down: message.bad }" :role="message.bad ? 'alert' : 'status'">{{ message.text }}</p>
    <p v-if="busy" role="status" class="soft">Sebentar, file sedang diproses.</p>

    <section v-if="picked" class="card">
      <h2>Isi file yang dipilih</h2>
      <dl><div v-for="[name, value] in rows" :key="name" class="head"><dt>{{ name }}</dt><dd>{{ value }}</dd></div></dl>
      <label class="item" :class="{ on: !replace }"><input v-model="replace" class="hidden-input" type="radio" name="mode" :value="false" /><i class="box" aria-hidden="true"></i><span class="label">Gabungkan<br /><span class="soft">Data di HP tetap ada</span></span></label>
      <label class="item" :class="{ on: replace }"><input v-model="replace" class="hidden-input" type="radio" name="mode" :value="true" /><i class="box" aria-hidden="true"></i><span class="label">Ganti semua<br /><span class="soft">Data di HP diganti isi file</span></span></label>
      <div class="actions"><button class="btn" :disabled="busy" @click="apply">Kembalikan</button><button class="btn alt" @click="picked = null">Batal</button></div>
    </section>

    <template v-else>
      <section class="card">
        <h2>Buat cadangan</h2>
          <p>{{ current.habits }} habit, {{ current.checks }} habit selesai, {{ current.excused }} hari berhalangan, {{ current.pnl }} catatan PnL, {{ current.agenda }} agenda, {{ current.wallets }} dompet dan target, {{ current.tx }} catatan uang, {{ current.journal }} jurnal, {{ current.marks }} ayat tersimpan</p>
        <p class="soft">Terakhir: {{ last }}</p>
        <button class="btn wide" :disabled="busy" @click="create">Buat file Excel</button>
        <p class="soft">Simpan di tempat pribadi. Siapa pun yang memegang file ini bisa membaca catatanmu.</p>
      </section>
      <section class="card">
        <h2>Kembalikan data</h2>
          <p>Pilih file cadangan. Isinya diperiksa dulu sebelum mengubah data.</p>
        <input ref="input" hidden type="file" accept=".xlsx,application/vnd.openxmlformats-officedocument.spreadsheetml.sheet" @change="pick" />
        <button class="btn alt wide" :disabled="busy" @click="input.value = ''; input.click()">Pilih file</button>
        <template v-if="canUndoRestore">
          <button class="btn alt bad wide" :disabled="busy" @click="revert">Batalkan pengembalian terakhir</button>
          <p class="soft">Data kembali seperti sebelum dikembalikan dari file. Perubahan sesudahnya ikut hilang.</p>
        </template>
      </section>
    </template>
  </div>
</template>

<style scoped>
dl { display: grid; gap: 10px; }
</style>
