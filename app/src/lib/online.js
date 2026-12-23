// Data dari internet: diunduh otomatis saat tersambung, lalu disimpan supaya tetap bisa dipakai tanpa internet.
// Yang dikirim hanya kode kota, bulan, dan tahun. Data pribadi tidak pernah dikirim.
import { addDays, dayKey } from './logic.js'

const MYQURAN = 'https://api.myquran.com/v2'
const HOLIDAYS = 'https://tanggalmerah.upset.dev/api/holidays'
export const TIMES = ['imsak', 'subuh', 'terbit', 'dhuha', 'dzuhur', 'ashar', 'maghrib', 'isya']

/** Rupiah untuk 1 USD, dari data bank sentral. */
export async function fetchRate(fetcher = fetch) {
  const { rates, date } = await getJson('https://api.frankfurter.dev/v1/latest?base=USD&symbols=IDR', fetcher)
  if (!(rates?.IDR > 1000)) throw new Error('Kurs kosong')
  return { value: Math.round(rates.IDR), date: isDay(date) ? date : '' }
}

export const emptyCache = () => ({ city: null, schedule: {}, holidays: {}, updated: null })

const isDay = (key) => /^\d{4}-\d\d-\d\d$/.test(key)
const isTime = (time) => /^([01]\d|2[0-3]):[0-5]\d$/.test(time)

async function getJson(url, fetcher) {
  const response = await fetcher(url, { signal: AbortSignal.timeout(15000) })
  if (!response.ok) throw new Error(`${response.status} ${url}`)
  return response.json()
}

/** Semua kota di Indonesia. Pencarian dilakukan di HP. */
export async function fetchCities(fetcher = fetch) {
  const { data } = await getJson(`${MYQURAN}/sholat/kota/semua`, fetcher)
  return data.map(({ id, lokasi }) => ({ id: String(id), name: String(lokasi) }))
}

/** Jadwal Kemenag satu bulan: { '2026-12-14': { subuh: '04:10', ... } }. Baris yang tidak lengkap dibuang. */
export async function fetchSchedule(city, year, month, fetcher = fetch) {
  const { data } = await getJson(`${MYQURAN}/sholat/jadwal/${encodeURIComponent(city)}/${year}/${month}`, fetcher)
  const days = {}
  for (const row of data?.jadwal ?? []) {
    if (isDay(row.date) && TIMES.every((name) => isTime(row[name]))) days[row.date] = Object.fromEntries(TIMES.map((name) => [name, row[name]]))
  }
  if (!Object.keys(days).length) throw new Error('Jadwal kosong')
  return days
}

/** Hari libur nasional dan cuti bersama: { '2026-12-25': { name, leave } }. */
export async function fetchHolidays(year, fetcher = fetch) {
  const { data } = await getJson(`${HOLIDAYS}?year=${year}`, fetcher)
  const days = {}
  for (const { date, name, type } of data ?? []) if (isDay(date) && name) days[date] = { name: String(name), leave: type === 'leave' }
  return days
}

/**
 * Melengkapi simpanan: jadwal bulan ini dan 2 bulan berikutnya, serta hari libur.
 * Bagian yang gagal dilewati dan data lama tetap dipakai. force mengunduh ulang jadwal dan hari libur.
 */
export async function refreshCache(cache, today, { force = false, rate = false, fetcher = fetch } = {}) {
  const next = structuredClone(cache)
  delete next.verses // sebelum versi 4.1 ayat harian diunduh
  const failed = []
  const attempt = (name, task) => task().catch(() => { if (!failed.includes(name)) failed.push(name) })
  const jobs = []
  if (cache.city) {
    for (let step = 0; step < 3; step++) {
      const month = new Date(today.getFullYear(), today.getMonth() + step, 1)
      if (force || !next.schedule[dayKey(month)]) jobs.push(attempt('jadwal salat', async () => Object.assign(next.schedule, await fetchSchedule(cache.city.id, month.getFullYear(), month.getMonth() + 1, fetcher))))
    }
  }
  for (const year of [today.getFullYear(), today.getFullYear() + 1]) {
    // Tahun yang masih kosong dicoba lagi, karena libur resmi diumumkan menjelang akhir tahun.
    if (force || !Object.keys(next.holidays[year] ?? {}).length) jobs.push(attempt('hari libur', async () => {
      const days = await fetchHolidays(year, fetcher)
      if (Object.keys(days).length) next.holidays[year] = days
    }))
  }
  if (rate && (force || next.rate?.day !== dayKey(today))) jobs.push(attempt('kurs', async () => (next.rate = { ...(await fetchRate(fetcher)), day: dayKey(today) })))
  await Promise.all(jobs)
  const oldest = dayKey(new Date(today.getFullYear(), today.getMonth() - 1, 1))
  for (const key of Object.keys(next.schedule)) if (key < oldest) delete next.schedule[key]
  return { cache: next, failed }
}

/** Salat berikutnya menurut jadwal tersimpan: { id, time, at, minutes }, atau null. */
export function nextSalat(schedule, now) {
  for (const day of [now, addDays(now, 1)]) {
    for (const id of ['subuh', 'dzuhur', 'ashar', 'maghrib', 'isya']) {
      const time = schedule[dayKey(day)]?.[id]
      if (!time) continue
      const at = new Date(`${dayKey(day)}T${time}`)
      if (at > now) return { id, time, at, minutes: Math.ceil((at - now) / 60000) }
    }
  }
  return null
}

/** Waktu salat yang akan datang untuk pengingat, paling banyak 30 hari. */
export function upcomingSalat(schedule, now, days = 30) {
  const limit = dayKey(addDays(now, days))
  return Object.keys(schedule).filter((key) => key >= dayKey(now) && key < limit).sort()
    .flatMap((key) => ['subuh', 'dzuhur', 'ashar', 'maghrib', 'isya'].map((id) => ({ id, at: new Date(`${key}T${schedule[key][id]}`) }))).filter(({ at }) => at > now)
}
/** 'KOTA BANDUNG' menjadi 'Kota Bandung'. */
export const cityName = ({ name }) => name.toLowerCase().replace(/(^|[\s.(-])\p{L}/gu, (text) => text.toUpperCase())

export const lastScheduled = (schedule) => Object.keys(schedule).sort().at(-1) ?? null
