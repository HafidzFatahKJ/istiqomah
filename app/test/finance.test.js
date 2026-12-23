import assert from 'node:assert/strict'
import test from 'node:test'
import { balances, byDay, debtState, flow, goalState, limitState, toRupiah, wealth, zakat } from '../src/lib/finance.js'

const data = () => ({
  currency: 'USD',
  wallets: [
    { id: 'tunai', kind: 'cash', start: 100000, created: '2026-12-10' },
    { id: 'kosong', kind: 'bank', start: 0, created: '2026-12-10' },
    { id: 'trading', kind: 'trading', start: 500, created: '2026-12-10', counted: 20 },
    { id: 'umrah', kind: 'goal', start: 0, target: 1000000, created: '2026-12-10' },
  ],
  pnl: { '2026-12-01': { amount: 999 }, '2026-12-10': { amount: 25 }, '2026-12-11': { amount: -7.25 } },
  tx: {
    a: { type: 'out', date: '2026-12-11', amount: 25000, wallet: 'tunai', category: 'makan', at: 1 },
    b: { type: 'in', date: '2026-12-12', amount: 300000, wallet: 'kosong', category: 'gaji', at: 2 },
    c: { type: 'move', date: '2026-12-12', amount: 10, wallet: 'trading', to: 'kosong', received: 183000, at: 3 },
    d: { type: 'move', date: '2026-12-13', amount: 50000, wallet: 'kosong', to: 'umrah', received: 50000, at: 4 },
    e: { type: 'debt', date: '2026-12-13', amount: 40000, wallet: 'tunai', dir: 1, debt: 'x', at: 5 },
    f: { type: 'debt', date: '2026-12-13', amount: 15000, wallet: 'tunai', dir: -1, debt: 'x', pay: true, at: 6 },
    g: { type: 'adjust', date: '2026-12-13', amount: -1000, wallet: 'tunai', at: 7 },
  },
})

test('saldo: PnL sebelum dompet Trading dibuat tidak dihitung, penarikan memakai rupiah yang diterima', () => {
  // 500 + (25 - 20) - 7,25 - 10
  assert.deepEqual(balances(data()), { tunai: 99000, kosong: 433000, trading: 487.75, umrah: 50000 })
})

test('total uang memakai kurs, dan ditandai jika kurs belum ada', () => {
  assert.deepEqual(wealth(data(), 18000), { total: 99000 + 433000 + 50000 + 8779500, partial: false })
  assert.deepEqual(wealth(data(), null), { total: 582000, partial: true })
  assert.equal(toRupiah(250, 'USC', 18000), 45000)
})

test('pindah dompet, penyesuaian, dan utang bukan pemasukan atau pengeluaran', () => {
  assert.deepEqual(flow(data().tx, '2026-12'), { in: 300000, out: 25000, byCategory: { makan: 25000, gaji: 300000 } })
  assert.equal(flow(data().tx, '2026-11').out, 0)
})

test('batas, utang, target, dan zakat', () => {
  assert.deepEqual([79, 80, 100, 101].map((spent) => limitState(spent, 100).level), ['ok', 'near', 'near', 'over'])
  assert.deepEqual(debtState({ id: 'x', amount: 40000 }, data().tx), { paid: 15000, left: 25000, part: 0.375 })
  assert.equal(goalState({ target: 1000000, due: '2027-02-12' }, 0, '2026-12-13').perMonth, 499017)
  assert.equal(goalState({ target: 100, due: '2026-12-01' }, 50, '2026-12-13').late, true)
  assert.deepEqual(zakat({ money: 200e6, receivable: 10e6, debts: 10e6, gold: 2e6 }), { net: 200e6, nisab: 170e6, due: 5e6, reached: true })
  assert.equal(zakat({ money: 100e6, gold: 2e6 }).due, 0)
  assert.equal(zakat({ money: 100e6, gold: 0 }).reached, false)
})

test('riwayat diurutkan dari yang terbaru per hari', () => {
  assert.deepEqual(byDay(data().tx, (item) => item.type !== 'debt').map(([day, items]) => [day, items.map(({ id }) => id).join('')]), [['2026-12-13', 'gd'], ['2026-12-12', 'cb'], ['2026-12-11', 'a']])
})
