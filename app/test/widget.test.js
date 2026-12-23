import assert from 'node:assert/strict'
import test from 'node:test'
import { widgetData } from '../src/lib/widget.js'

test('isi widget: salat berikutnya dan habit per hari', () => {
  const habit = (id, group, days) => ({ id, group, days, created: '2026-12-01', archived: null })
  const data = { habits: [habit('subuh', 'salat', [1, 2, 3, 4, 5, 6, 7]), habit('olahraga', 'sehat', [1])], log: { '2026-12-14': ['olahraga'] }, excused: { '2026-12-15': true } }
  const times = { subuh: '04:10', dzuhur: '11:45', ashar: '15:10', maghrib: '17:58', isya: '19:13' }
  const { salat, days } = widgetData(data, { '2026-12-14': times, '2026-12-15': times }, new Date(2026, 11, 14, 15, 10))
  assert.deepEqual(salat[0], [new Date(2026, 11, 14, 17, 58).getTime(), 'Maghrib 17:58'])
  assert.equal(salat.length, 7)
  assert.deepEqual([days['2026-12-14'], days['2026-12-15'], days['2026-12-16']], [[1, 2], [0, 0], [0, 1]])
})
