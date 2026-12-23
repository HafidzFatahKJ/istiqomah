import assert from 'node:assert/strict'
import test from 'node:test'
import { applyDone, buildReminders, settledToday } from '../src/lib/reminders.js'

const days = [1, 2, 3, 4, 5, 6, 7]
const habit = (id, group, time = '') => ({ id, title: id, group, days, time, archived: null, created: '2026-01-01' })
const now = new Date(2026, 11, 14, 12)
const data = (settings = {}) => ({
  habits: [habit('subuh', 'salat', '04:30'), habit('ashar', 'salat'), habit('lari', 'sehat', '06:00'), habit('baca', 'ibadah')],
  agenda: [{ id: 'a', date: '2026-12-20', title: 'Kajian', time: '05:00' }, { id: 'b', date: '2026-12-01', title: 'Lewat', time: '05:00' }],
  log: {}, excused: {}, settings: { autoSalat: false, sticky: true, sounds: { byId: {}, files: [] }, ...settings },
})
const times = { subuh: '04:05', dzuhur: '11:48', ashar: '15:14', maghrib: '18:07', isya: '19:19' }
const online = { city: { name: 'KOTA BANDUNG' }, schedule: { '2026-12-14': times, '2026-12-15': times } }

test('salat memakai adzan, habit dan agenda memakai lonceng', () => {
  const { items, keep } = buildReminders(data(), online, now)
  assert.deepEqual(items.map(({ id, sound }) => [id, sound]), [['subuh', 'adzan'], ['lari', 'lonceng'], ['agenda-a', 'lonceng']])
  assert.deepEqual(items[0].days, ['1', '2', '3', '4', '5', '6', '7'])
  assert.ok(keep.includes('agenda-b') && keep.includes('baca'))
})

test('jadwal otomatis menggantikan jam manual dan hanya berisi waktu yang belum lewat', () => {
  const { items } = buildReminders(data({ autoSalat: true }), online, now)
  assert.deepEqual(items.filter((item) => item.at && !item.id.startsWith('agenda')).map(({ id, body }) => [id, body]), [['ashar', 'Pukul 15.14, Kota Bandung'], ['subuh', 'Pukul 04.05, Kota Bandung'], ['ashar', 'Pukul 15.14, Kota Bandung']])
  assert.equal(items.filter((item) => item.days).length, 1)
})

test('suara bisa dipilih satu per satu, dan file yang hilang kembali ke lonceng', () => {
  const sounds = { byId: { subuh: 'file:1.mp3', lari: 'senyap', agenda: 'file:hilang.mp3' }, files: [{ id: 'file:1.mp3', name: 'Adzan Makkah' }] }
  assert.deepEqual(buildReminders(data({ sounds }), online, now).items.map((item) => item.soundName), ['Adzan Makkah', 'Tanpa suara', 'Lonceng'])
})

test('yang selesai atau berhalangan tidak diingatkan, dan tombol Sudah mencentang sekali', () => {
  const state = data()
  state.excused['2026-12-14'] = true
  applyDone(state, [{ id: 'lari', day: '2026-12-14' }, { id: 'lari', day: '2026-12-14' }, { id: 'agenda-a', day: '2026-12-14' }])
  assert.deepEqual(state.log, { '2026-12-14': ['lari'] })
  assert.deepEqual(settledToday(state, now), { day: '2026-12-14', ids: ['subuh', 'ashar', 'lari', 'baca'] })
})

test('utang yang belum lunas diingatkan jam 09.00 pada jatuh temponya', () => {
  const settings = { autoSalat: false, sticky: true, sounds: { byId: {}, files: [] } }
  const debt = (id, due) => ({ id, person: 'Ali', kind: 'owe', amount: 100, due })
  const data = { habits: [], agenda: [], settings, debts: [debt('a', '2026-12-20'), debt('lunas', '2026-12-20'), debt('lewat', '2026-12-01'), debt('tanpa', '')], tx: { t: { type: 'debt', debt: 'lunas', pay: true, amount: 100 } } }
  const { items, keep } = buildReminders(data, { city: null, schedule: {} }, new Date(2026, 11, 14, 8))
  assert.deepEqual(items.map(({ id, at }) => [id, at]), [['utang-a', new Date(2026, 11, 20, 9).getTime()]])
  assert.ok(!keep.includes('utang-lunas'))
})
