import { Network } from '@capacitor/network'
import { Preferences } from '@capacitor/preferences'
import { computed, reactive, ref, shallowReactive, shallowRef, toRaw, watch } from 'vue'
import { mergeBackup } from './backup'
import { MONEY_CATEGORIES, balances, debtState, flow, limitState, wealth } from './finance'
import { addDays, dayKey, fromKey, isPlanned, setCount } from './logic'
import { Phone, Reminder } from './native'
import { emptyCache, nextSalat, refreshCache } from './online'
import { applyDone, buildReminders, settledToday } from './reminders'
import { widgetData } from './widget'

const KEY = 'rutin-pips' // nama lama dipertahankan supaya data versi sebelumnya tetap terbaca
const UNDO_KEY = 'istiqomah-sebelum-pulih' // salinan data sebelum pemulihan terakhir
const ONLINE_KEY = 'istiqomah-online' // hasil unduhan dari internet
const DATA = ['habits', 'log', 'counts', 'excused', 'pnl', 'currency', 'agenda', 'categories', 'wallets', 'tx', 'moneyCats', 'debts', 'journal', 'marks', 'khatams'] // yang ikut dicadangkan
const MAPS = ['log', 'counts', 'excused', 'pnl', 'tx', 'journal'] // kumpulan besar, hanya lapisan luarnya yang dipantau
const EVERY_DAY = [1, 2, 3, 4, 5, 6, 7]

export const APP_VERSION = '4.2'
export const SALAT = [['subuh', 'Subuh'], ['dzuhur', 'Dzuhur'], ['ashar', 'Ashar'], ['maghrib', 'Maghrib'], ['isya', 'Isya']]
// tone memakai warna --tone-1 sampai --tone-8 di style.css
const CATEGORIES = [['ibadah', 'Ibadah', 'kubah'], ['sehat', 'Kesehatan', 'hati'], ['belajar', 'Belajar', 'buku'], ['kerja', 'Kerja', 'koper'], ['uang', 'Keuangan', 'dinar'], ['sosial', 'Keluarga dan sosial', 'pesan'], ['rumah', 'Rumah', 'rumah'], ['diri', 'Diri', 'bintang']].map(([id, name, icon], index) => ({ id, name, icon, tone: index + 1, hidden: false }))
export const CURRENCIES = ['USD', 'IDR', 'USC']
export const DAYS = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min']
const idea = (group, title, extra = {}) => ({ group, title, days: EVERY_DAY, ...extra })
export const IDEAS = [
  idea('ibadah', "Tilawah Al-Qur'an"), idea('ibadah', 'Dzikir pagi'), idea('ibadah', 'Dzikir petang'), idea('ibadah', 'Salat Dhuha'), idea('ibadah', 'Salat Tahajud'), idea('ibadah', 'Salat rawatib'),
  idea('ibadah', 'Sedekah'), idea('ibadah', 'Puasa Senin-Kamis', { days: [1, 4] }), idea('ibadah', 'Baca surah Al-Kahfi', { days: [5] }),
  idea('sehat', 'Minum air putih', { target: 8, unit: 'gelas' }), idea('sehat', 'Jalan kaki', { target: 30, unit: 'menit', step: 10 }), idea('sehat', 'Olahraga', { days: [2, 4, 6] }), idea('sehat', 'Makan sayur dan buah'), idea('sehat', 'Kurangi minuman manis'), idea('sehat', 'Tidur lebih awal'),
  idea('belajar', 'Baca buku', { target: 10, unit: 'halaman', step: 5 }), idea('belajar', 'Belajar bahasa', { target: 15, unit: 'menit', step: 5 }), idea('belajar', 'Ulang pelajaran', { days: [1, 2, 3, 4, 5] }),
  idea('kerja', 'Tulis 3 prioritas hari ini', { days: [1, 2, 3, 4, 5] }), idea('kerja', 'Fokus tanpa HP', { target: 60, unit: 'menit', step: 15, days: [1, 2, 3, 4, 5] }),
  idea('uang', 'Catat pengeluaran'), idea('uang', 'Sisihkan tabungan', { days: [5] }), idea('uang', 'Evaluasi trading', { days: [6] }),
  idea('sosial', 'Kabari orang tua'), idea('sosial', 'Silaturahmi', { days: [7] }),
  idea('rumah', 'Rapikan kamar'), idea('rumah', 'Bersihkan rumah', { days: [6] }),
  idea('diri', 'Tulis rasa syukur'), idea('diri', 'Batasi media sosial'),
]
export const STARTERS = ["Tilawah Al-Qur'an", 'Dzikir pagi', 'Minum air putih', 'Catat pengeluaran']

export const state = reactive({
  version: 3,
  habits: [],
  log: shallowReactive({}), // { '2026-12-14': [idHabit, ...] }
  counts: shallowReactive({}), // { '2026-12-14': { idHabit: 3 } }, untuk habit dengan jumlah
  excused: shallowReactive({}), // { '2026-12-14': true }
  pnl: shallowReactive({}), // { '2026-12-14': { amount, note } }
  currency: 'USD',
  agenda: [], // { id, date, title, time }
  categories: CATEGORIES, // { id, name, icon, tone, hidden }
  wallets: [], // { id, name, kind, start, created, archived, counted (trading), target dan due (target tabungan) }
  tx: shallowReactive({}), // { id: { type, date, amount, wallet, ... } }, lihat finance.js
  moneyCats: MONEY_CATEGORIES, // { id, name, type, icon, limit, hidden }
  debts: [], // { id, person, kind: 'owe' | 'lend', amount, date, due, note }
  journal: shallowReactive({}), // { '2026-12-14': { mood: 0-5, text } }
  marks: [], // ayat tersimpan: { id: '2:255', surah, ayat, date, note }
  khatams: [], // { id, start, due, from, log: { tanggal: halaman }, end }, yang berjalan end-nya kosong
  settings: { lock: false, place: null, quran: { mode: 'ayat', last: null, latin: true, arti: true, size: 30, qari: 'Misyari-Rasyid-Al-Afasi' }, dzikir: { day: '', counts: {} }, tasbih: { count: 0, target: 33, text: 0 }, rate: null, gold: null, autoSalat: false, motion: 'auto', remindedOn: '', sticky: true, sounds: { byId: {}, files: [] }, hijriShift: 0, calendar: 'masehi', theme: 'auto', lastBackup: null, backupMark: '', snoozeUntil: '', onboarded: false },
})

export const online = shallowRef(emptyCache()) // jadwal salat, hari libur, dan ayat yang tersimpan
export const connected = ref(true) // ada internet atau tidak
export const syncing = ref(false)
export const syncError = ref('')
export const ready = ref(false)
export const saveFailed = ref(false)
/** Misalnya 'Ashar 15:12, 1 jam 20 menit lagi', atau kosong jika jadwal belum ada. */
export const nextText = computed(() => {
  const next = nextSalat(online.value.schedule, now.value)
  if (!next) return ''
  const hours = Math.floor(next.minutes / 60)
  return `${SALAT.find(([id]) => id === next.id)[1]} ${next.time}, ${hours ? `${hours} jam ` : ''}${next.minutes % 60} menit lagi`
})
export const canUndoRestore = ref(false)
export const toast = ref(null) // { text, undo }
export const now = ref(new Date())
export const active = computed(() => state.habits.filter((habit) => !habit.archived))

/** Salat dan semua kategori habit, dengan habit yang masih aktif. */
export const groups = computed(() => [{ id: 'salat', name: 'Salat 5 waktu', icon: 'pintu', tone: 1 }, ...state.categories].map((group) => ({ ...group, habits: active.value.filter((habit) => habit.group === group.id) })))

/** Catatan harian bisa ribuan, jadi hanya lapisan luarnya yang dipantau. Isinya selalu diganti utuh. */
function assign(data) {
  for (const key of DATA) if (data[key] !== undefined) state[key] = MAPS.includes(key) ? shallowReactive(data[key]) : data[key]
}

const newId = () => `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`
const create = (habit) => ({ id: newId(), time: '', archived: null, created: dayKey(now.value), ...habit })

export async function load() {
  const { value } = await Preferences.get({ key: KEY })
  const saved = value ? JSON.parse(value) : {}
  assign(saved)
  // Pengguna versi sebelumnya tidak perlu melihat panduan awal.
  Object.assign(state.settings, { onboarded: !!saved.version }, saved.settings)
  if (!(saved.version >= 2)) {
    for (const habit of state.habits) habit.group ??= 'sehat'
    state.habits.unshift(...SALAT.map(([id, title]) => create({ id, title, group: 'salat', days: EVERY_DAY })))
  }
  canUndoRestore.value = !!(await Preferences.get({ key: UNDO_KEY })).value
  const cached = (await Preferences.get({ key: ONLINE_KEY })).value
  if (cached) online.value = { ...emptyCache(), ...JSON.parse(cached) }
  if (state.settings.lock) {
    locked.value = true
    Phone.hide({ on: true }).catch(() => {})
  }
  await collectDone().catch(() => {})
  Reminder.addListener('done', () => collectDone().catch(() => {}))
  delete state.settings.mode // versi 3.1 masih memakai pilihan mode
  ready.value = true
  unsaved.value = state.settings.backupMark !== mark()
  // log, pnl, dan excused tidak ikut dipantau di sini. Fungsi yang mengubahnya memanggil changed().
  watch(() => [state.habits, state.agenda, state.currency, state.categories, state.wallets, state.moneyCats, state.debts, state.marks, state.khatams], changed, { deep: true })
  watch(() => state.settings, queueSave, { deep: true })
  // Kurs hanya diunduh jika ada dompet Trading dalam mata uang asing.
  watch(needsRate, (needed) => {
    lastTry = 0
    if (needed) sync()
  })
  queueSave()
  // Pengingat bertanggal disiapkan ulang sekali sehari, setelah layar selesai tampil.
  setTimeout(refreshReminders, 2000)
  setTimeout(watchNetwork, 1000)
}

/** Pengingat dipasang ulang sekali sehari, dan habit yang sudah selesai tidak diingatkan lagi. */
export function refreshReminders() {
  collectDone().catch(() => {})
  if (state.settings.remindedOn !== stamp()) scheduleReminders().catch(() => {})
  else settle().catch(() => {})
}

const unsaved = ref(false) // ada perubahan sejak cadangan terakhir
function changed() {
  unsaved.value = true
  queueSave()
}

let saveTimer
/** Menyimpan setelah jeda singkat, supaya beberapa ketukan cukup ditulis sekali. */
function queueSave() {
  clearTimeout(saveTimer)
  saveTimer = setTimeout(flush, 400)
}
/** Langsung menyimpan. Dipanggil juga saat aplikasi ditinggalkan. */
export function flush() {
  if (!saveTimer) return
  clearTimeout(saveTimer)
  saveTimer = null
  settle().catch(() => {})
  drawWidget()
  return Preferences.set({ key: KEY, value: JSON.stringify(toRaw(state)) }).then(() => (saveFailed.value = false), () => (saveFailed.value = true))
}

/** Menyelesaikan panduan awal dengan habit pilihan. */
export function finishSetup(ideas) {
  state.habits.push(...ideas.map(create))
  state.settings.onboarded = true
}

let toastTimer
function offerUndo(text, undo) {
  clearTimeout(toastTimer)
  toast.value = { text, undo: undo && (() => { undo(); toast.value = null }) }
  toastTimer = setTimeout(() => (toast.value = null), 6000)
}

let drawn = ''
/** Widget hanya dikirimi data jika isinya berubah. */
function drawWidget() {
  const data = JSON.stringify(widgetData(state, online.value.schedule, now.value))
  if (data === drawn) return
  drawn = data
  Phone.widget({ data }).catch(() => {})
}

// --- Kunci aplikasi ---

export const locked = ref(false)
let checking = false
let leftAt = 0
/** Membuka kunci. HP tanpa kunci layar tidak bisa memeriksa, jadi aplikasi tetap dibuka. */
export async function unlock() {
  if (checking) return
  checking = true
  const { result } = await Phone.verify().catch(() => ({ result: 'no' }))
  checking = false
  leftAt = Date.now()
  if (result !== 'no') locked.value = false
}
/** Mengunci lagi jika aplikasi ditinggalkan lebih dari 1 menit. */
export function guard(visible) {
  if (!visible) leftAt ||= Date.now()
  else {
    if (state.settings.lock && !checking && leftAt && Date.now() - leftAt > 60000) {
      locked.value = true
      unlock()
    }
    leftAt = 0
  }
}
/** Menyalakan atau mematikan kunci. Mengembalikan 'ok', 'no', atau 'none'. */
export async function setLock(value) {
  checking = true
  const { result } = await Phone.verify().catch(() => ({ result: 'no' }))
  checking = false
  leftAt = Date.now()
  if (result === 'ok' || (!value && result === 'none')) {
    state.settings.lock = value
    Phone.hide({ on: value }).catch(() => {})
  }
  return result
}

// --- Internet ---

let lastTry = 0

/** Mengikuti sambungan HP: begitu tersambung, data langsung diperbarui. */
async function watchNetwork() {
  const update = (status) => {
    connected.value = status.connected
    if (!status.connected) return
    lastTry = 0
    sync()
  }
  Network.addListener('networkStatusChange', update)
  update(await Network.getStatus().catch(() => ({ connected: navigator.onLine })))
}

/** Mengunduh data yang belum ada, dan memperbarui semuanya jika sudah lebih dari seminggu. */
export async function sync({ force = false } = {}) {
  if (!connected.value || syncing.value || (!force && Date.now() - lastTry < (syncError.value ? 3e5 : 36e5))) return
  syncing.value = true
  lastTry = Date.now()
  const stale = online.value.updated && Date.now() - new Date(online.value.updated) > 7 * 864e5
  let city
  do {
    city = online.value.city?.id
    const { cache, failed } = await refreshCache(online.value, now.value, { force: force || !!stale, rate: needsRate.value })
    // Kota bisa diganti saat unduhan berjalan. Jadwal kota lama dibuang, lalu unduh lagi.
    const same = online.value.city?.id === city
    online.value = { ...cache, ...(!same && { city: online.value.city, schedule: {} }), updated: failed.length ? cache.updated : new Date().toISOString() }
    syncError.value = failed.length ? `Gagal mengunduh: ${failed.join(', ')}. Data yang tersimpan tetap dipakai.` : ''
  } while (online.value.city?.id !== city)
  syncing.value = false
  Preferences.set({ key: ONLINE_KEY, value: JSON.stringify(online.value) }).catch(() => (saveFailed.value = true))
  if (state.settings.autoSalat) scheduleReminders().catch(() => {})
  drawWidget()
}

export function setCity(city) {
  online.value = { ...online.value, city, schedule: {} }
  return sync({ force: true })
}

/** Mengembalikan false jika izin notifikasi ditolak. */
export function setAutoSalat(value) {
  state.settings.autoSalat = value
  return scheduleReminders()
}

// --- Agenda ---

export function saveAgenda({ id, ...item }) {
  const saved = state.agenda.find((entry) => entry.id === id)
  if (saved) Object.assign(saved, item)
  else state.agenda.push({ id: newId(), ...item })
  return scheduleReminders()
}

export function removeAgenda(id) {
  const [item] = state.agenda.splice(state.agenda.findIndex((entry) => entry.id === id), 1)
  offerUndo('Agenda dihapus.', () => {
    state.agenda.push(item)
    scheduleReminders()
  })
  return scheduleReminders()
}

// --- Keuangan ---

export const openWallets = computed(() => state.wallets.filter((wallet) => !wallet.archived))
export const trading = computed(() => openWallets.value.find(({ kind }) => kind === 'trading'))
const needsRate = computed(() => !!trading.value && state.currency !== 'IDR')
/** Rupiah untuk 1 USD: isian pengguna lebih dulu, lalu hasil unduhan. 0 jika belum ada. */
export const rate = computed(() => state.settings.rate || online.value.rate?.value || 0)
export const saldo = computed(() => balances(state))
export const total = computed(() => wealth(state, rate.value))

/** Dipakai dompet, target, utang, kategori uang, dan kategori habit: mengubah yang ada atau menambah baru. */
export function saveItem(list, { id, ...item }) {
  const saved = state[list].find((entry) => entry.id === id)
  if (saved) Object.assign(saved, item)
  else state[list].push({ id: newId(), ...item })
  if (list === 'debts') scheduleReminders().catch(() => {})
  return (saved ?? state[list].at(-1)).id
}

/** Dompet baru. Saldo awal Trading sudah memuat PnL hari ini yang terlanjur dicatat. */
export function addWallet({ name, kind, start, target, due }) {
  const day = dayKey(now.value)
  const id = saveItem('wallets', { name, kind, start, created: day, archived: false, ...(kind === 'trading' && { counted: Object.entries(state.pnl).reduce((sum, [key, entry]) => (key >= day ? sum + entry.amount : sum), 0) }), ...(kind === 'goal' && { target, due }) })
  return id
}

/** Menyesuaikan saldo dengan uang yang benar-benar ada. Selisihnya tercatat, tetapi bukan pemasukan atau pengeluaran. */
export function correctBalance(id, value) {
  const amount = Math.round((value - saldo.value[id]) * 100) / 100
  if (amount) saveTx({ type: 'adjust', date: dayKey(now.value), amount, wallet: id, note: 'Penyesuaian saldo' })
}

const walletUsed = (id) => Object.values(state.tx).some((item) => item.wallet === id || item.to === id)
/** Dompet yang pernah dipakai disimpan sebagai arsip supaya riwayatnya tetap terbaca. */
export function removeWallet(id) {
  const index = state.wallets.findIndex((wallet) => wallet.id === id)
  const wallet = state.wallets[index]
  if (walletUsed(id)) wallet.archived = true
  else state.wallets.splice(index, 1)
  offerUndo(`${wallet.kind === 'goal' ? 'Target' : 'Dompet'} dihapus.`, () => {
    if (state.wallets.includes(wallet)) wallet.archived = false
    else state.wallets.splice(index, 0, wallet)
  })
}

/** Menyimpan transaksi. Pesan muncul jika batas belanja kategorinya hampir atau sudah terlewati. */
export function saveTx({ id = newId(), ...item }) {
  state.tx[id] = { note: '', at: state.tx[id]?.at ?? Date.now(), ...item }
  changed()
  const category = item.type === 'out' && state.moneyCats.find((entry) => entry.id === item.category)
  if (!category?.limit || item.date.slice(0, 7) !== dayKey(now.value).slice(0, 7)) return
  const { level, left } = limitState(flow(state.tx, item.date.slice(0, 7)).byCategory[category.id], category.limit)
  if (level !== 'ok') offerUndo(level === 'over' ? `Batas ${category.name} terlewati ${rupiah(-left)}.` : `Sisa batas ${category.name} tinggal ${rupiah(left)}.`)
}

export function removeTx(id) {
  const item = state.tx[id]
  const update = () => {
    changed()
    if (item.debt) scheduleReminders().catch(() => {})
  }
  delete state.tx[id]
  update()
  offerUndo('Catatan dihapus.', () => {
    state.tx[id] = item
    update()
  })
}

/** Utang (owe) menambah uang di dompet, piutang (lend) menguranginya. Pembayaran berlaku sebaliknya. */
export function saveDebt(form, wallet) {
  const isNew = !form.id
  const id = saveItem('debts', form)
  if (isNew && wallet) saveTx({ type: 'debt', date: form.date, amount: form.amount, wallet, debt: id, dir: form.kind === 'owe' ? 1 : -1, pay: false, note: form.person })
  return id
}
export function payDebt(debt, { amount, wallet, date }) {
  saveTx({ type: 'debt', date, amount, wallet, debt: debt.id, dir: debt.kind === 'owe' ? -1 : 1, pay: true, note: debt.person })
  scheduleReminders().catch(() => {})
}
export function removeDebt(id) {
  const index = state.debts.findIndex((debt) => debt.id === id)
  const [debt] = state.debts.splice(index, 1)
  const linked = Object.entries(state.tx).filter(([, item]) => item.debt === id)
  for (const [key] of linked) delete state.tx[key]
  offerUndo('Utang piutang dihapus.', () => {
    state.debts.splice(index, 0, debt)
    for (const [key, item] of linked) state.tx[key] = item
    scheduleReminders().catch(() => {})
  })
  scheduleReminders().catch(() => {})
}
export const debtOf = (debt) => debtState(debt, state.tx)

// --- Al-Qur'an, dzikir, dan jurnal ---

export const khatam = computed(() => state.khatams.find(({ end }) => !end))
export function startKhatam(due, from) {
  state.khatams.push({ id: newId(), start: dayKey(now.value), due, from, log: {}, end: null })
}
/** Mencatat halaman terakhir yang dibaca hari ini. Halaman 604 menyelesaikan khatam. */
export function readTo(page) {
  const current = khatam.value
  const day = dayKey(now.value)
  const before = current.log[day]
  current.log[day] = page
  if (page >= 604) current.end = day
  offerUndo(page >= 604 ? 'Alhamdulillah, khatam.' : `Khatam dicatat sampai halaman ${page}.`, () => {
    if (before === undefined) delete current.log[day]
    else current.log[day] = before
    current.end = null
  })
}
export function removeKhatam(id) {
  const index = state.khatams.findIndex((item) => item.id === id)
  const [item] = state.khatams.splice(index, 1)
  offerUndo('Target khatam dihapus.', () => state.khatams.splice(index, 0, item))
}

export function saveMark(surah, ayat, note = '') {
  const id = `${surah}:${ayat}`
  const saved = state.marks.find((item) => item.id === id)
  if (saved) saved.note = note.trim()
  else state.marks.unshift({ id, surah, ayat, date: dayKey(now.value), note: note.trim() })
}
export function removeMark(id) {
  const index = state.marks.findIndex((item) => item.id === id)
  const [item] = state.marks.splice(index, 1)
  offerUndo('Ayat dihapus dari simpanan.', () => state.marks.splice(index, 0, item))
}

/** Hitungan dzikir kembali kosong setiap hari. */
export const dzikirCounts = computed(() => (state.settings.dzikir.day === dayKey(now.value) ? state.settings.dzikir.counts : {}))
export function countDzikir(id, value) {
  state.settings.dzikir = { day: dayKey(now.value), counts: { ...dzikirCounts.value, [id]: value } }
}
/** Mencentang habit yang namanya sama, misalnya Dzikir pagi, setelah semua bacaannya selesai. */
export function finishHabit(title) {
  const day = dayKey(now.value)
  const habit = active.value.find((item) => item.title.trim().toLowerCase() === title.toLowerCase() && isPlanned(item, now.value) && !state.log[day]?.includes(item.id))
  if (!habit) return
  toggle(habit.id, day)
  offerUndo(`Habit ${habit.title} dicentang.`, () => state.log[day]?.includes(habit.id) && toggle(habit.id, day))
}

export function saveJournal(key, mood, text) {
  state.journal[key] = { mood, text: text.trim() }
  changed()
}
export function removeJournal(key) {
  const entry = state.journal[key]
  delete state.journal[key]
  changed()
  offerUndo('Jurnal dihapus.', () => {
    state.journal[key] ??= entry
    changed()
  })
}

// --- Cadangan ---

export const snapshot = () => JSON.parse(JSON.stringify(Object.fromEntries(DATA.map((key) => [key, toRaw(state)[key]]))))

/** Sidik data yang pendek, untuk tahu apakah ada perubahan sejak cadangan terakhir. */
function mark() {
  let hash = 0
  for (const char of JSON.stringify(snapshot())) hash = (hash * 31 + char.codePointAt(0)) | 0
  return String(hash)
}

export function markBackedUp() {
  Object.assign(state.settings, { lastBackup: now.value.toISOString(), backupMark: mark(), snoozeUntil: '' })
  unsaved.value = false
}

/** Sudah 14 hari sejak cadangan terakhir (atau sejak mulai dipakai) dan ada data baru. */
export const backupDue = computed(() => {
  const { lastBackup, snoozeUntil } = state.settings
  const since = lastBackup ? dayKey(new Date(lastBackup)) : state.habits.reduce((early, habit) => (habit.created < early ? habit.created : early), dayKey(now.value))
  const hasData = Object.values(state.log).some((ids) => ids.length) || state.agenda.length > 0 || state.wallets.length > 0 || state.marks.length > 0 || Object.keys(state.journal).length > 0 || Object.keys(state.pnl).length > 0
  return dayKey(addDays(fromKey(since), 14)) <= dayKey(now.value) && dayKey(now.value) >= snoozeUntil && hasData && unsaved.value
})
export const snoozeBackup = () => (state.settings.snoozeUntil = dayKey(addDays(now.value, 7)))

/** Memulihkan isi file. Salinan data lama disimpan lebih dulu supaya bisa dibatalkan. */
export async function restore(file, replace) {
  const next = replace ? file : mergeBackup(snapshot(), file)
  await Preferences.set({ key: UNDO_KEY, value: JSON.stringify(snapshot()) })
  canUndoRestore.value = true
  toast.value = null
  assign(next)
  changed()
  state.settings.onboarded = true
  return scheduleReminders()
}

export async function undoRestore() {
  const { value } = await Preferences.get({ key: UNDO_KEY })
  assign(JSON.parse(value))
  changed()
  await Preferences.remove({ key: UNDO_KEY })
  canUndoRestore.value = false
  return scheduleReminders()
}

// --- Perubahan harian ---

export function toggle(id, key) {
  const habit = state.habits.find((item) => item.id === id)
  setCount(habit, state, key, state.log[key]?.includes(id) ? 0 : habit.target ?? 1)
  changed()
}

/** Menambah atau mengurangi hitungan satu habit. */
export function addCount(habit, key, value) {
  setCount(habit, state, key, value)
  changed()
}

export function setExcused(key, value) {
  if (value) state.excused[key] = true
  else delete state.excused[key]
  changed()
}

export function savePnl(key, amount, note) {
  state.pnl[key] = { amount, note: note.trim() }
  changed()
}

export function removePnl(key) {
  const entry = state.pnl[key]
  delete state.pnl[key]
  changed()
  offerUndo('Catatan PnL dihapus.', () => {
    state.pnl[key] ??= entry
    changed()
  })
}

export function addIdea(idea) {
  state.habits.push(create(idea))
}

export function saveHabit(form) {
  const habit = state.habits.find((item) => item.id === form.id)
  if (habit) Object.assign(habit, form)
  else {
    const { id, ...rest } = form
    state.habits.push(create(rest))
  }
  return scheduleReminders()
}

/** Diarsipkan, bukan dihapus, supaya rekap hari sebelumnya tetap benar. */
export function archiveHabit(id) {
  const habit = state.habits.find((item) => item.id === id)
  habit.archived = dayKey(now.value)
  offerUndo('Habit dihapus.', () => {
    habit.archived = null
    scheduleReminders()
  })
  return scheduleReminders()
}

let queue = Promise.resolve()
/** Berurutan, supaya dua perubahan yang berdekatan tidak membuat pengingat ganda. */
function scheduleReminders() {
  return (queue = queue.catch(() => {}).then(applyReminders))
}

export const allowed = ref(true) // izin notifikasi

/** Meminta izin jika belum pernah ditanya. */
export async function askPermission() {
  allowed.value = (await Reminder.allow()).allowed
  return allowed.value
}

const stamp = () => `${dayKey(now.value)} ${APP_VERSION}` // versi ikut dicatat supaya pembaruan langsung memasang ulang pengingat

/** Mengembalikan false jika izin notifikasi ditolak. */
async function applyReminders() {
  state.settings.remindedOn = stamp()
  const plan = buildReminders(state, online.value, now.value)
  await settle()
  await Reminder.schedule(plan)
  return plan.items.length ? askPermission() : true
}

let settled = ''
/** Memberi tahu Android habit mana yang hari ini tidak perlu diingatkan lagi. */
async function settle() {
  const next = settledToday(state, now.value)
  const mark = JSON.stringify(next)
  if (mark === settled) return
  settled = mark
  await Reminder.skip(next)
}

/** Mengambil tombol "Sudah" yang ditekan di notifikasi, lalu mencentang habitnya. */
export async function collectDone() {
  const { done } = await Reminder.takeDone()
  if (!done.length) return
  applyDone(state, done)
  changed()
  await flush()
}

/** Mengganti suara satu habit. Tanpa isi, hanya memasang ulang jadwal. */
export function setSound(id, sound) {
  if (id) state.settings.sounds.byId[id] = sound
  scheduleReminders().catch(() => {})
}

export function setSticky(value) {
  state.settings.sticky = value
  scheduleReminders().catch(() => {})
}

/** Rupiah tanpa tanda plus, misalnya Rp25.000 atau -Rp1.000. */
export const rupiah = (value) => `${value < 0 ? '-' : ''}Rp${Math.abs(Math.round(value)).toLocaleString('id-ID')}`
/** Saldo dompet dalam mata uangnya sendiri. */
export const walletMoney = (wallet, value) => (wallet.kind !== 'trading' || state.currency === 'IDR' ? rupiah(value) : `${value < 0 ? '-' : ''}${Math.abs(value).toLocaleString('id-ID', { minimumFractionDigits: 2, maximumFractionDigits: 2 })} ${state.currency}`)

export function money(value) {
  const digits = state.currency === 'IDR' ? 0 : 2
  const text = Math.abs(value).toLocaleString('id-ID', { minimumFractionDigits: digits, maximumFractionDigits: digits })
  return `${value < 0 ? '-' : value > 0 ? '+' : ''}${text}`
}
export const tone = (value) => (value > 0 ? 'up' : value < 0 ? 'down' : '')
