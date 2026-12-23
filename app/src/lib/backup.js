// Cadangan Excel: membuat, memeriksa, dan menggabungkan data. Tanpa Vue supaya mudah dites.
import { dayKey, parseAmount } from './logic.js'
import { SURAHS } from './quran-index.js'

const FORMAT = 'istiqomah-backup'
const FORMAT_VERSION = 4 // versi 2 menambah Agenda, versi 3 kategori, hitungan, dan keuangan, versi 4 jurnal, ayat, dan khatam
const APP_VERSION = '4.2'
const DAY_NAMES = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min']
const SALAT_IDS = ['subuh', 'dzuhur', 'ashar', 'maghrib', 'isya']
const DATE = 'yyyy-mm-dd'
const AMOUNT = '#,##0.00;-#,##0.00;0.00'
// Nama di file memakai bahasa Indonesia supaya mudah dibaca di Excel.
const TX_TYPES = { in: 'masuk', out: 'keluar', move: 'pindah', adjust: 'sesuaikan', debt: 'utang' }
const WALLETS = { cash: 'tunai', bank: 'bank', ewallet: 'digital', trading: 'trading', goal: 'target' }
const DEBTS = { owe: 'utang', lend: 'piutang' }
const keyOf = (names, value) => Object.keys(names).find((key) => names[key] === value)
const COLUMNS = {
  Habit: [['id', 24], ['nama', 30], ['kelompok', 12], ['hari', 32], ['jam', 9, '@'], ['mulai', 13, DATE], ['diarsipkan', 13, DATE], ['target', 9], ['satuan', 12], ['langkah', 9]],
  Centang: [['tanggal', 13, DATE], ['id_habit', 24], ['nama_habit', 30], ['kelompok', 12]],
  Hitungan: [['tanggal', 13, DATE], ['id_habit', 24], ['jumlah', 10]],
  Kategori: [['id', 24], ['nama', 28], ['ikon', 12], ['warna', 8], ['sembunyi', 10]],
  Udzur: [['tanggal', 13, DATE]],
  PnL: [['tanggal', 13, DATE], ['jumlah', 16, '#,##0.00;-#,##0.00;0.00'], ['catatan', 40]],
  Agenda: [['id', 24], ['tanggal', 13, DATE], ['judul', 40], ['jam', 9, '@']],
  Dompet: [['id', 24], ['nama', 28], ['jenis', 10], ['saldo_awal', 18, AMOUNT], ['dibuat', 13, DATE], ['pnl_awal', 14, AMOUNT], ['target', 18, AMOUNT], ['tenggat', 13, DATE], ['arsip', 8]],
  Transaksi: [['id', 24], ['tanggal', 13, DATE], ['jenis', 12], ['jumlah', 18, AMOUNT], ['dompet', 24], ['ke_dompet', 24], ['diterima', 18, AMOUNT], ['kategori', 24], ['catatan', 36], ['id_utang', 24], ['arah', 8], ['bayar', 8], ['urutan', 18, '0']],
  KategoriUang: [['id', 24], ['nama', 28], ['jenis', 10], ['ikon', 12], ['batas', 18, AMOUNT], ['sembunyi', 10]],
  Utang: [['id', 24], ['orang', 28], ['jenis', 10], ['jumlah', 18, AMOUNT], ['tanggal', 13, DATE], ['tenggat', 13, DATE], ['catatan', 36]],
  Jurnal: [['tanggal', 13, DATE], ['suasana', 10], ['tulisan', 80]],
  Ayat: [['surah', 8], ['ayat', 8], ['disimpan', 13, DATE], ['catatan', 50]],
  Khatam: [['id', 24], ['mulai', 13, DATE], ['tenggat', 13, DATE], ['halaman_awal', 14], ['selesai', 13, DATE]],
  KhatamBaca: [['id_khatam', 24], ['tanggal', 13, DATE], ['halaman', 10]],
}
const NEW_COLUMNS = ['target', 'satuan', 'langkah'] // belum ada di sheet Habit sebelum versi 3
const GUIDE = [
  'Cadangan Istiqomah',
  '',
  'File ini bisa dipulihkan lewat Pengaturan > Buka cadangan > Kembalikan data.',
  'Teks biru adalah data. Boleh diubah, asalkan formatnya tetap sama. Teks hitam adalah rumus atau keterangan.',
  'Jangan mengubah nama sheet, judul kolom, atau isi sheet Info.',
  '',
  'Info: versi format, waktu ekspor, dan mata uang.',
  'Habit: daftar habit. hari ditulis Sen,Sel,Rab,Kam,Jum,Sab,Min. jam ditulis HH:MM atau dikosongkan.',
  'Centang: satu baris untuk satu habit yang selesai pada satu tanggal.',
  'Udzur: satu baris untuk satu tanggal udzur.',
  'PnL: satu baris per tanggal. Untung ditulis positif, rugi ditulis negatif.',
  'Hitungan: jumlah untuk habit yang punya target, misalnya 5 dari 8 gelas.',
  'Kategori: kategori habit. Kolom kelompok di sheet Habit berisi id dari sini, atau salat.',
  'Dompet: jenisnya tunai, bank, digital, trading, atau target. pnl_awal adalah PnL yang sudah termasuk saldo awal dompet trading.',
  'Transaksi: jenisnya masuk, keluar, pindah, sesuaikan, atau utang. diterima adalah jumlah yang sampai di dompet tujuan.',
  'KategoriUang: kategori pemasukan dan pengeluaran beserta batas belanja per bulan. 0 berarti tanpa batas.',
  'Utang: uang yang kamu pinjam (utang) atau pinjamkan (piutang). Pembayarannya ada di sheet Transaksi.',
  'Jurnal: satu baris per tanggal. suasana diisi 1 (berat) sampai 5 (sangat baik), atau 0 jika tidak dipilih.',
  "Ayat: ayat Al-Qur'an yang disimpan beserta catatannya.",
  'Khatam dan KhatamBaca: target khatam, dan halaman terakhir yang dibaca pada setiap tanggal.',
  'Agenda: satu baris untuk satu acara di kalender. Tanggalnya boleh di masa depan.',
  'Rekap: ringkasan otomatis. Tidak dibaca saat pemulihan. Ganti tahun di sel B1.',
  '',
  "Contoh baris Habit: ibadah-01 | Tilawah Al-Qur'an | ibadah | Sen,Sel,Rab,Kam,Jum,Sab,Min | 05:00 | 2026-12-01 | (kosong) | 1 | (kosong) | 1",
]

export class BackupError extends Error {}

const loadExcel = async () => (await import('exceljs')).default
const toDate = (key) => (key ? new Date(`${key}T00:00Z`) : null)

export const fileName = (date) => `istiqomah-cadangan-${dayKey(date)}-${String(date.getHours()).padStart(2, '0')}${String(date.getMinutes()).padStart(2, '0')}.xlsx`

/** Jumlah isi dan rentang tanggal, untuk layar Cadangan dan pratinjau. */
export function summarize({ habits, log, excused, pnl, currency, agenda = [], wallets = [], tx = {}, journal = {}, marks = [] }) {
  const days = [...Object.keys(log).filter((key) => log[key].length), ...Object.keys(excused), ...Object.keys(pnl)].sort()
  return {
    habits: habits.length,
    checks: Object.values(log).reduce((sum, ids) => sum + ids.length, 0),
    excused: Object.keys(excused).length,
    pnl: Object.keys(pnl).length,
    agenda: agenda.length,
    wallets: wallets.length,
    tx: Object.keys(tx).length,
    journal: Object.keys(journal).length,
    marks: marks.length,
    currency,
    first: days[0] ?? null,
    last: days.at(-1) ?? null,
  }
}

function isoLocal(date) {
  const offset = -date.getTimezoneOffset()
  const pad = (value) => String(Math.floor(Math.abs(value))).padStart(2, '0')
  return `${new Date(date.getTime() + offset * 60000).toISOString().slice(0, 19)}${offset < 0 ? '-' : '+'}${pad(offset / 60)}:${pad(offset % 60)}`
}

/** Membuat isi file .xlsx. */
export async function writeBackup(data, date = new Date()) {
  const { Workbook } = await loadExcel()
  const book = new Workbook()
  book.calcProperties.fullCalcOnLoad = true
  const font = (extra) => ({ name: 'Arial', size: 10, ...extra })
  const head = (row) => row.eachCell((cell) => {
    cell.font = font({ bold: true, color: { argb: 'FFFFFFFF' } })
    cell.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FF0F6B78' } }
  })
  const table = (name, columns, rows, color) => {
    const sheet = book.addWorksheet(name, { views: [{ state: 'frozen', ySplit: 1 }] })
    sheet.columns = columns.map(([header, width, numFmt]) => ({ header, width, style: { font: font(color && { color: { argb: color } }), ...(numFmt && { numFmt }) } }))
    sheet.addRows(rows)
    head(sheet.getRow(1))
  }

  const guide = book.addWorksheet('Petunjuk')
  guide.getColumn(1).width = 110
  GUIDE.forEach((line, index) => {
    const cell = guide.getCell(index + 1, 1)
    cell.value = line
    cell.font = font(index === 0 && { bold: true, size: 14, color: { argb: 'FF0F6B78' } })
    cell.alignment = { wrapText: true, vertical: 'top' }
  })

  table('Info', [['kunci', 20], ['nilai', 30]], [['format', FORMAT], ['versi_format', FORMAT_VERSION], ['versi_aplikasi', APP_VERSION], ['diekspor_pada', isoLocal(date)], ['mata_uang', data.currency]])
  table('Habit', COLUMNS.Habit, data.habits.map((habit) => [habit.id, habit.title, habit.group, [...habit.days].sort().map((day) => DAY_NAMES[day - 1]).join(','), habit.time || null, toDate(habit.created), toDate(habit.archived), habit.target ?? 1, habit.unit || null, habit.step ?? 1]), 'FF0000FF')
  const byId = new Map(data.habits.map((habit) => [habit.id, habit]))
  const checks = Object.keys(data.log).sort().flatMap((key) => data.log[key].filter((id) => byId.has(id)).map((id) => ({ key, habit: byId.get(id) })))
  table('Centang', COLUMNS.Centang, checks.map(({ key, habit }) => [toDate(key), habit.id, habit.title, habit.group]), 'FF0000FF')
  const blue = 'FF0000FF'
  const yes = (value) => (value ? 'ya' : null)
  table('Hitungan', COLUMNS.Hitungan, Object.keys(data.counts).sort().flatMap((key) => Object.entries(data.counts[key]).filter(([id]) => byId.has(id)).map(([id, count]) => [toDate(key), id, count])), blue)
  table('Kategori', COLUMNS.Kategori, data.categories.map((item) => [item.id, item.name, item.icon, item.tone, yes(item.hidden)]), blue)
  table('Udzur', COLUMNS.Udzur, Object.keys(data.excused).sort().map((key) => [toDate(key)]), 'FF0000FF')
  table('PnL', COLUMNS.PnL, Object.entries(data.pnl).sort().map(([key, { amount, note }]) => [toDate(key), amount, note || null]), 'FF0000FF')
  table('Agenda', COLUMNS.Agenda, data.agenda.map((item) => [item.id, toDate(item.date), item.title, item.time || null]), 'FF0000FF')

  table('Dompet', COLUMNS.Dompet, data.wallets.map((item) => [item.id, item.name, WALLETS[item.kind], item.start, toDate(item.created), item.counted ?? null, item.target ?? null, toDate(item.due), yes(item.archived)]), blue)
  const tx = Object.entries(data.tx).sort(([, a], [, b]) => a.date.localeCompare(b.date) || a.at - b.at)
  table('Transaksi', COLUMNS.Transaksi, tx.map(([id, item]) => [id, toDate(item.date), TX_TYPES[item.type], item.amount, item.wallet || null, item.to ?? null, item.received ?? null, item.category ?? null, item.note || null, item.debt ?? null, item.dir ?? null, yes(item.pay), item.at]), blue)
  table('KategoriUang', COLUMNS.KategoriUang, data.moneyCats.map((item) => [item.id, item.name, TX_TYPES[item.type], item.icon, item.limit, yes(item.hidden)]), blue)
  table('Utang', COLUMNS.Utang, data.debts.map((item) => [item.id, item.person, DEBTS[item.kind], item.amount, toDate(item.date), toDate(item.due), item.note || null]), blue)
  table('Jurnal', COLUMNS.Jurnal, Object.entries(data.journal).sort().map(([key, item]) => [toDate(key), item.mood, item.text || null]), blue)
  table('Ayat', COLUMNS.Ayat, data.marks.map((item) => [item.surah, item.ayat, toDate(item.date), item.note || null]), blue)
  table('Khatam', COLUMNS.Khatam, data.khatams.map((item) => [item.id, toDate(item.start), toDate(item.due), item.from, toDate(item.end)]), blue)
  table('KhatamBaca', COLUMNS.KhatamBaca, data.khatams.flatMap((item) => Object.entries(item.log).sort().map(([key, page]) => [item.id, toDate(key), page])), blue)

  const recap = book.addWorksheet('Rekap', { views: [{ state: 'frozen', xSplit: 1, ySplit: 3 }] })
  const year = date.getFullYear()
  recap.columns = Array.from({ length: 10 }, () => ({ width: 16, style: { font: font() } }))
  recap.getRow(1).values = ['Tahun', year, 'ubah sel biru untuk melihat tahun lain']
  recap.getCell('B1').font = font({ color: { argb: 'FF0000FF' } })
  recap.getRow(3).values = ['bulan', 'salat selesai', 'ibadah selesai', 'habit lain selesai', 'hari udzur', 'hari untung', 'hari rugi', 'total PnL', 'pemasukan', 'pengeluaran']
  head(recap.getRow(3))
  const totals = Array(9).fill(0)
  for (let month = 1; month <= 12; month++) {
    const r = month + 3
    const prefix = `${year}-${String(month).padStart(2, '0')}`
    const within = (column) => `${column},">="&$A${r},${column},"<"&EDATE($A${r},1)`
    const amounts = Object.entries(data.pnl).filter(([key]) => key.startsWith(prefix)).map(([, entry]) => entry.amount)
    // Hasil ikut disimpan supaya angka terlihat di aplikasi yang tidak menghitung rumus.
    const cells = [
      ...['salat', 'ibadah'].map((group) => [`COUNTIFS(${within('Centang!$A:$A')},Centang!$D:$D,"${group}")`, checks.filter(({ key, habit }) => key.startsWith(prefix) && habit.group === group).length]),
      [`COUNTIFS(${within('Centang!$A:$A')},Centang!$D:$D,"<>salat",Centang!$D:$D,"<>ibadah")`, checks.filter(({ key, habit }) => key.startsWith(prefix) && !['salat', 'ibadah'].includes(habit.group)).length],
      [`COUNTIFS(${within('Udzur!$A:$A')})`, Object.keys(data.excused).filter((key) => key.startsWith(prefix)).length],
      [`COUNTIFS(${within('PnL!$A:$A')},PnL!$B:$B,">0")`, amounts.filter((amount) => amount > 0).length],
      [`COUNTIFS(${within('PnL!$A:$A')},PnL!$B:$B,"<0")`, amounts.filter((amount) => amount < 0).length],
      [`SUMIFS(PnL!$B:$B,${within('PnL!$A:$A')})`, amounts.reduce((sum, amount) => sum + amount, 0)],
      ...['in', 'out'].map((type) => [`SUMIFS(Transaksi!$D:$D,${within('Transaksi!$B:$B')},Transaksi!$C:$C,"${TX_TYPES[type]}")`, tx.reduce((sum, [, item]) => (item.type === type && item.date.startsWith(prefix) ? sum + item.amount : sum), 0)]),
    ]
    cells.forEach(([, result], index) => (totals[index] += result))
    recap.getRow(r).values = [{ formula: `DATE($B$1,${month},1)`, result: new Date(Date.UTC(year, month - 1, 1)) }, ...cells.map(([formula, result]) => ({ formula, result }))]
    recap.getCell(r, 1).numFmt = 'mmm yyyy'
  }
  recap.getRow(16).values = ['Total', ...totals.map((result, index) => ({ formula: `SUM(${'BCDEFGHIJ'[index]}4:${'BCDEFGHIJ'[index]}15)`, result }))]
  recap.getRow(16).eachCell((cell) => (cell.font = font({ bold: true })))
  for (let r = 4; r <= 16; r++) for (const column of [8, 9, 10]) recap.getCell(r, column).numFmt = '#,##0.00;-#,##0.00;-'

  return book.xlsx.writeBuffer()
}

/** Excel bisa menyimpan tanggal dan jam sebagai angka hari sejak 30-12-1899. */
const fromSerial = (value) => (typeof value === 'number' ? new Date(Date.UTC(1899, 11, 30) + Math.round(value * 1440) * 60000) : value)

/** Isi sel apa adanya: hasil rumus, teks berformat, dan tautan dijadikan nilai biasa. */
function plain(value) {
  if (value === null || value === undefined) return ''
  if (value instanceof Date) return value
  if (typeof value === 'object') return plain(value.richText ? value.richText.map((part) => part.text).join('') : value.result ?? value.text ?? '')
  return typeof value === 'string' ? value.trim() : value
}

/** Memeriksa seluruh file. Melempar BackupError pada kesalahan pertama, jadi tidak ada data yang setengah terbaca. */
export async function readBackup(buffer, today = new Date()) {
  const { Workbook } = await loadExcel()
  const book = new Workbook()
  const foreign = () => new BackupError('File ini bukan cadangan Istiqomah. Pilih file yang namanya diawali istiqomah-cadangan.')
  try {
    await book.xlsx.load(buffer)
  } catch {
    throw foreign()
  }
  const info = {}
  book.getWorksheet('Info')?.eachRow((row) => (info[plain(row.getCell(1).value)] = plain(row.getCell(2).value)))
  if (info.format !== FORMAT) throw foreign()
  if (!(Number(info.versi_format) <= FORMAT_VERSION)) throw new BackupError('File ini dibuat oleh versi Istiqomah yang lebih baru. Perbarui aplikasi lalu coba lagi.')
  if (!['USD', 'IDR', 'USC'].includes(info.mata_uang)) throw new BackupError('Sheet Info: mata_uang harus USD, IDR, atau USC.')

  const version = Number(info.versi_format)
  const limit = dayKey(today)
  const each = (name, read) => {
    const sheet = book.getWorksheet(name)
    if (!sheet) throw new BackupError(`Sheet ${name} tidak ditemukan di file ini.`)
    const at = {}
    sheet.getRow(1).eachCell((cell, column) => (at[plain(cell.value)] = column))
    const columns = COLUMNS[name].filter(([column]) => version >= 3 || !(name === 'Habit' && NEW_COLUMNS.includes(column)))
    for (const [column] of columns) if (!at[column]) throw new BackupError(`Sheet ${name}: kolom ${column} tidak ditemukan.`)
    sheet.eachRow((row, line) => {
      if (line === 1) return
      const value = (column) => (at[column] ? plain(row.getCell(at[column]).value) : '')
      if (columns.every(([column]) => value(column) === '')) return
      const fail = (message) => { throw new BackupError(`Sheet ${name} baris ${line}: ${message}`) }
      const date = (column, future) => {
        const raw = fromSerial(value(column))
        const key = raw instanceof Date && !Number.isNaN(raw.getTime()) ? raw.toISOString().slice(0, 10) : String(raw)
        const parsed = new Date(`${key}T00:00Z`)
        if (!/^\d{4}-\d\d-\d\d$/.test(key) || Number.isNaN(parsed.getTime()) || parsed.toISOString().slice(0, 10) !== key) fail(`${column} tidak terbaca. Tulis seperti 2026-12-14.`)
        if (key > limit && !future) fail(`${column} tidak boleh setelah hari ini.`)
        return key
      }
      const time = () => {
        const clock = fromSerial(value('jam'))
        const text = clock instanceof Date ? clock.toISOString().slice(11, 16) : String(clock)
        if (text && !/^([01]\d|2[0-3]):[0-5]\d$/.test(text)) fail('jam tidak terbaca. Tulis seperti 04:15.')
        return text
      }
      const text = (column, max, required = true) => {
        const result = String(value(column))
        if ((required && !result) || result.length > max || value(column) instanceof Date) fail(`${column} harus ${required ? '1 sampai' : 'paling banyak'} ${max} huruf.`)
        return result
      }
      const number = (column, { min = 0, max = 1e13, empty } = {}) => {
        const raw = value(column)
        if (raw === '' && empty !== undefined) return empty
        const result = typeof raw === 'number' ? raw : raw === '' ? NaN : Number(raw)
        if (!(result >= min && result <= max)) fail(`${column} tidak terbaca. Isi dengan angka.`)
        return Math.round(result * 100) / 100
      }
      const option = (column, names) => keyOf(names, value(column)) ?? fail(`${column} harus salah satu dari ${Object.values(names).join(', ')}.`)
      read({ value, date, time, text, number, option, flag: (column) => value(column) === 'ya', fail })
    })
  }

  const data = { habits: [], log: {}, excused: {}, pnl: {}, currency: info.mata_uang, agenda: [] }
  const ids = new Set()
  const unique = (seen, id, fail) => {
    if (!id || seen.has(id)) fail('id kosong atau dipakai dua kali.')
    seen.add(id)
    return id
  }
  const groups = new Set(['ibadah', 'sehat'])
  if (version >= 3) {
    const seen = new Set()
    data.categories = []
    each('Kategori', ({ text, number, flag, fail }) => data.categories.push({ id: unique(seen, text('id', 60), fail), name: text('nama', 30), icon: text('ikon', 20), tone: number('warna', { min: 1, max: 8 }), hidden: flag('sembunyi') }))
    if (!seen.has('ibadah')) throw new BackupError('Sheet Kategori: baris ibadah tidak ditemukan.')
    groups.clear()
    for (const id of seen) groups.add(id)
  }
  each('Habit', ({ value, date, time, text, number, fail }) => {
    const id = String(value('id'))
    const title = String(value('nama'))
    const group = value('kelompok')
    if (!id) fail('id kosong.')
    if (ids.has(id)) fail(`id ${id} dipakai dua kali.`)
    if (!title || title.length > 60) fail('nama harus 1 sampai 60 huruf.')
    if (!(SALAT_IDS.includes(id) ? group === 'salat' : groups.has(group))) fail('kelompok tidak sesuai. Isi dengan salat atau id dari sheet Kategori.')
    const days = String(value('hari')).split(',').filter(Boolean).map((name) => DAY_NAMES.indexOf(name.trim()) + 1)
    if (!days.length || days.includes(0)) fail('hari tidak terbaca. Tulis seperti Sen,Kam.')
    const created = date('mulai')
    const archived = value('diarsipkan') === '' ? null : date('diarsipkan')
    if (archived && archived < created) fail('diarsipkan tidak boleh sebelum mulai.')
    if (archived && SALAT_IDS.includes(id)) fail('salat 5 waktu tidak bisa diarsipkan.')
    ids.add(id)
    const target = number('target', { min: 1, max: 100000, empty: 1 })
    data.habits.push({ id, title, group, days: [...new Set(days)].sort(), time: time(), created, archived, ...(target > 1 && { target, unit: text('satuan', 12, false), step: number('langkah', { min: 1, max: target, empty: 1 }) }) })
  })
  const missing = SALAT_IDS.find((id) => !ids.has(id))
  if (missing) throw new BackupError(`Sheet Habit: baris ${missing} tidak ditemukan.`)
  each('Centang', ({ value, date, fail }) => {
    const key = date('tanggal')
    const id = String(value('id_habit'))
    if (!ids.has(id)) fail(`id_habit ${id || 'kosong'} tidak ada di sheet Habit.`)
    const done = (data.log[key] ??= [])
    if (!done.includes(id)) done.push(id)
  })
  each('Udzur', ({ date }) => (data.excused[date('tanggal')] = true))
  each('PnL', ({ value, date, fail }) => {
    const key = date('tanggal')
    if (data.pnl[key]) fail(`tanggal ${key} dipakai dua kali.`)
    const raw = value('jumlah')
    const text = /^([-−+]?)(.*)$/.exec(raw)
    const amount = typeof raw === 'number' ? raw : typeof raw === 'string' && text ? (parseAmount(text[2], data.currency) ?? NaN) * (text[1] && text[1] !== '+' ? -1 : 1) : NaN
    if (!Number.isFinite(amount) || Math.abs(amount) > 1e12) fail('jumlah tidak terbaca. Isi dengan angka.')
    const note = value('catatan')
    if (note instanceof Date || String(note).length > 200) fail('catatan maksimal 200 huruf.')
    data.pnl[key] = { amount: Math.round(amount * 100) / 100 || 0, note: String(note) }
  })
  // File versi 1 belum punya agenda.
  const agendaIds = new Set()
  if (version >= 2) each('Agenda', ({ value, date, time, fail }) => {
    const id = String(value('id'))
    const title = String(value('judul'))
    if (!id || agendaIds.has(id)) fail('id kosong atau dipakai dua kali.')
    if (!title || title.length > 80) fail('judul harus 1 sampai 80 huruf.')
    agendaIds.add(id)
    data.agenda.push({ id, date: date('tanggal', true), title, time: time() })
  })
  if (version >= 3) {
    Object.assign(data, { counts: {}, wallets: [], tx: {}, moneyCats: [], debts: [] })
    const [wallets, cats, debts, txs] = [new Set(), new Set(), new Set(), new Set()]
    each('Hitungan', ({ value, date, number, fail }) => {
      const id = String(value('id_habit'))
      if (!ids.has(id)) fail(`id_habit ${id || 'kosong'} tidak ada di sheet Habit.`)
      ;(data.counts[date('tanggal')] ??= {})[id] = number('jumlah', { min: 1, max: 100000 })
    })
    const optional = (value, date, column) => (value(column) === '' ? '' : date(column, true))
    each('Dompet', ({ value, date, text, number, option, flag, fail }) => {
      const kind = option('jenis', WALLETS)
      data.wallets.push({ id: unique(wallets, text('id', 60), fail), name: text('nama', 40), kind, start: number('saldo_awal', { min: -1e13 }), created: date('dibuat'), archived: flag('arsip'), ...(kind === 'trading' && { counted: number('pnl_awal', { min: -1e13, empty: 0 }) }), ...(kind === 'goal' && { target: number('target', { min: 1 }), due: optional(value, date, 'tenggat') }) })
    })
    each('KategoriUang', ({ text, number, option, flag, fail }) => data.moneyCats.push({ id: unique(cats, text('id', 60), fail), name: text('nama', 40), type: option('jenis', { in: 'masuk', out: 'keluar' }), icon: text('ikon', 20), limit: number('batas', { empty: 0 }), hidden: flag('sembunyi') }))
    each('Utang', ({ value, date, text, number, option, fail }) => data.debts.push({ id: unique(debts, text('id', 60), fail), person: text('orang', 40), kind: option('jenis', DEBTS), amount: number('jumlah', { min: 0.01 }), date: date('tanggal'), due: optional(value, date, 'tenggat'), note: text('catatan', 200, false) }))
    each('Transaksi', ({ value, date, text, number, option, flag, fail }) => {
      const type = option('jenis', TX_TYPES)
      const known = (column, list, sheet) => {
        const id = String(value(column))
        return list.has(id) ? id : fail(`${column} ${id || 'kosong'} tidak ada di sheet ${sheet}.`)
      }
      const id = unique(txs, text('id', 60), fail)
      const item = { type, date: date('tanggal'), amount: number('jumlah', { min: type === 'adjust' ? -1e13 : 0.01 }), wallet: type === 'debt' && value('dompet') === '' ? '' : known('dompet', wallets, 'Dompet'), note: text('catatan', 200, false), at: number('urutan', { empty: 0 }) }
      if (type === 'in' || type === 'out') item.category = known('kategori', cats, 'KategoriUang')
      if (type === 'move') Object.assign(item, { to: known('ke_dompet', wallets, 'Dompet'), received: number('diterima', { min: 0.01 }) })
      if (type === 'debt') Object.assign(item, { debt: known('id_utang', debts, 'Utang'), dir: number('arah', { min: -1, max: 1 }) < 0 ? -1 : 1, pay: flag('bayar') })
      data.tx[id] = item
    })
  }
  if (version >= 4) {
    Object.assign(data, { journal: {}, marks: [], khatams: [] })
    const whole = (number, column, options, fail) => {
      const result = number(column, options)
      return Number.isInteger(result) ? result : fail(`${column} harus bilangan bulat.`)
    }
    each('Jurnal', ({ date, text, number, fail }) => {
      const key = date('tanggal')
      if (data.journal[key]) fail(`tanggal ${key} dipakai dua kali.`)
      data.journal[key] = { mood: whole(number, 'suasana', { max: 5, empty: 0 }, fail), text: text('tulisan', 5000, false) }
    })
    const marks = new Set()
    each('Ayat', ({ date, text, number, fail }) => {
      const surah = whole(number, 'surah', { min: 1, max: 114 }, fail)
      const ayat = whole(number, 'ayat', { min: 1, max: SURAHS[surah - 1][3] }, fail)
      data.marks.push({ id: unique(marks, `${surah}:${ayat}`, fail), surah, ayat, date: date('disimpan'), note: text('catatan', 1000, false) })
    })
    const khatams = new Set()
    each('Khatam', ({ value, date, text, number, fail }) => data.khatams.push({ id: unique(khatams, text('id', 60), fail), start: date('mulai'), due: date('tenggat', true), from: whole(number, 'halaman_awal', { max: 603, empty: 0 }, fail), log: {}, end: value('selesai') === '' ? null : date('selesai') }))
    each('KhatamBaca', ({ value, date, number, fail }) => {
      const khatam = data.khatams.find(({ id }) => id === String(value('id_khatam'))) ?? fail('id_khatam tidak ada di sheet Khatam.')
      khatam.log[date('tanggal')] = whole(number, 'halaman', { max: 604 }, fail)
    })
  }
  return { data, exportedAt: String(info.diekspor_pada ?? '') }
}

/** Menggabungkan file ke data HP. Jika ada yang sama, versi HP dipertahankan. */
export function mergeBackup(phone, file) {
  const hasPnl = (data) => Object.keys(data.pnl).length > 0 || !!data.wallets?.some(({ kind }) => kind === 'trading')
  if (hasPnl(phone) && hasPnl(file) && phone.currency !== file.currency) throw new BackupError(`Mata uang berbeda: HP memakai ${phone.currency}, file memakai ${file.currency}. Samakan dulu, atau pilih Ganti semua.`)
  const fromFile = new Map(file.habits.map((habit) => [habit.id, habit]))
  const known = new Set(phone.habits.map((habit) => habit.id))
  const log = { ...phone.log }
  for (const [key, ids] of Object.entries(file.log)) log[key] = [...new Set([...(log[key] ?? []), ...ids])]
  const union = (name) => [...phone[name], ...(file[name] ?? []).filter((item) => !phone[name].some(({ id }) => id === item.id))]
  const counts = { ...phone.counts }
  for (const [key, day] of Object.entries(file.counts ?? {})) counts[key] = { ...day, ...counts[key] }
  // PnL hanya boleh masuk ke satu dompet Trading, jadi yang dari file diarsipkan jika HP sudah punya.
  const hasTrading = phone.wallets.some(({ kind, archived }) => kind === 'trading' && !archived)
  const wallets = union('wallets').map((wallet) => (hasTrading && wallet.kind === 'trading' && !phone.wallets.some(({ id }) => id === wallet.id) ? { ...wallet, archived: true } : wallet))
  return {
    counts,
    categories: union('categories'),
    wallets,
    tx: { ...file.tx, ...phone.tx },
    moneyCats: union('moneyCats'),
    debts: union('debts'),
    journal: { ...file.journal, ...phone.journal },
    marks: union('marks'),
    khatams: union('khatams').map((item) => (!item.end && phone.khatams.some((own) => !own.end && own.id !== item.id) && !phone.khatams.some(({ id }) => id === item.id) ? { ...item, end: Object.keys(item.log).sort().at(-1) ?? item.start } : item)), // hanya satu target yang berjalan
    habits: [
      // Tanggal mulai memakai yang paling awal, supaya riwayat dari file ikut dihitung.
      ...phone.habits.map((habit) => ({ ...habit, created: [habit.created, fromFile.get(habit.id)?.created ?? habit.created].sort()[0] })),
      ...file.habits.filter((habit) => !known.has(habit.id)),
    ],
    log,
    excused: { ...file.excused, ...phone.excused },
    pnl: { ...file.pnl, ...phone.pnl },
    currency: hasPnl(phone) ? phone.currency : file.currency,
    agenda: [...phone.agenda, ...file.agenda.filter((item) => !phone.agenda.some(({ id }) => id === item.id))],
  }
}
