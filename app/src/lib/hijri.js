// Kalender Hijriah (Umm al-Qura) dihitung di HP, tanpa internet dan tanpa Vue.
// shift: koreksi hari dari pengguna, karena penetapan Kemenag bisa berbeda sehari.
import { addDays, dayKey, isoDay } from './logic.js'

export const HIJRI_MONTHS = ['Muharam', 'Safar', 'Rabiulawal', 'Rabiulakhir', 'Jumadilawal', 'Jumadilakhir', 'Rajab', 'Syakban', 'Ramadan', 'Syawal', 'Zulkaidah', 'Zulhijah']
const format = new Intl.DateTimeFormat('en-u-ca-islamic-umalqura-nu-latn', { day: 'numeric', month: 'numeric', year: 'numeric' })

const known = new Map() // hasil hitungan disimpan, karena satu kotak kalender memerlukannya beberapa kali

export function toHijri(date, shift = 0) {
  const day = addDays(date, shift)
  const key = day.getTime()
  if (!known.has(key)) {
    const parts = Object.fromEntries(format.formatToParts(day).map(({ type, value }) => [type, parseInt(value)]))
    if (known.size > 800) known.clear()
    known.set(key, { day: parts.day, month: parts.month, year: parts.year })
  }
  return known.get(key)
}
export const hijriText = (date, shift) => {
  const { day, month, year } = toHijri(date, shift)
  return `${day} ${HIJRI_MONTHS[month - 1]} ${year} H`
}

/** Tanggal Masehi dari hari pertama bulan Hijriah yang memuat tanggal ini. */
export const hijriMonthStart = (date, shift) => addDays(date, 1 - toHijri(date, shift).day)

/** Kotak kalender satu bulan Hijriah, mulai Senin. null = kotak kosong. */
export function hijriCells(start, shift) {
  const { month } = toHijri(start, shift)
  const days = []
  for (let day = start; toHijri(day, shift).month === month; day = addDays(day, 1)) days.push(day)
  return [...Array(isoDay(start) - 1).fill(null), ...days]
}

const EVENTS = {
  '1-1': 'Tahun Baru Hijriah', '1-9': 'Tasua', '1-10': 'Asyura', '3-12': 'Maulid Nabi Muhammad', '7-27': 'Isra Mikraj', '8-15': 'Nisfu Syakban',
  '9-1': 'Awal Ramadan', '9-17': 'Nuzululqur\'an', '10-1': 'Idulfitri', '12-9': 'Arafah', '12-10': 'Iduladha', '12-11': 'Hari Tasyrik', '12-12': 'Hari Tasyrik', '12-13': 'Hari Tasyrik',
}
export const hijriEvent = (date, shift) => {
  const { day, month } = toHijri(date, shift)
  return EVENTS[`${month}-${day}`] ?? null
}

/** Keterangan puasa untuk satu tanggal, atau null. */
export function fasting(date, shift) {
  const { day, month } = toHijri(date, shift)
  if ((month === 10 && day === 1) || (month === 12 && day >= 10 && day <= 13)) return { kind: 'forbidden', text: 'Hari dilarang berpuasa' }
  if (month === 9) return { kind: 'ramadan', text: 'Puasa Ramadan' }
  const names = []
  if (month === 12 && day === 9) names.push('Arafah')
  if (month === 1 && day === 9) names.push('Tasua')
  if (month === 1 && day === 10) names.push('Asyura')
  if (day >= 13 && day <= 15) names.push('Ayyamul Bidh')
  if ([1, 4].includes(isoDay(date))) names.push(isoDay(date) === 1 ? 'Senin' : 'Kamis')
  return names.length ? { kind: 'sunnah', text: `Puasa sunah: ${names.join(', ')}` } : null
}

/** Hari libur bertanggal tetap, dipakai saat data resmi belum diunduh. */
const FIXED = { '01-01': 'Tahun Baru Masehi', '05-01': 'Hari Buruh Internasional', '06-01': 'Hari Lahir Pancasila', '08-17': 'Hari Kemerdekaan RI', '12-25': 'Hari Raya Natal' }
export const fixedHoliday = (date) => FIXED[dayKey(date).slice(5)] ?? null
