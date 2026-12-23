// Memastikan versi 4.2 membaca cadangan buatan 5.0 tanpa perbedaan. Jalankan setelah flutter test: node tool/periksa.mjs
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import { readBackup } from '../../app/src/lib/backup.js'
const { now } = JSON.parse(readFileSync('test/samples/hasil-4.2.json'))
for (const at of [1, 2, 3, 4]) {
  const [old, next] = await Promise.all([`test/samples/cadangan-${at}.xlsx`, `build/cadangan-5.0-${at}.xlsx`].map((file) => readBackup(readFileSync(file), new Date(now))))
  assert.deepEqual(next.data, old.data)
}
console.log('4 cadangan 5.0 terbaca sama oleh versi 4.2')
