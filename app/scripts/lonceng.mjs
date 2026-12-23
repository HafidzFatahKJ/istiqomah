// Membuat suara lonceng (dua dentang) dari kode: node scripts/lonceng.mjs
import fs from 'node:fs'
const RATE = 22050, SECONDS = 3.2
const PARTIALS = [[0.5, 0.35, 1.1], [1, 1, 1.6], [1.19, 0.5, 2.2], [1.5, 0.35, 2.8], [2, 0.55, 3], [2.74, 0.3, 4.5], [3.76, 0.15, 6]] // nada, keras, cepat hilang
const strike = (t) => (t < 0 ? 0 : Math.min(1, t * 400) * PARTIALS.reduce((sum, [ratio, level, decay]) => sum + level * Math.exp(-decay * t) * Math.sin(2 * Math.PI * 660 * ratio * t), 0))
const wave = Array.from({ length: RATE * SECONDS }, (_, i) => (strike(i / RATE) + 0.8 * strike(i / RATE - 0.9)) * Math.min(1, (SECONDS - i / RATE) * 4))
const peak = wave.reduce((max, value) => Math.max(max, Math.abs(value)), 0)
const file = Buffer.alloc(44 + wave.length * 2)
file.write('RIFF', 0); file.writeUInt32LE(36 + wave.length * 2, 4); file.write('WAVEfmt ', 8); file.writeUInt32LE(16, 16); file.writeUInt16LE(1, 20); file.writeUInt16LE(1, 22)
file.writeUInt32LE(RATE, 24); file.writeUInt32LE(RATE * 2, 28); file.writeUInt16LE(2, 32); file.writeUInt16LE(16, 34); file.write('data', 36); file.writeUInt32LE(wave.length * 2, 40)
wave.forEach((value, i) => file.writeInt16LE(Math.round((value / peak) * 29000), 44 + i * 2))
fs.writeFileSync(new URL('../android/app/src/main/res/raw/lonceng.wav', import.meta.url), file)
