// Perhitungan murni tanpa Vue, supaya mudah dites.

export function dayKey(date = new Date()) {
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`
}
export const fromKey = (key) => new Date(`${key}T00:00`)
export const addDays = (date, count) => new Date(date.getFullYear(), date.getMonth(), date.getDate() + count)
export const isoDay = (date) => date.getDay() || 7 // 1 = Senin

const formats = new Map()
/** Tanggal dalam bahasa Indonesia. Pembentuknya disimpan, karena membuatnya lambat di HP kecil. */
export function dateText(date, options) {
  const key = JSON.stringify(options)
  if (!formats.has(key)) formats.set(key, new Intl.DateTimeFormat('id-ID', options))
  return formats.get(key).format(date)
}

/** Apakah habit dijadwalkan pada tanggal ini. */
export const isPlanned = (habit, date, key = dayKey(date)) =>
  key >= habit.created && (!habit.archived || key < habit.archived) && habit.days.includes(isoDay(date))

/** Apakah habit ikut dihitung. Saat udzur, salat dan ibadah tidak dihitung sehingga streak tidak putus. */
const PAUSED = ['salat', 'ibadah']
export const isDue = (habit, date, excused, key = dayKey(date)) => isPlanned(habit, date, key) && (!PAUSED.includes(habit.group) || !excused[key])

/** Bagian habit yang selesai pada satu hari (0 sampai 1), atau null jika tidak ada yang dihitung. */
export function dayRate({ habits, log, excused }, date) {
  const due = habits.filter((habit) => isDue(habit, date, excused))
  if (!due.length) return null
  const done = log[dayKey(date)] ?? []
  return due.filter((habit) => done.includes(habit.id)).length / due.length
}

/** Hari libur dan udzur tidak memutus streak; hari ini yang belum dicentang juga belum. */
export function streak(habit, { log, excused }, today = new Date()) {
  let count = 0
  for (let day = today, key = dayKey(day); key >= habit.created; day = addDays(day, -1), key = dayKey(day)) {
    if (log[key]?.includes(habit.id)) count++
    else if (day !== today && isDue(habit, day, excused, key)) break
  }
  return count
}

/** Jumlah selesai dan jumlah seharusnya untuk satu habit dalam satu bulan, sampai hari ini. */
export function monthCount(habit, { log, excused }, month, today = new Date()) {
  let done = 0
  let due = 0
  for (let day = month; day.getMonth() === month.getMonth() && dayKey(day) <= dayKey(today); day = addDays(day, 1)) {
    const checked = !!log[dayKey(day)]?.includes(habit.id)
    if (checked) done++
    if (checked || isDue(habit, day, excused)) due++
  }
  return { done, due }
}

/** Ringkasan PnL untuk awalan tanggal, misalnya '2026-12'. */
export function pnlSummary(pnl, prefix) {
  const amounts = Object.entries(pnl).filter(([key]) => key.startsWith(prefix)).map(([, entry]) => entry.amount)
  return {
    total: Math.round(amounts.reduce((sum, amount) => sum + amount, 0) * 100) / 100,
    up: amounts.filter((amount) => amount > 0).length,
    down: amounts.filter((amount) => amount < 0).length,
  }
}

/** Kotak kalender satu bulan, mulai Senin. null = kotak kosong. */
export function monthCells(month) {
  const total = new Date(month.getFullYear(), month.getMonth() + 1, 0).getDate()
  return [...Array(isoDay(month) - 1).fill(null), ...Array.from({ length: total }, (_, index) => addDays(month, index))]
}

/**
 * Membaca angka PnL yang diketik, misalnya '7,25', '7.25', atau '1.250,50'. Hasilnya null jika tidak valid.
 * Pemisah terakhir yang diikuti 1 atau 2 angka dianggap desimal.
 */
export function parseAmount(text, currency) {
  const [, whole, mark, cents] = /^(.*?)(?:([.,])(\d{1,2}))?$/.exec(String(text).trim())
  const grouped = /^\d{1,3}([.,])\d{3}(?:\1\d{3})*$/.exec(whole)
  if (!/^\d+$/.test(whole) && (!grouped || grouped[1] === mark)) return null
  if (cents && currency === 'IDR') return null
  const value = Number(`${whole.replace(/[.,]/g, '')}.${cents ?? 0}`)
  return value <= 1e12 ? value : null
}

/** Langit pemandangan mengikuti jam HP. Hanya hiasan, bukan penanda waktu salat. */
export function skyAt(date) {
  const hour = date.getHours() + date.getMinutes() / 60
  return hour < 4 || hour >= 19 ? 'isya' : hour < 6 ? 'subuh' : hour < 15 ? 'dzuhur' : hour < 17.5 ? 'ashar' : 'maghrib'
}

/** Ringkasan satu bulan: rata-rata selesai (0 sampai 1) atau null, dan jumlah hari yang selesai semua. */
export function monthSummary(data, month, today = new Date()) {
  const rates = []
  for (let day = month; day.getMonth() === month.getMonth() && dayKey(day) <= dayKey(today); day = addDays(day, 1)) {
    const rate = dayRate(data, day)
    if (rate !== null) rates.push(rate)
  }
  return { average: rates.length ? rates.reduce((sum, rate) => sum + rate, 0) / rates.length : null, perfect: rates.filter((rate) => rate === 1).length }
}

/** Hitungan habit pada satu hari. Habit yang sudah selesai minimal sebesar targetnya. */
export function habitCount(habit, { log, counts }, key) {
  const count = counts[key]?.[habit.id] ?? 0
  return log[key]?.includes(habit.id) ? Math.max(count, habit.target ?? 1) : count
}

/** Mengubah hitungan habit, lalu menyesuaikan tanda selesainya. */
export function setCount(habit, { log, counts }, key, value) {
  const count = Math.max(0, value)
  if (habit.target > 1) {
    const day = { ...counts[key], [habit.id]: count }
    if (!count) delete day[habit.id]
    if (Object.keys(day).length) counts[key] = day
    else delete counts[key]
  }
  const rest = (log[key] ?? []).filter((id) => id !== habit.id)
  log[key] = count >= (habit.target ?? 1) ? [...rest, habit.id] : rest
}

/** Bagian di dalam menu Kalender. */
/** Suasana hati sebagai cuaca, dari berat sampai sangat baik. */
export const MOODS = [['Berat', 'hujan', 2], ['Kurang', 'awan', 3], ['Biasa', 'cerah', 1], ['Baik', 'surya', 5], ['Sangat baik', 'bintang', 7]]

export const CALENDAR_TABS = [['calendar', 'Kalender'], ['recap', 'Rekap habit']]
