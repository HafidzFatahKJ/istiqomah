// Membuat ulang assets/quran/page/{1..604}.json dengan teks Kemenag (assets/quran/surah),
// mengikuti susunan baris mushaf 604 halaman yang lama. Dijalankan sekali: node tool/halaman.mjs
// Hasil tiap bagian baris: [surah, ayat, teks]. Bagian akhir ayat diberi ۝ dan nomor ayat.
import fs from 'node:fs';

if (JSON.parse(fs.readFileSync(new URL('../assets/quran/page/1.json', import.meta.url)))[1][0].length === 3) throw new Error('Halaman sudah memakai teks Kemenag.');

const dir = new URL('../assets/quran/', import.meta.url);
const isWord = (w) => /[\u0621-\u064a\u0671]/.test(w);
const digits = (n) => String(n).replace(/\d/g, (d) => String.fromCharCode(0x660 + +d));

// Kata Kemenag per ayat. Tanda waqaf yang berdiri sendiri ditempel ke kata sebelumnya.
const words = (text) => text.split(/\s+/).filter(Boolean).reduce((out, w) => (isWord(w) || !out.length ? out.push(w) : (out[out.length - 1] += w), out), []);
const kemenag = {};
for (let s = 1; s <= 114; s++) JSON.parse(fs.readFileSync(new URL(`surah/${s}.json`, dir))).forEach((v, i) => (kemenag[`${s}:${i + 1}`] = words(v[0])));

const pages = [];
const parts = {}; // ayat -> bagian baris lama, berurutan
for (let p = 1; p <= 604; p++) {
  const lines = JSON.parse(fs.readFileSync(new URL(`page/${p}.json`, dir)));
  for (const line of lines) for (const part of line) if (typeof part[0] === 'number') (parts[`${part[0]}:${part[1]}`] ??= []).push(part);
  pages.push(lines);
}

let shifted = 0;
for (const [key, list] of Object.entries(parts)) {
  const target = kemenag[key];
  const counts = list.map((part) => part[3].split(/\s+/).filter(isWord).length);
  const total = counts.reduce((a, b) => a + b, 0);
  if (total !== target.length) shifted++;
  // Jika jumlah kata berbeda, kata dibagi sebanding dengan bagian lamanya.
  let used = 0, sum = 0;
  list.forEach((part, i) => {
    sum += counts[i];
    const end = i === list.length - 1 ? target.length : Math.round((sum / total) * target.length);
    const text = target.slice(used, end).join(' ');
    used = end;
    const last = part[3].includes('\u06DD');
    part.splice(2, 2, last ? `${text} \u06DD${digits(part[1])}` : text);
  });
}
for (const [i, lines] of pages.entries()) fs.writeFileSync(new URL(`page/${i + 1}.json`, dir), JSON.stringify(lines));
console.log(`604 halaman ditulis, ${Object.keys(parts).length} ayat, ${shifted} ayat jumlah katanya berbeda`);
