import assert from 'node:assert/strict'
import test from 'node:test'
import { habitCount, setCount, addDays, dayKey, dayRate, monthCells, monthCount, monthSummary, pnlSummary, streak } from '../src/lib/logic.js'

const today = new Date(2026, 11, 14) // Senin
const every = [1, 2, 3, 4, 5, 6, 7]
const subuh = { id: 'subuh', group: 'salat', days: every, created: '2026-12-01', archived: null }
const walk = { id: 'jalan', group: 'sehat', days: [1, 2, 3, 4, 5], created: '2026-12-01', archived: null }

test('streak melewati hari libur dan hari ini yang belum dicentang', () => {
  const log = { '2026-12-11': ['jalan'], '2026-12-10': ['jalan'], '2026-12-08': ['jalan'] }
  assert.equal(streak(walk, { log, excused: {} }, today), 2)
})

test('udzur tidak memutus streak salat, tetapi tidak berlaku untuk habit sehat', () => {
  const log = { '2026-12-13': ['subuh', 'jalan'], '2026-12-10': ['subuh', 'jalan'] }
  const excused = { '2026-12-11': true, '2026-12-12': true }
  assert.equal(streak(subuh, { log, excused }, today), 2)
  assert.equal(streak(walk, { log, excused }, today), 1)
  assert.equal(dayRate({ habits: [subuh], log, excused }, new Date(2026, 11, 11)), null)
})

test('habit yang dihapus tidak mengubah hari sebelumnya', () => {
  const data = { habits: [{ ...subuh, archived: '2026-12-10' }], log: {}, excused: {} }
  assert.equal(dayRate(data, new Date(2026, 11, 9)), 0)
  assert.equal(dayRate(data, new Date(2026, 11, 10)), null)
})

test('rekap bulan hanya sampai hari ini', () => {
  const log = { '2026-12-01': ['subuh'], '2026-12-02': ['subuh'] }
  assert.deepEqual(monthCount(subuh, { log, excused: { '2026-12-03': true } }, new Date(2026, 11, 1), today), { done: 2, due: 13 })
})

test('ringkasan bulan mengabaikan udzur dan hari yang belum tiba', () => {
  const data = { habits: [subuh], log: { '2026-12-01': ['subuh'], '2026-12-02': ['subuh'] }, excused: { '2026-12-03': true } }
  assert.deepEqual(monthSummary(data, new Date(2026, 11, 1), new Date(2026, 11, 5)), { average: 0.5, perfect: 2 })
  assert.deepEqual(monthSummary(data, new Date(2026, 10, 1), today), { average: null, perfect: 0 })
})

test('ringkasan PnL', () => {
  const pnl = { '2026-12-01': { amount: 0.1 }, '2026-12-02': { amount: 0.2 }, '2026-12-03': { amount: -5 }, '2026-11-30': { amount: 99 } }
  assert.deepEqual(pnlSummary(pnl, '2026-12'), { total: -4.7, up: 2, down: 1 })
})

test('kalender mulai Senin', () => {
  const cells = monthCells(new Date(2026, 11, 1)) // Selasa
  assert.equal(cells[0], null)
  assert.equal(dayKey(cells[1]), '2026-12-01')
  assert.equal(dayKey(addDays(new Date(2026, 11, 31), 1)), '2027-01-01')
})

test('habit dengan jumlah selesai saat targetnya tercapai', () => {
  const habit = { id: 'air', target: 8 }
  const data = { log: {}, counts: {} }
  setCount(habit, data, 'd', 7)
  assert.deepEqual([data.log.d, habitCount(habit, data, 'd')], [[], 7])
  setCount(habit, data, 'd', 8)
  assert.deepEqual(data.log.d, ['air'])
  setCount(habit, data, 'd', 0)
  assert.deepEqual(data, { log: { d: [] }, counts: {} })
  setCount({ id: 'biasa' }, data, 'd', 1)
  assert.deepEqual(data, { log: { d: ['biasa'] }, counts: {} })
})
