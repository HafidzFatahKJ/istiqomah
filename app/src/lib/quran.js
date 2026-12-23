// Al-Qur'an: teks Kemenag per ayat dan tata letak mushaf Madinah ikut di dalam aplikasi.
// Font tiap halaman mushaf diunduh dari Quran Foundation karena tidak boleh disalin ke dalam aplikasi.
import { JUZ, SURAHS } from './quran-index.js'
import { addDays, dayKey, fromKey } from './logic.js'

export const PAGES = 604
export const VERSE_COUNT = 6236
const FONT_URL = (page) => `https://verses.quran.foundation/fonts/quran/hafs/v1/woff2/p${page}.woff2`
const FONTS = 'mushaf-madinah'
const TAFSIR = 'tafsir-kemenag'
export const ARABIC = (number) => String(number).replace(/\d/g, (digit) => '٠١٢٣٤٥٦٧٨٩'[digit])
export const surahName = (surah) => SURAHS[surah - 1][0]
export const verseName = (surah, ayat) => `QS ${surahName(surah)}: ${ayat}`

// --- Isi ---

const files = new Map()
/** Hanya beberapa berkas terakhir yang disimpan di memori. */
function file(path) {
  if (!files.has(path)) {
    const load = fetch(path).then((response) => {
      if (!response.ok) throw new Error(`${response.status} ${path}`)
      return response.json()
    })
    load.catch(() => files.delete(path))
    files.set(path, load)
    if (files.size > 6) files.delete(files.keys().next().value)
  }
  return files.get(path)
}
/** [[arab, latin, terjemah, halaman], ...] */
export const loadSurah = (surah) => file(`quran/surah/${surah}.json`)
/** Baris mushaf: [[surah, ayat, kode huruf, teks], ...], ['h', surah] untuk judul, atau ['b'] untuk basmalah. */
export const loadPage = (page) => file(`quran/page/${page}.json`)
export const loadDzikir = () => file('dzikir.json')

/** Ayat ke-n dari seluruh Al-Qur'an, mulai dari 0: [surah, ayat]. */
export function verseAt(index) {
  let surah = 0
  while (index >= SURAHS[surah][3]) index -= SURAHS[surah++][3]
  return [surah + 1, index + 1]
}
/** Ayat acak yang tetap sama sepanjang hari, dan tidak berulang sebelum semua ayat terpilih. */
export function dailyVerse(date) {
  const day = Math.floor(Date.UTC(date.getFullYear(), date.getMonth(), date.getDate()) / 864e5)
  return verseAt((day * 3877 + 1441) % VERSE_COUNT) // 3877 tidak punya faktor yang sama dengan 6236
}
export function nextVerse(surah, ayat) {
  if (ayat < SURAHS[surah - 1][3]) return [surah, ayat + 1]
  return surah < 114 ? [surah + 1, 1] : null
}
export const juzStart = (juz) => JUZ[juz - 1].split(':').map(Number)
export function juzOf(surah, ayat) {
  return JUZ.findLastIndex((key) => {
    const [s, a] = key.split(':').map(Number)
    return s < surah || (s === surah && a <= ayat)
  }) + 1
}

/** Menyamakan ejaan yang sering berbeda, misalnya Al Baqoroh, Al-Baqarah, dan albaqarah. */
const simple = (text) => text.toLowerCase().normalize('NFD').replace(/[^a-z0-9]/g, '').replace(/sh|sy|ts|th|dz|dh|zh/g, (pair) => ({ sh: 's', sy: 's', ts: 's', th: 't' })[pair] ?? 'z').replaceAll('q', 'k').replaceAll('o', 'a').replace(/([a-z])\1+/g, '$1')
/** Mencari surah dari nama, nomor, atau arti. '2:255' dan 'yasin 5' langsung menunjuk ayatnya. */
export function findSurah(query) {
  const all = SURAHS.map((item, index) => ({ surah: index + 1, ayat: 0, item }))
  const text = query.trim()
  if (!text) return all
  const [, name, verse] = /^(.*?)(?:[\s:]+(\d+))?$/.exec(text)
  const search = (value) => {
    const key = simple(value)
    return key ? all.filter(({ surah, item }) => String(surah) === key || (!/^\d+$/.test(key) && (simple(item[0]).includes(key) || (key.length > 4 && key.startsWith(simple(item[0]))) || simple(item[2]).includes(key)))).sort((a, b) => (simple(b.item[0]) === key) - (simple(a.item[0]) === key)) : []
  }
  const exact = verse ? search(name).filter(({ item }) => Number(verse) >= 1 && Number(verse) <= item[3]).map((found) => ({ ...found, ayat: Number(verse) })) : []
  return exact.length ? exact : search(text)
}

// --- Khatam: { start, due, from, log: { '2026-12-14': halaman terakhir } } ---

export function khatamState(khatam, today) {
  const days = Object.keys(khatam.log).filter((key) => key <= today).sort()
  const page = days.length ? khatam.log[days.at(-1)] : khatam.from
  const before = days.filter((key) => key < today)
  const base = before.length ? khatam.log[before.at(-1)] : khatam.from // halaman saat hari ini dimulai
  const left = Math.max(1, Math.round((fromKey(khatam.due) - fromKey(today)) / 864e5) + 1) // termasuk hari ini
  const goal = Math.min(PAGES, base + Math.ceil((PAGES - base) / left))
  return { page, goal, todo: Math.max(0, goal - page), read: Math.max(0, page - base), left, late: khatam.due < today && page < PAGES, done: page >= PAGES, percent: Math.round((page / PAGES) * 100) }
}
export const khatamDue = (today, length) => dayKey(addDays(fromKey(today), length - 1))

// --- Font mushaf dan tafsir ---

const store = (name) => (globalThis.caches ? caches.open(name) : Promise.reject(new Error('Penyimpanan tidak tersedia')))
async function keep(name, url) {
  const box = await store(name).catch(() => null)
  const saved = await box?.match(url)
  if (saved) return saved
  const response = await fetch(url, { signal: AbortSignal.timeout(20000) })
  if (!response.ok) throw new Error(`${response.status} ${url}`)
  await box?.put(url, response.clone()).catch(() => {}) // penyimpanan penuh: tetap bisa dibaca sekarang
  return response
}

const fonts = new Map()
/** Menyiapkan font satu halaman. Mengembalikan nama font, atau melempar jika belum terunduh dan tanpa internet. */
export function loadFont(page) {
  const family = `mushaf-${page}`
  if (!fonts.has(page)) {
    const job = keep(FONTS, FONT_URL(page)).then((response) => response.arrayBuffer()).then(async (data) => {
      const face = await new FontFace(family, data).load()
      document.fonts.add(face)
      return face
    })
    job.catch(() => fonts.delete(page))
    fonts.set(page, job)
    // Font halaman yang sudah jauh dilepas supaya memori tetap ringan.
    for (const old of [...fonts.keys()].slice(0, -4)) {
      fonts.get(old).then((face) => document.fonts.delete(face), () => {})
      fonts.delete(old)
    }
  }
  return fonts.get(page).then(() => family)
}
const savedPages = async () => new Set((await (await store(FONTS)).keys()).map(({ url }) => Number(/p(\d+)\.woff2$/.exec(url)?.[1])))
export const countFonts = async () => (await savedPages().catch(() => new Set())).size
/** Mengunduh semua halaman yang belum ada. progress dipanggil setiap halaman selesai. */
export async function downloadFonts(progress, signal) {
  const saved = await savedPages()
  const queue = Array.from({ length: PAGES }, (_, index) => index + 1).filter((page) => !saved.has(page))
  let done = saved.size
  await Promise.all([1, 2, 3, 4].map(async () => {
    while (queue.length && !signal.aborted) {
      await keep(FONTS, FONT_URL(queue.shift()))
      progress(++done)
    }
  }).map((job) => job.catch((error) => { queue.length = 0; throw error })))
}
export const removeFonts = () => caches.delete(FONTS)

/** Tafsir Kemenag satu ayat. Satu surah diunduh sekali lalu disimpan. */
export async function loadTafsir(surah, ayat) {
  const { data } = await (await keep(TAFSIR, `https://equran.id/api/v2/tafsir/${surah}`)).json()
  const text = data?.tafsir?.find((item) => item.ayat === ayat)?.teks
  if (!text) throw new Error('Tafsir kosong')
  return text.replace(/<[^>]+>/g, '').replace(/(\p{L})”(?=\p{L})/gu, '$1 - ').split(/\n+/).map((part) => part.trim()).filter(Boolean)
}
