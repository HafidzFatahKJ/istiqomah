import assert from 'node:assert/strict'
import test from 'node:test'
import ExcelJS from 'exceljs'
import { mergeBackup, readBackup, summarize, writeBackup } from '../src/lib/backup.js'
import { parseAmount, skyAt } from '../src/lib/logic.js'

const today = new Date(2026, 11, 14, 15, 0)
const every = [1, 2, 3, 4, 5, 6, 7]
const salat = ['subuh', 'dzuhur', 'ashar', 'maghrib', 'isya'].map((id) => ({ id, title: id, group: 'salat', days: every, time: id === 'subuh' ? '04:15' : '', created: '2026-11-01', archived: null }))
const money = () => ({
  counts: { '2026-12-01': { air: 5 } },
  categories: [{ id: 'ibadah', name: 'Ibadah', icon: 'kubah', tone: 1, hidden: false }, { id: 'hobi', name: 'Hobi', icon: 'bintang', tone: 8, hidden: true }],
  wallets: [{ id: 'w1', name: 'Tunai', kind: 'cash', start: 0, created: '2026-12-01', archived: false }, { id: 'w2', name: 'Exness', kind: 'trading', start: 100.5, created: '2026-12-01', archived: false, counted: -7.25 }, { id: 'w3', name: 'Umrah', kind: 'goal', start: 0, created: '2026-12-01', archived: false, target: 30000000, due: '2028-01-01' }],
  tx: {
    t1: { type: 'out', date: '2026-12-02', amount: 25000, wallet: 'w1', note: '=nasi', at: 1, category: 'makan' },
    t2: { type: 'move', date: '2026-12-03', amount: 10, wallet: 'w2', note: '', at: 2, to: 'w1', received: 183000 },
    t3: { type: 'debt', date: '2026-12-03', amount: 5000, wallet: '', note: 'Ali', at: 3, debt: 'd1', dir: -1, pay: true },
    t4: { type: 'adjust', date: '2026-12-04', amount: -500, wallet: 'w1', note: '', at: 1797240000000 },
  },
  moneyCats: [{ id: 'makan', name: 'Makan', type: 'out', icon: 'makan', limit: 800000, hidden: false }],
  debts: [{ id: 'd1', person: 'Ali', kind: 'owe', amount: 50000, date: '2026-12-01', due: '2026-12-30', note: '' }],
})
const faith = () => ({
  journal: { '2026-12-02': { mood: 4, text: 'Baris satu\nbaris dua' }, '2026-12-03': { mood: 0, text: '' } },
  marks: [{ id: '2:255', surah: 2, ayat: 255, date: '2026-12-01', note: 'Hafalkan' }, { id: '114:6', surah: 114, ayat: 6, date: '2026-12-02', note: '' }],
  khatams: [{ id: 'k0', start: '2026-10-01', due: '2026-10-30', from: 0, log: { '2026-10-30': 604 }, end: '2026-10-30' }, { id: 'k1', start: '2026-12-01', due: '2027-01-29', from: 20, log: { '2026-12-01': 30, '2026-12-03': 41 }, end: null }],
})
const sample = () => ({
  habits: [...salat, { id: '17-ab', title: "=Tilawah Al-Qur'an & <dzikir>", group: 'ibadah', days: [1, 4], time: '', created: '2026-11-01', archived: '2026-12-10' }, { id: 'air', title: 'Minum', group: 'hobi', days: every, time: '', created: '2026-11-01', archived: null, target: 8, unit: 'gelas', step: 1 }],
  log: { '2026-11-30': ['subuh', '17-ab'], '2026-12-01': ['isya'] },
  excused: { '2026-12-05': true },
  pnl: { '2026-12-01': { amount: -7.25, note: '-1+1 "uji" 🙂' }, '2026-12-14': { amount: 1250.5, note: '' } },
  currency: 'USD',
  agenda: [{ id: 'a1', date: '2027-03-10', title: 'Mudik', time: '08:00' }, { id: 'a2', date: '2026-12-20', title: 'Kajian', time: '' }],
  ...money(),
  ...faith(),
})
async function edited(change) {
  const book = new ExcelJS.Workbook()
  await book.xlsx.load(await writeBackup(sample(), today))
  change(book)
  return book.xlsx.writeBuffer()
}

test('ekspor lalu ganti semua menghasilkan data yang sama persis', async () => {
  const { data, exportedAt } = await readBackup(await writeBackup(sample(), today), today)
  assert.deepEqual(data, sample())
  assert.match(exportedAt, /^2026-12-14T15:00:00[+-]\d\d:\d\d$/)
  assert.deepEqual(summarize(data), { habits: 7, checks: 3, excused: 1, pnl: 2, agenda: 2, wallets: 3, tx: 4, journal: 2, marks: 2, currency: 'USD', first: '2026-11-30', last: '2026-12-14' })
})

test('file versi 1 tanpa sheet Agenda tetap terbaca', async () => {
  const buffer = await edited((book) => {
    book.getWorksheet('Info').getCell('B3').value = 1
    const sheet = book.getWorksheet('Habit')
    sheet.spliceRows(8, 1)
    sheet.spliceColumns(8, 3)
    for (const name of ['Agenda', 'Kategori', 'Hitungan', 'Dompet', 'Transaksi', 'KategoriUang', 'Utang', 'Jurnal', 'Ayat', 'Khatam', 'KhatamBaca']) book.removeWorksheet(book.getWorksheet(name).id)
  })
  const old = { ...sample(), agenda: [] }
  for (const key of Object.keys({ ...money(), ...faith() })) delete old[key]
  old.habits.pop()
  assert.deepEqual((await readBackup(buffer, today)).data, old)
  // Data keuangan di HP tidak hilang saat file lama digabungkan.
  assert.deepEqual(mergeBackup(sample(), old).tx, sample().tx)
})

test('satu baris salah ditolak dengan nama sheet dan nomor baris', async () => {
  const cases = [
    [(book) => (book.getWorksheet('PnL').getCell('A3').value = 'kemarin'), /Sheet PnL baris 3: tanggal tidak terbaca/],
    [(book) => (book.getWorksheet('PnL').getCell('A3').value = '2026-02-30'), /Sheet PnL baris 3: tanggal tidak terbaca/],
    [(book) => (book.getWorksheet('PnL').getCell('A3').value = '2026-12-15'), /Sheet PnL baris 3: tanggal tidak boleh setelah hari ini/],
    [(book) => (book.getWorksheet('PnL').getCell('A3').value = '2026-12-01'), /Sheet PnL baris 3: tanggal 2026-12-01 dipakai dua kali/],
    [(book) => (book.getWorksheet('PnL').getCell('B2').value = 'abc'), /Sheet PnL baris 2: jumlah tidak terbaca/],
    [(book) => (book.getWorksheet('Centang').getCell('B2').value = 'hilang'), /Sheet Centang baris 2: id_habit hilang tidak ada/],
    [(book) => (book.getWorksheet('Habit').getCell('E2').value = '25:00'), /Sheet Habit baris 2: jam tidak terbaca/],
    [(book) => (book.getWorksheet('Habit').getCell('A2').value = 'lain'), /Sheet Habit baris 2: kelompok/],
    [(book) => (book.getWorksheet('Transaksi').getCell('E2').value = 'hilang'), /Sheet Transaksi baris 2: dompet hilang tidak ada di sheet Dompet/],
    [(book) => (book.getWorksheet('Transaksi').getCell('D2').value = 'banyak'), /Sheet Transaksi baris 2: jumlah tidak terbaca/],
    [(book) => (book.getWorksheet('Dompet').getCell('C2').value = 'celengan'), /Sheet Dompet baris 2: jenis harus salah satu/],
    [(book) => book.removeWorksheet(book.getWorksheet('Udzur').id), /Sheet Udzur tidak ditemukan/],
    [(book) => (book.getWorksheet('Info').getCell('B3').value = 5), /lebih baru/],
    [(book) => (book.getWorksheet('Info').getCell('B2').value = 'lain'), /bukan cadangan/],
  ]
  for (const [change, message] of cases) await assert.rejects(readBackup(await edited(change), today), message)
  await assert.rejects(readBackup(new TextEncoder().encode('bukan excel').buffer, today), /bukan cadangan/)
})

test('tanggal, jam, dan angka yang diketik ulang di Excel tetap terbaca', async () => {
  const buffer = await edited((book) => {
    book.getWorksheet('PnL').getCell('A2').value = '2026-12-01'
    book.getWorksheet('PnL').getCell('B2').value = '-7,25'
    book.getWorksheet('Habit').getCell('E2').value = new Date(Date.UTC(1899, 11, 30, 4, 15))
  })
  assert.deepEqual((await readBackup(buffer, today)).data, sample())
})

test('gabungkan mempertahankan versi HP dan tidak berubah saat diulang', () => {
  const phone = { ...sample(), log: { '2026-12-01': ['subuh'], '2026-12-14': ['subuh'] }, pnl: { '2026-12-01': { amount: 5, note: '' } } }
  phone.habits = phone.habits.map((habit) => ({ ...habit, title: `${habit.title}!`, created: '2026-12-01' }))
  const once = mergeBackup(phone, sample())
  assert.equal(once.habits[0].title, 'subuh!')
  assert.equal(once.habits[0].created, '2026-11-01')
  assert.deepEqual(once.log['2026-12-01'], ['subuh', 'isya'])
  assert.equal(once.pnl['2026-12-01'].amount, 5)
  assert.equal(once.pnl['2026-12-14'].amount, 1250.5)
  assert.equal(once.agenda.length, 2)
  assert.deepEqual(mergeBackup(once, sample()), once)
  assert.throws(() => mergeBackup({ ...phone, currency: 'IDR' }, sample()), /Mata uang berbeda/)
})

test('membaca angka PnL sesuai PRD', () => {
  const table = [['7,25', 7.25, null], ['7.25', 7.25, null], ['1.000', 1000, 1000], ['1.250,50', 1250.5, null], ['1,250.50', 1250.5, null], ['1.250.000', 1250000, 1250000], ['5', 5, 5], ['-5', null, null], ['abc', null, null], ['', null, null], ['1.2.3', null, null], ['1.250.50', null, null], ['7,', null, null]]
  for (const [text, usd, idr] of table) {
    assert.equal(parseAmount(text, 'USD'), usd, text)
    assert.equal(parseAmount(text, 'IDR'), idr, text)
  }
})

test('langit mengikuti jam', () => {
  const at = (hour, minute = 0) => skyAt(new Date(2026, 11, 14, hour, minute))
  assert.deepEqual([at(3, 59), at(4), at(6), at(15), at(17, 30), at(19)], ['isya', 'subuh', 'dzuhur', 'ashar', 'maghrib', 'isya'])
})

test('data 3 tahun dengan 15 habit selesai dalam 10 detik', async () => {
  const data = sample()
  data.categories.push({ id: 'sehat', name: 'Kesehatan', icon: 'hati', tone: 2, hidden: false })
  data.habits.push(...Array.from({ length: 9 }, (_, i) => ({ ...data.habits[0], id: `h${i}`, group: 'sehat', time: '', created: '2023-12-01' })))
  for (let i = 0; i < 1095; i++) data.log[new Date(Date.UTC(2023, 11, 15 + i)).toISOString().slice(0, 10)] = data.habits.map((habit) => habit.id)
  const start = Date.now()
  const { data: back } = await readBackup(await writeBackup(data, today), today)
  assert.equal(summarize(back).checks, summarize(data).checks)
  assert.ok(Date.now() - start < 10000, `${Date.now() - start} ms`)
})

test('menggabungkan file tidak membuat dua dompet Trading aktif', () => {
  const file = sample()
  file.wallets = [{ ...file.wallets[1], id: 'lain' }]
  assert.deepEqual(mergeBackup(sample(), file).wallets.map(({ id, archived }) => [id, archived]), [['w1', false], ['w2', false], ['w3', false], ['lain', true]])
})
