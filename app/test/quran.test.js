import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import test from 'node:test'
import { mergeBackup } from '../src/lib/backup.js'
import { dailyVerse, findSurah, juzOf, juzStart, khatamDue, khatamState, nextVerse, verseAt, verseName } from '../src/lib/quran.js'
import { compassName, distanceTo, qiblaAngle, turnTo } from '../src/lib/qibla.js'
import { JUZ, SURAHS } from '../src/lib/quran-index.js'

const read = (path) => JSON.parse(readFileSync(new URL(`../public/${path}`, import.meta.url), 'utf8'))

test('114 surah, 6.236 ayat, semuanya berisi', () => {
  assert.equal(SURAHS.length, 114)
  let total = 0
  SURAHS.forEach(([, , , count, , page], index) => {
    const verses = read(`quran/surah/${index + 1}.json`)
    assert.equal(verses.length, count)
    assert.equal(verses[0][3], page)
    assert.ok(verses.every(([arab, latin, arti, at]) => /[\u0621-\u064a]/.test(arab) && latin && arti && at >= 1 && at <= 604))
    total += count
  })
  assert.equal(total, 6236)
  // Kode ini hanya bermakna di huruf milik Kemenag. Di huruf lain tampil sebagai huruf tambahan.
  for (let surah = 1; surah <= 114; surah++) assert.ok(!/[\u06d4\u06d5]| [\u06d6-\u06dc]/.test(read(`quran/surah/${surah}.json`).map(([arab]) => arab).join("")))
})

test('604 halaman mushaf: baris lengkap, ayat berurutan, huruf tidak ada yang hilang', () => {
  let last = [1, 0]
  const heads = []
  let basmala = 0
  for (let page = 1; page <= 604; page++) {
    const lines = read(`quran/page/${page}.json`)
    assert.equal(lines.length, page < 3 ? 8 : 15)
    const codes = []
    for (const line of lines) {
      assert.ok(line.length)
      for (const part of line) {
        if (part[0] === 'h') { heads.push(part[1]); continue }
        if (part[0] === 'b') { basmala++; continue }
        const [surah, ayat, code] = part
        if (surah !== last[0] || ayat !== last[1]) {
          assert.deepEqual([surah, ayat], nextVerse(...last) ?? null)
          if (ayat === 1) assert.equal(heads.at(-1), surah)
          last = [surah, ayat]
        }
        codes.push(...[...code.replaceAll(' ', '')].map((char) => char.codePointAt(0)))
      }
    }
    assert.equal(codes[0], 0xfb51)
    assert.ok(codes.filter((code, index) => index && code !== codes[index - 1] + 1).length <= 2, `halaman ${page}`)
  }
  assert.deepEqual(last, [114, 6])
  assert.deepEqual(heads, SURAHS.map((_, index) => index + 1))
  assert.equal(basmala, 112)
})

test('ayat harian tetap sehari dan tidak berulang', () => {
  assert.deepEqual(dailyVerse(new Date(2026, 11, 14, 0, 1)), dailyVerse(new Date(2026, 11, 14, 23, 59)))
  const seen = new Set()
  for (let day = 0; day < 6236; day++) seen.add(dailyVerse(new Date(2026, 11, 14 + day)).join(':'))
  assert.equal(seen.size, 6236)
  assert.deepEqual([verseAt(0), verseAt(7), verseAt(6235)], [[1, 1], [2, 1], [114, 6]])
  assert.equal(nextVerse(114, 6), null)
})

test('cari surah dan juz', () => {
  const ids = (query) => findSurah(query).map(({ surah, ayat }) => [surah, ayat])
  assert.equal(ids('').length, 114)
  assert.deepEqual(ids('2:255'), [[2, 255]])
  assert.deepEqual(ids('36'), [[36, 0]])
  assert.deepEqual(ids('al kahfi'), [[18, 0]])
  assert.deepEqual(ids('al baqoroh 5'), [[2, 5]])
  assert.deepEqual(ids('yasin'), [[36, 0]])
  assert.deepEqual(ids('an nas')[0], [114, 0])
  assert.ok(ids('baqarah 255').some(([s, a]) => s === 2 && a === 255))
  assert.deepEqual(ids('2:999'), [])
  assert.equal(verseName(112, 1), 'QS Al-Ikhlas: 1')
  assert.deepEqual(JUZ.map((_, index) => juzOf(...juzStart(index + 1))), JUZ.map((_, index) => index + 1))
  assert.equal(juzOf(2, 141), 1)
})

test('khatam: target harian, tertinggal, dan selesai', () => {
  const khatam = { start: '2026-12-01', due: khatamDue('2026-12-01', 30), from: 0, log: {} }
  assert.equal(khatam.due, '2026-12-30')
  assert.deepEqual(khatamState(khatam, '2026-12-01'), { page: 0, goal: 21, todo: 21, read: 0, left: 30, late: false, done: false, percent: 0 })
  khatam.log['2026-12-01'] = 10
  assert.equal(khatamState(khatam, '2026-12-01').todo, 11)
  const second = khatamState(khatam, '2026-12-02')
  assert.equal(second.goal, 10 + Math.ceil(594 / 29))
  khatam.log['2026-12-30'] = 604
  assert.equal(khatamState(khatam, '2026-12-30').done, true)
  assert.equal(khatamState({ ...khatam, log: {} }, '2027-01-05').late, true)
})

test('dzikir lengkap: teks, arti, sumber, dan hitungan', () => {
  const all = read('dzikir.json')
  assert.deepEqual(Object.keys(all), ['pagi', 'petang', 'salat'])
  for (const item of Object.values(all).flat()) assert.ok(item.title && item.arab && item.latin && item.arti && item.source && item.count >= 1 && item.count <= 100)
})

test('gabung cadangan: hanya satu target khatam yang berjalan', () => {
  const base = { habits: [], log: {}, counts: {}, excused: {}, pnl: {}, currency: 'USD', agenda: [], categories: [], wallets: [], tx: {}, moneyCats: [], debts: [], journal: {}, marks: [], khatams: [] }
  const run = (id) => ({ id, start: '2026-12-01', due: '2026-12-30', from: 0, log: { '2026-12-03': 9 }, end: null })
  const merged = mergeBackup({ ...base, khatams: [run('a')] }, { ...base, khatams: [run('a'), run('b')] })
  assert.deepEqual(merged.khatams.map(({ id, end }) => [id, end]), [['a', null], ['b', '2026-12-03']])
  assert.equal(mergeBackup({ ...base, khatams: [] }, { ...base, khatams: undefined, marks: undefined, journal: undefined }).khatams.length, 0)
})

test('arah kiblat', () => {
  // Jakarta sekitar 295 derajat, dan 7.900 km dari Makkah.
  assert.ok(Math.abs(qiblaAngle(-6.2, 106.82) - 295.15) < 0.3)
  assert.ok(Math.abs(distanceTo(-6.2, 106.82) - 7920) < 40)
  assert.ok(Math.abs(qiblaAngle(51.5, -0.12) - 119) < 0.5) // London
  assert.equal(compassName(295), 'barat laut')
  assert.equal(compassName(359), 'utara')
  assert.equal(turnTo(350, 10), 20)
  assert.equal(turnTo(10, 350), -20)
})
