import assert from 'node:assert/strict'
import test from 'node:test'
import { fasting, hijriCells, hijriEvent, hijriMonthStart, hijriText, toHijri } from '../src/lib/hijri.js'
import { explainEvent, explainHoliday } from '../src/lib/explain.js'
import { dayKey } from '../src/lib/logic.js'
import { fetchRate, emptyCache, nextSalat, refreshCache, upcomingSalat } from '../src/lib/online.js'

const day = (key, time = '12:00') => new Date(`${key}T${time}`)
const row = (date) => ({ date, imsak: '04:00', subuh: '04:10', terbit: '05:30', dhuha: '05:58', dzuhur: '11:45', ashar: '15:10', maghrib: '17:58', isya: '19:13' })

/** Pengganti internet: menjawab seperti layanan aslinya. */
const fake = (log = [], broken = () => false) => async (url) => {
  log.push(url)
  if (broken(url)) throw new TypeError('Failed to fetch')
  const [, year, month] = /jadwal\/\w+\/(\d+)\/(\d+)/.exec(url) ?? []
  const data = month ? { jadwal: [1, 14, 15, 28].map((n) => row(`${year}-${month.padStart(2, '0')}-${String(n).padStart(2, '0')}`)).concat({ date: 'rusak' }) }
    : url.includes('holidays') ? [{ date: `${url.slice(-4)}-12-25`, name: 'Natal', type: 'holiday' }, { date: `${url.slice(-4)}-12-24`, name: 'Cuti Natal', type: 'leave' }]
    : []
  return { ok: true, json: async () => ({ data }) }
}

test('tanggal Hijriah dan koreksinya', () => {
  assert.equal(hijriText(day('2026-06-16')), '1 Muharam 1448 H')
  assert.equal(hijriText(day('2026-12-14')), '5 Rajab 1448 H')
  assert.equal(hijriText(day('2026-12-14'), -1), '4 Rajab 1448 H')
})

test('bulan Hijriah lengkap dan mulai tanggal 1', () => {
  let start = hijriMonthStart(day('2026-12-14'))
  for (let i = 0; i < 24; i++) {
    const days = hijriCells(start).filter(Boolean)
    assert.equal(toHijri(days[0]).day, 1)
    assert.ok([29, 30].includes(days.length))
    start = new Date(days.at(-1).getFullYear(), days.at(-1).getMonth(), days.at(-1).getDate() + 1)
  }
})

test('hari besar dan puasa', () => {
  assert.equal(hijriEvent(day('2026-05-27')), 'Iduladha')
  assert.equal(hijriEvent(day('2026-03-21'), -1), 'Idulfitri')
  assert.equal(fasting(day('2026-05-27')).kind, 'forbidden')
  assert.equal(fasting(day('2026-05-28')).kind, 'forbidden') // Kamis, tetapi Tasyrik
  assert.equal(fasting(day('2026-02-19')).kind, 'ramadan')
  assert.equal(fasting(day('2026-12-14')).text, 'Puasa sunah: Senin')
  assert.equal(fasting(day('2026-12-15')), null)
})

test('unduhan lengkap, lalu tidak mengulang yang sudah ada', async () => {
  const log = []
  const start = { ...emptyCache(), city: { id: '1301', name: 'KOTA JAKARTA' } }
  const { cache, failed } = await refreshCache(start, day('2026-12-14'), { fetcher: fake(log) })
  assert.deepEqual(failed, [])
  assert.equal(log.length, 3 + 2)
  assert.equal(cache.schedule['2027-02-28'].maghrib, '17:58')
  assert.equal(cache.schedule.rusak, undefined)
  assert.deepEqual(cache.holidays[2026]['2026-12-24'], { name: 'Cuti Natal', leave: true })
  log.length = 0
  await refreshCache(cache, day('2026-12-14'), { fetcher: fake(log) })
  assert.equal(log.length, 0)
})

test('tanpa internet data lama tetap utuh', async () => {
  const start = { ...emptyCache(), city: { id: '1301', name: 'x' }, schedule: { '2026-12-14': row('2026-12-14') } }
  const { cache, failed } = await refreshCache(start, day('2026-12-14'), { force: true, fetcher: fake([], () => true) })
  assert.deepEqual(failed.sort(), ['hari libur', 'jadwal salat'])
  assert.deepEqual(cache, start)
})

test('salat berikutnya dan pengingat', () => {
  const schedule = { '2026-12-14': row(), '2026-12-15': row(), '2027-02-01': row() }
  assert.deepEqual([nextSalat(schedule, day('2026-12-14', '15:30'))].map(({ id, minutes }) => [id, minutes]), [['maghrib', 148]])
  assert.equal(dayKey(nextSalat(schedule, day('2026-12-14', '20:00')).at), '2026-12-15')
  assert.equal(nextSalat(schedule, day('2026-12-16')), null)
  assert.equal(upcomingSalat(schedule, day('2026-12-14', '15:30')).length, 7)
})

test('setiap hari besar Islam punya penjelasan, dan libur dikenali', () => {
  for (let i = 0; i < 720; i++) {
    const event = hijriEvent(new Date(2026, 0, 1 + i))
    if (event) assert.ok(explainEvent(event), event)
  }
  assert.match(explainHoliday({ name: 'Hari Raya Idul Adha 1447 Hijriyah', leave: true }), /^Cuti bersama.*kurban/)
  assert.match(explainHoliday({ name: 'Tahun Baru Islam 1448 Hijriyah' }), /Muharam/)
  assert.equal(explainHoliday({ name: 'Lainnya' }), 'Hari libur nasional.')
})

test('kurs memakai tanggal dari sumbernya dan menolak jawaban kosong', async () => {
  const answer = (body) => async () => ({ ok: true, json: async () => body })
  assert.deepEqual(await fetchRate(answer({ date: '2026-12-11', rates: { IDR: 18391.4 } })), { value: 18391, date: '2026-12-11' })
  await assert.rejects(fetchRate(answer({ rates: {} })))
})
