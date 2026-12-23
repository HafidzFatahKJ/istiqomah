// Membuat test/samples/hasil-4.2.json: masukan acak beserta hasil dari kode JavaScript versi 4.2.
// Jalankan dari folder flutter: node tool/contoh.mjs
import { mkdirSync, writeFileSync } from 'node:fs'
const lib = new URL('../../app/src/lib/', import.meta.url)
const load = (name) => import(new URL(name, lib))
const [L, F, H, E, O, Q, R, W, K, B] = await Promise.all(['logic', 'finance', 'hijri', 'explain', 'online', 'quran', 'reminders', 'widget', 'qibla', 'backup'].map((name) => load(`${name}.js`)))

let seed = 20261214
const random = () => ((seed = (seed * 1103515245 + 12345) % 2147483648) / 2147483648)
const int = (max) => Math.floor(random() * max)
const pick = (list) => list[int(list.length)]
const clone = (value) => JSON.parse(JSON.stringify(value))
const local = (date) => `${L.dayKey(date)}T${String(date.getHours()).padStart(2, '0')}:${String(date.getMinutes()).padStart(2, '0')}`
const now = new Date(2026, 11, 14, 14, 37)
const today = L.dayKey(now)
const day = (back) => L.dayKey(L.addDays(now, -back))
const texts = ['', 'Makan siang', 'Kopi & "roti" <enak>', 'اللّٰه 😀', "Jum'at\nberkah"]

function makeData() {
  const habits = ['subuh', 'dzuhur', 'ashar', 'maghrib', 'isya'].map((id) => ({ id, title: id[0].toUpperCase() + id.slice(1), group: 'salat', days: [1, 2, 3, 4, 5, 6, 7], time: pick(['', '04:30', '18:05']), created: day(80), archived: null }))
  const groups = ['ibadah', 'sehat', 'belajar']
  for (let i = 0; i < 8; i++) {
    const created = 10 + int(80)
    const target = pick([0, 0, 8, 30])
    habits.push({ id: `h${i}`, title: `Habit ${i}`, group: pick(groups), days: [1, 2, 3, 4, 5, 6, 7].filter(() => random() < 0.7).concat(i % 7 + 1).filter((d, at, all) => all.indexOf(d) === at).sort(), time: pick(['', '', '05:00', '21:15']), created: day(created), archived: random() < 0.25 ? day(int(created)) : null, ...(target && { target, unit: pick(['gelas', 'menit']), step: pick([1, 5]) }) })
  }
  const data = { habits, log: {}, counts: {}, excused: {}, pnl: {}, currency: pick(['USD', 'USC', 'IDR']), agenda: [], categories: groups.map((id, at) => ({ id, name: `Kategori ${id}`, icon: 'hati', tone: at + 1, hidden: at === 2 })), wallets: [], tx: {}, moneyCats: clone(F.MONEY_CATEGORIES), debts: [], journal: {}, marks: [], khatams: [] }
  for (let back = 0; back < 90; back++) {
    const key = day(back)
    const done = habits.filter(() => random() < 0.6).map(({ id }) => id)
    if (done.length) data.log[key] = done
    if (random() < 0.3) data.counts[key] = { [pick(habits).id]: 1 + int(9) }
    if (random() < 0.08) data.excused[key] = true
    if (random() < 0.5) data.pnl[key] = { amount: Math.round((random() - 0.45) * 20000) / 100 || 1, note: pick(texts) }
    if (random() < 0.2) data.journal[key] = { mood: int(6), text: pick(texts) }
  }
  data.moneyCats[0].limit = 500000
  data.wallets.push({ id: 'w1', name: 'Tunai', kind: 'cash', start: int(1e6), created: day(60), archived: false }, { id: 'w2', name: 'Bank', kind: 'bank', start: -250.5, created: day(50), archived: random() < 0.3 }, { id: 'w3', name: 'Trading', kind: 'trading', start: 500.25, created: day(30), archived: false, counted: 12.5 }, { id: 'w4', name: 'Umrah', kind: 'goal', start: 0, created: day(20), archived: false, target: 35000000, due: pick(['', '2028-12-01']) })
  data.debts.push({ id: 'd1', person: 'Budi', kind: 'owe', amount: 200000, date: day(20), due: '2027-01-10', note: '' }, { id: 'd2', person: 'Sari', kind: 'lend', amount: 75000.5, date: day(9), due: '', note: 'Buku' }, { id: 'd3', person: 'Ani', kind: 'lend', amount: 1000, date: day(9), due: '2026-12-20', note: '' })
  const wallet = () => pick(['w1', 'w2', 'w3', 'w4'])
  for (let i = 0; i < 120; i++) {
    const type = pick(['in', 'out', 'out', 'out', 'move', 'adjust', 'debt'])
    const item = { note: pick(texts), at: 1e12 + int(50), type, date: day(int(60)), amount: type === 'adjust' ? int(1000) - 500 || 3 : 1 + int(5e6) / 100, wallet: wallet() }
    if (type === 'in') item.category = pick(['gaji', 'usaha'])
    if (type === 'out') item.category = pick(['makan', 'transport', 'sedekah'])
    if (type === 'move') Object.assign(item, { to: wallet(), received: 1 + int(1e5) })
    if (type === 'debt') Object.assign(item, { debt: pick(['d1', 'd2', 'd3']), dir: pick([1, -1]), pay: random() < 0.5 })
    data.tx[`t${i}`] = item
  }
  data.agenda.push({ id: 'a1', date: '2026-12-20', title: 'Kajian', time: '09:00' }, { id: 'a2', date: today, title: 'Rapat', time: '08:00' }, { id: 'a3', date: '2027-02-01', title: 'Ujian', time: '' })
  data.marks.push({ id: '2:255', surah: 2, ayat: 255, date: day(3), note: 'Hafalkan' }, { id: '114:6', surah: 114, ayat: 6, date: day(1), note: '' })
  data.khatams.push({ id: 'k1', start: day(70), due: day(40), from: 0, log: { [day(60)]: 300, [day(41)]: 604 }, end: day(41) }, { id: 'k2', start: day(10), due: '2027-01-20', from: 20, log: { [day(9)]: 35, [day(2)]: 60, [today]: 66 }, end: null })
  return data
}

const schedule = {}
for (let i = -5; i < 70; i++) schedule[L.dayKey(L.addDays(now, i))] = { imsak: '04:00', subuh: '04:10', terbit: '05:30', dhuha: '05:55', dzuhur: '11:45', ashar: '15:10', maghrib: '17:58', isya: '19:13' }
const online = { city: { id: '1219', name: 'KOTA BANDUNG (BARAT)' }, schedule, holidays: {}, updated: null }
const settings = { autoSalat: true, sticky: true, sounds: { byId: { subuh: 'file:1.mp3', agenda: 'senyap', h1: 'hilang' }, files: [{ id: 'file:1.mp3', name: 'Adzan Makkah' }] } }
const hash = (data) => { let value = 0; for (const char of JSON.stringify(data)) value = (value * 31 + char.codePointAt(0)) | 0; return String(value) }

const sets = [1, 2, 3, 4].map((step) => {
  const data = makeData()
  const state = { ...data, settings: { ...settings, autoSalat: step % 2 === 0 } }
  const month = new Date(2026, 10, 1)
  const changed = clone({ log: data.log, counts: data.counts })
  const changes = Array.from({ length: 30 }, () => [int(data.habits.length), day(int(5)), int(12) - 1])
  for (const [at, key, value] of changes) L.setCount(data.habits[at], changed, key, value)
  const file = makeData()
  file.currency = data.currency
  file.habits = file.habits.map((habit, at) => (at > 9 ? { ...habit, id: `lain${at}` } : habit))
  file.log = Object.fromEntries(Object.entries(file.log).map(([key, ids]) => [key, ids.filter((id) => file.habits.some((habit) => habit.id === id))]))
  file.wallets = file.wallets.map((wallet) => ({ ...wallet, id: `f${wallet.id}` }))
  file.khatams = file.khatams.map((item) => ({ ...item, id: `f${item.id}` }))
  return {
    data, file, hash: hash(data), summary: B.summarize(data), merged: B.mergeBackup(data, file), changes, changed, settings: state.settings,
    rates: Array.from({ length: 90 }, (_, back) => L.dayRate(data, L.addDays(now, -back))),
    streaks: data.habits.map((habit) => L.streak(habit, data, now)),
    months: data.habits.map((habit) => L.monthCount(habit, data, month, now)),
    counts: data.habits.map((habit) => L.habitCount(habit, data, day(3))),
    monthSummary: L.monthSummary(data, month, now), pnl: L.pnlSummary(data.pnl, '2026-11'),
    balances: F.balances(data), wealth: [0, 16250].map((rate) => F.wealth(data, rate)), flow: F.flow(data.tx, '2026-12'),
    debts: data.debts.map((debt) => F.debtState(debt, data.tx)), days: F.byDay(data.tx, () => true, 60),
    khatam: data.khatams.map((item) => Q.khatamState(item, today)),
    reminders: R.buildReminders(state, online, now), settled: R.settledToday(data, now), widget: W.widgetData(data, schedule, now),
  }
})

// Gambar pixel: isi setiap gambar diringkas menjadi satu angka.
let grid
globalThis.document = { createElement: () => ({
  getContext() {
    const self = this
    return { fillRect(x, y, w, h) {
      grid ??= Array(self.width * self.height).fill(-1)
      for (let row = Math.max(0, y); row < Math.min(self.height, y + h); row++) for (let column = Math.max(0, x); column < Math.min(self.width, x + w); column++) grid[row * self.width + column] = parseInt(this.fillStyle.slice(1), 16)
    } }
  },
  toDataURL() { const value = grid.reduce((sum, color) => (sum * 31 + color) | 0, 0); grid = undefined; return value },
}) }
const { art } = await load('pixel.js')
const skies = ['subuh', 'dzuhur', 'ashar', 'maghrib', 'isya']
const arts = [['tile'], ['cloud'], ...skies.map((id) => ['scene', id]), ...skies.flatMap((id) => [0, 1, 2, 3, 4].map((step) => ['door', id, step]))].map((name) => [...name, art(...name)])

const amounts = ['7,25', '7.25', '1.250,50', '1,250.50', '1.250', '1250', '1.25', '12.345.678', '1.2.3', '', 'abc', '0', '0,5', '1.250.50', ' 5 ', '-5', '999999999999', '1000000000001', '1,250,50', '007']
const numbers = [0, 0.5, 1.005, 2.675, -2.5, 999.995, 1234567.891, -1000, 25000, 1e12, 0.125, -0.004]
// Sama dengan compact() di PnlView.vue.
function compact(value) {
  const size = Math.abs(value)
  const text = size.toLocaleString('id-ID', size >= 1000 ? { notation: 'compact', maximumFractionDigits: 0 } : { maximumFractionDigits: size < 1 ? 1 : 0 })
  return `${value < 0 ? '-' : value > 0 ? '+' : ''}${text.replace(/\s/g, '')}`
}
const short = [0, 0.04, 0.5, -0.96, 1, 7.25, -12.5, 999.4, 999.6, 1000, 1499, 1500, -25000, 999499, 999500, 1234567, 999999999, 5e9, 1e12, 99999]
const queries = ['', 'yasin', 'al baqoroh', 'Al-Baqarah 255', '2:255', '36', 'kahfi', 'sapi', 'an nas 9', 'ar rahman', 'ali imran 200', 'qoroh', 'xyz', '115', 'yasin 5', "jumu'ah", '1 2 3', 'Yā Sīn', 'nur', '!']
const hijri = []
for (let date = new Date(1990, 0, 1); date.getFullYear() < 2080; date = L.addDays(date, 1)) { const { day: d, month, year } = H.toHijri(date); hijri.push(year * 10000 + month * 100 + d) }
const year = Array.from({ length: 800 }, (_, at) => L.addDays(new Date(2026, 0, 1), at))
const places = [[-6.2, 106.82], [5.55, 95.32], [-8.65, 140.4], [51.5, -0.12], [21.5, 39.2], [-33.9, 151.2]]
const result = {
  now: local(now), arts, sets, schedule, online,
  amounts: amounts.flatMap((text) => ['USD', 'IDR'].map((currency) => [text, currency, L.parseAmount(text, currency)])),
  numbers: numbers.map((value) => [value, value.toLocaleString('id-ID', { minimumFractionDigits: 2, maximumFractionDigits: 2 }), value.toLocaleString('id-ID', { maximumFractionDigits: 0 }), Math.round(value)]),
  dates: ['2026-12-14', '2026-02-06', '2027-05-01', '2026-08-16'].map((key) => { const at = L.fromKey(key); return [key, ...[{ day: 'numeric', month: 'long' }, { day: 'numeric', month: 'short', year: 'numeric' }, { month: 'long', year: 'numeric' }, { month: 'short', year: 'numeric' }, { weekday: 'long', day: 'numeric', month: 'long' }, { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }, { weekday: 'long', day: 'numeric', month: 'short' }, { weekday: 'short', day: 'numeric', month: 'short' }].map((options) => L.dateText(at, options))] }),
  short: short.map((value) => [value, compact(value)]),
  hijri, hijriText: H.hijriText(now, -1), islamic: year.flatMap((date) => [-1, 0, 2].map((shift) => [H.hijriEvent(date, shift), H.fasting(date, shift)])),
  cells: [0, 1, 2, 3].map((add) => { const start = H.hijriMonthStart(L.addDays(now, add * 31), 1); return H.hijriCells(start, 1).map((date) => date && L.dayKey(date)) }), monthCells: [2, 5, 8].map((month) => L.monthCells(new Date(2026, month - 1, 1)).map((date) => date && L.dayKey(date))),
  holidays: ['Tahun Baru 2027 Masehi', 'Imlek', 'Wafat Isa Almasih', 'Idulfitri 1448 H', 'Idul Adha', 'Tahun Baru Islam', 'Pilkada', 'Hari Raya Waisak'].flatMap((name) => [false, true].map((leave) => [name, leave, E.explainHoliday({ name, leave })])),
  next: [[4, 9], [4, 10], [12, 0], [19, 13], [23, 59]].map(([hour, minute]) => { const at = new Date(2026, 11, 14, hour, minute, 30); const found = O.nextSalat(schedule, at); return [hour, minute, found.id, found.time, found.minutes, local(found.at)] }),
  cities: ['KOTA BANDUNG', 'KAB. ACEH BARAT', 'KOTA TEBING-TINGGI', "KAB. TOLI-TOLI (UTARA)"].map((name) => [name, O.cityName({ name })]),
  searches: queries.map((query) => [query, Q.findSurah(query).map(({ surah, ayat }) => [surah, ayat])]),
  daily: Array.from({ length: 400 }, (_, at) => Q.dailyVerse(L.addDays(now, at))), juz: Array.from({ length: 6236 }, (_, at) => Q.juzOf(...Q.verseAt(at))), khatamDue: Q.khatamDue(today, 60),
  goals: [[{ target: 1000, due: '2027-06-01' }, 250], [{ target: 1000, due: '' }, 250], [{ target: 1000, due: '2026-12-14' }, 250], [{ target: 1000, due: '2026-12-20' }, 1200]].map(([goal, saved]) => [goal, saved, F.goalState(goal, saved, today)]),
  zakat: [[2e8, 5e6, 1e6, 1.5e6], [1e7, 0, 0, 1.5e6], [5, 0, 9, 0]].map(([money, receivable, debts, gold]) => [money, receivable, debts, gold, F.zakat({ money, receivable, debts, gold })]),
  qibla: places.map(([lat, lon]) => [lat, lon, K.qiblaAngle(lat, lon), K.distanceTo(lat, lon), K.turnTo(350, K.qiblaAngle(lat, lon)), K.compassName(K.qiblaAngle(lat, lon))]),
}
mkdirSync(new URL('../test/samples/', import.meta.url), { recursive: true })
writeFileSync(new URL('../test/samples/hasil-4.2.json', import.meta.url), JSON.stringify(result))
// Cadangan 4.2 dari data yang sama, untuk memastikan 5.0 membacanya tanpa perbedaan.
for (const [at, { data }] of sets.entries()) writeFileSync(new URL(`../test/samples/cadangan-${at + 1}.xlsx`, import.meta.url), Buffer.from(await B.writeBackup(data, now)))
console.log('selesai')
