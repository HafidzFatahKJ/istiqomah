// Membuat assets/bacaan.json: Tahlil, Asmaul Husna, dan doa harian.
// Sumber: tool/sumber/tahlil.json (github.com/Kieza17/doa-tahlil, dari NU Online), tool/asmaul.json
// (github.com/haikelz/asmaul-husna-api, harakat dan latin dirapikan), tool/sumber/doa-hisnul.json
// (github.com/ArrayIterator/json-dhikr, MIT). Ayat Al-Qur'an selalu diganti teks, latin, dan terjemah Kemenag.
import fs from 'node:fs';

const here = (path) => new URL(path, import.meta.url);
const read = (path) => JSON.parse(fs.readFileSync(here(path)));
const digits = (n) => String(n).replace(/\d/g, (d) => String.fromCharCode(0x660 + +d));
const clean = (text) => String(text).normalize('NFC').replace(/\u0640/g, '').replace(/\s*\.\s*/g, ' ').replace(/\s+/g, ' ').trim();

function quran(parts) {
  const list = parts.flatMap(([s, from, to = from]) => read(`../assets/quran/surah/${s}.json`).slice(from - 1, to).map((v, i) => [...v, from + i]));
  return {
    arab: list.map(([a, , , , no]) => `${a} \uFD3F${digits(no)}\uFD3E`).join(' '),
    latin: list.map(([, l]) => l).join(' '),
    arti: list.map(([, , t]) => t).join(' '),
  };
}
const names = { 1: 'Al-Fatihah', 2: 'Al-Baqarah', 3: "Ali 'Imran", 8: 'Al-Anfal', 11: 'Hud', 33: 'Al-Ahzab', 112: 'Al-Ikhlas', 113: 'Al-Falaq', 114: 'An-Nas' };
const ref = (parts) => parts.map(([s, a, b]) => `QS ${names[s]}: ${b ? `${a}–${b}` : a}`).join(', ');

// Nomor bacaan di sumber tahlil yang berupa ayat: [[surah, ayat awal, ayat akhir?], ...].
const ayat = {
  2: [[1, 1, 7]], 3: [[112, 1, 4]], 5: [[113, 1, 5]], 7: [[114, 1, 6]], 9: [[1, 1, 7]], 10: [[2, 1, 5]], 11: [[2, 163]], 12: [[2, 255]],
  13: [[2, 284, 286]], 15: [[11, 73]], 16: [[33, 33]], 17: [[33, 56]], 20: [[3, 173], [8, 40]],
};
const counts = { 3: 3, 14: 3, 18: 3, 22: 3, 26: 160 };
// Salah potong di sumber: istighfar terbelah ke bacaan berikutnya, dan terjemah doa tahlil diawali bacaan yang tidak ada di teks Arab.
const fixes = {
  22: { arab: 'أَسْتَغْفِرُ اللّٰهَ الْعَظِيْمَ الَّذِيْ لَا إِلٰهَ إِلَّا هُوَ الْحَيُّ الْقَيُّوْمُ وَأَتُوْبُ إِلَيْهِ', id: 'Aku memohon ampun kepada Allah Yang Maha Agung, yang tiada tuhan selain Dia, Yang Maha Hidup lagi terus-menerus mengurus makhluk-Nya, dan aku bertobat kepada-Nya.' },
  23: { arab: 'اَفْضَلُ الذِّكْرِ فَاعْلَمْ اَنَّهُ لَا اِلٰهَ اِلَّا اللّٰهُ، حَيٌّ مَوْجُوْدٌ' },
};
const arti = (text) => text.replace(/[“”]/g, '').replace(/\s*\(\d+ kali\)\.?/g, '').replace(/^Aku berlindung kepada Allah dari setan yang dilontar\. Dengan nama Allah yang maha pengasih, lagi maha penyayang\. /, '').trim();
const tahlil = read('sumber/tahlil.json').result.map((raw) => {
  raw = { ...raw, ...fixes[raw.no] };
  const q = ayat[raw.no], title = raw.judul.replace(/\s*\(?\d+ kali\)?/, '');
  const item = q
    ? { title, ...quran(q), source: `${ref(q)}. Teks, latin, dan terjemah Kemenag.` }
    : { title, arab: clean(raw.arab), latin: '', arti: arti(raw.id), source: 'Susunan tahlil NU Online (islam.nu.or.id), dari Majmu\' Syarif.' };
  return { ...item, count: counts[raw.no] ?? 1 };
});

const asmaul = read('asmaul.json').map(([arab, latin, arti], i) => ({ title: `${i + 1}. ${latin}`, arab, latin, arti, count: 1, source: 'Asmaul Husna menurut riwayat at-Tirmidzi.' }));

// Doa harian pilihan, menurut nomor di sumber. Isinya bacaan pertama yang memiliki teks Arab.
const pick = { 1: 'Bangun tidur', 3: 'Memakai pakaian baru', 6: 'Masuk kamar mandi', 7: 'Keluar kamar mandi', 9: 'Setelah wudu', 10: 'Keluar rumah', 11: 'Masuk rumah', 13: 'Masuk masjid', 14: 'Keluar masjid', 62: 'Mendengar petir', 64: 'Ketika hujan turun', 67: 'Melihat hilal', 68: 'Berbuka puasa', 70: 'Setelah makan', 82: 'Ketika marah', 95: 'Naik kendaraan', 98: 'Masuk pasar' };
const hisnul = read('sumber/doa-hisnul.json');
const doa = [
  { title: 'Sebelum makan', arab: 'بِسْمِ اللّٰهِ', latin: 'Bismillāh.', arti: 'Dengan nama Allah.', count: 1, source: 'HR Abu Dawud dan at-Tirmidzi.' },
  { title: 'Sebelum tidur', arab: 'بِاسْمِكَ اللّٰهُمَّ أَمُوْتُ وَأَحْيَا', latin: 'Bismikallāhumma amūtu wa aḥyā.', arti: 'Dengan nama-Mu ya Allah, aku mati dan aku hidup.', count: 1, source: 'HR al-Bukhari.' },
  ...Object.entries(pick).map(([no, title]) => {
    const c = hisnul[no].contents.find((c) => c.text && c.text.trim());
    return { title, arab: clean(c.text).replace(/اللهم/g, 'اللّٰهُمَّ'), latin: '', arti: c.translation_id.trim(), count: 1, source: 'Hisnul Muslim, Sa\'id al-Qahthani (json-dhikr, lisensi MIT).' };
  }),
];

fs.writeFileSync(here('../assets/bacaan.json'), JSON.stringify({ tahlil, asmaul, doa }, null, 1));
console.log(`tahlil: ${tahlil.length}, asmaul: ${asmaul.length}, doa: ${doa.length}`);
