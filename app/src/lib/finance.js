// Perhitungan keuangan tanpa Vue, supaya mudah dites. Semua dompet memakai rupiah, kecuali dompet Trading yang mengikuti mata uang PnL.

export const WALLET_KINDS = { cash: 'Tunai', bank: 'Bank', ewallet: 'Dompet digital', trading: 'Trading' }
export const MONEY_CATEGORIES = [
  ['makan', 'Makan dan minum', 'out', 'makan'], ['transport', 'Transportasi', 'out', 'jalan'], ['belanja', 'Belanja', 'out', 'tas'], ['tagihan', 'Tagihan dan pulsa', 'out', 'struk'],
  ['rumah', 'Rumah', 'out', 'rumah'], ['kesehatan', 'Kesehatan', 'out', 'hati'], ['pendidikan', 'Pendidikan', 'out', 'buku'], ['hiburan', 'Hiburan', 'out', 'bintang'],
  ['keluarga', 'Keluarga', 'out', 'pesan'], ['sedekah', 'Sedekah', 'out', 'kotak'], ['zakat', 'Zakat', 'out', 'kubah'], ['lain', 'Lainnya', 'out', 'titik'],
  ['gaji', 'Gaji', 'in', 'koper'], ['usaha', 'Usaha', 'in', 'grafik'], ['kiriman', 'Kiriman dan hadiah', 'in', 'kado'], ['lain-masuk', 'Pemasukan lain', 'in', 'titik'],
].map(([id, name, type, icon]) => ({ id, name, type, icon, limit: 0, hidden: false }))

const round = (value) => Math.round(value * 100) / 100 || 0

/** Saldo tiap dompet dan target: { id: saldo }. */
export function balances({ wallets, tx, pnl }) {
  const result = Object.fromEntries(wallets.map(({ id, start }) => [id, start]))
  const add = (id, amount) => id in result && (result[id] += amount)
  for (const item of Object.values(tx)) {
    if (item.type === 'in' || item.type === 'adjust') add(item.wallet, item.amount)
    else if (item.type === 'out') add(item.wallet, -item.amount)
    else if (item.type === 'debt') add(item.wallet, item.dir * item.amount)
    else if (item.type === 'move') {
      add(item.wallet, -item.amount)
      add(item.to, item.received)
    }
  }
  // Saldo awal dompet Trading sudah memuat PnL sampai dompet dibuat, jadi hanya PnL sesudahnya yang dihitung.
  for (const wallet of wallets.filter(({ kind }) => kind === 'trading')) {
    for (const [day, { amount }] of Object.entries(pnl)) if (day >= wallet.created) add(wallet.id, amount)
    add(wallet.id, -(wallet.counted ?? 0))
  }
  for (const id in result) result[id] = round(result[id])
  return result
}

/** Nilai dalam rupiah, atau null jika kursnya belum ada. 100 USC = 1 USD. */
export function toRupiah(amount, currency, rate) {
  if (currency === 'IDR') return amount
  return rate ? Math.round((amount * rate) / (currency === 'USC' ? 100 : 1)) : null
}

/** Total semua dompet dalam rupiah. partial = ada dompet yang belum bisa dihitung karena kurs belum ada. */
export function wealth(data, rate) {
  const saldo = balances(data)
  let total = 0
  let partial = false
  for (const wallet of data.wallets.filter(({ archived }) => !archived)) {
    const value = toRupiah(saldo[wallet.id], wallet.kind === 'trading' ? data.currency : 'IDR', rate)
    if (value === null) partial ||= saldo[wallet.id] !== 0
    else total += value
  }
  return { total, partial }
}

/** Pemasukan dan pengeluaran untuk awalan tanggal, misalnya '2026-12'. Pindah dompet dan utang tidak dihitung. */
export function flow(tx, prefix) {
  const result = { in: 0, out: 0, byCategory: {} }
  for (const item of Object.values(tx)) {
    if ((item.type !== 'in' && item.type !== 'out') || !item.date.startsWith(prefix)) continue
    result[item.type] += item.amount
    result.byCategory[item.category] = (result.byCategory[item.category] ?? 0) + item.amount
  }
  return result
}

/** Keadaan satu batas belanja: ok, near (80% ke atas), atau over. */
export function limitState(spent, limit) {
  return { left: limit - spent, part: Math.min(1, spent / limit), level: spent > limit ? 'over' : spent >= limit * 0.8 ? 'near' : 'ok' }
}

export function debtState(debt, tx) {
  const paid = Object.values(tx).reduce((sum, item) => (item.debt === debt.id && item.pay ? sum + item.amount : sum), 0)
  return { paid, left: Math.max(0, debt.amount - paid), part: Math.min(1, paid / debt.amount) }
}

/** Kemajuan target, dan jumlah yang perlu disisihkan per bulan supaya tercapai pada tenggatnya. */
export function goalState({ target, due }, saved, today) {
  const left = Math.max(0, target - saved)
  let perMonth = null
  if (left && due && due > today) {
    const days = Math.round((new Date(`${due}T00:00Z`) - new Date(`${today}T00:00Z`)) / 864e5)
    perMonth = Math.ceil(left / Math.max(1, days / 30.44))
  }
  return { left, part: Math.max(0, Math.min(1, saved / target)), perMonth, late: !!(left && due && due <= today) }
}

/** Perkiraan zakat mal: 2,5% jika harta bersih mencapai nisab senilai 85 gram emas. */
export function zakat({ money, receivable = 0, debts = 0, gold }) {
  const net = Math.max(0, money + receivable - debts)
  const nisab = gold * 85
  return { net, nisab, due: gold > 0 && net >= nisab ? Math.round(net * 0.025) : 0, reached: gold > 0 && net >= nisab }
}

/** Transaksi terbaru lebih dulu, dikelompokkan per hari. Dengan max, hanya sejumlah itu yang diambil. */
export function byDay(tx, accept, max = Infinity) {
  const days = new Map()
  const list = Object.entries(tx).filter(([, item]) => accept(item)).sort(([, a], [, b]) => (a.date < b.date ? 1 : a.date > b.date ? -1 : b.at - a.at))
  for (const [id, item] of list.slice(0, max)) {
    if (!days.has(item.date)) days.set(item.date, [])
    days.get(item.date).push({ id, ...item })
  }
  return [...days]
}

/** Bagian di dalam menu Keuangan. */
export const MONEY_TABS = [['money', 'Ringkasan'], ['tx', 'Riwayat'], ['pnl', 'PnL'], ['plan', 'Rencana']]
