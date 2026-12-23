// Membuat assets/dzikir.json: Al-Ma'tsurat dari tool/matsurat/*.json dan wirid usai salat dari tool/wirid.json
// (wirid dan doa setelah salat fardhu yang lazim di lingkungan NU).
// Al-Ma'tsurat
// (sumber: github.com/yunanmr/almatsurat, susunan yang beredar di Indonesia).
// Ayat Al-Qur'an diganti teks, latin, dan terjemah Kemenag dari assets/quran/surah, karena sumbernya banyak salah ketik.
// Doa lainnya dibersihkan: tanda baca, lafal Allahumma, dan salah ketik yang diketahui (daftar fixes).
// Jalankan dari folder flutter: node tool/dzikir.mjs
import fs from 'node:fs';

const here = (path) => new URL(path, import.meta.url);
const surahs = { 'al-fatihah': 1, 'al-baqarah': 2, 'ali imran': 3, 'at taubah': 9, "al-isra'": 17, thaha: 20, "al-mu'minun": 23, 'ar-rum': 30, "al-mu'min": 40, 'al-hasyr': 59, 'al-zalzalah': 99, 'al-kafirun': 109, 'al-nasr': 110, 'al-ikhlash': 112, 'al-falaq': 113, 'an-nas': 114 };
const names = { 1: 'Al-Fatihah', 2: 'Al-Baqarah', 3: "Ali 'Imran", 9: 'At-Taubah', 17: "Al-Isra'", 20: 'Taha', 23: "Al-Mu'minun", 30: 'Ar-Rum', 40: 'Gafir', 59: 'Al-Hasyr', 99: 'Az-Zalzalah', 109: 'Al-Kafirun', 110: 'An-Nasr', 112: 'Al-Ikhlas', 113: 'Al-Falaq', 114: 'An-Nas' };
const quran = (n) => JSON.parse(fs.readFileSync(here(`../assets/quran/surah/${n}.json`)));
const digits = (n) => String(n).replace(/\d/g, (d) => String.fromCharCode(0x660 + +d));
const basmalah = ['بِسْمِ اللّٰهِ الرَّحْمٰنِ الرَّحِيْمِ', 'Bismillāhir-raḥmānir-raḥīm(i).', 'Dengan nama Allah Yang Maha Pengasih lagi Maha Penyayang.'];

// Salah ketik di sumber: [salah, benar]. Setiap baris harus terpakai minimal sekali.
const fixes = [
  ['رَضِتُ بِاللّٰهِ رَبَّا', 'رَضِيْتُ بِاللّٰهِ رَبًّا'], ['دِيْنَا', 'دِيْنًا'], ['وَرَسُوْلاَ', 'وَرَسُوْلًا'], ['زِدْ نِيْ', 'زِدْنِيْ'], ['وَرْزُقْنِيْ', 'وَارْزُقْنِيْ'],
  ['ذُبِكَ', 'ذُ بِكَ'], ['\u0627\u0644\u0631\u0651\u0650 \u062c', '\u0627\u0644\u0631\u0651\u0650\u062c'], ['رَ بِّيْ', 'رَبِّيْ'], ['لَاشَرِيْكَ', 'لَا شَرِيْكَ'], ['قَدِيْرُ', 'قَدِيْرٌ'],
  ['قَدِاجْتَمَعَتْ', 'قَدِ اجْتَمَعَتْ'], ['لَايَخْبُو ', 'لَا يَخْبُوْ '], ['وَالْأَخِرَةِ', 'وَالْآخِرَةِ'], ['عَبْدِكَ وَرَسُوْلِكَ', 'عَبْدِكَ وَنَبِيِّكَ وَرَسُوْلِكَ'],
  ['عَدَدَمَا', 'عَدَدَ مَا'], ['حَنِيْفًا وَمَا', 'حَنِيْفًا مُسْلِمًا وَمَا'], ['aa syarii kala', 'laa syariika lah'], ['inni hadzaa', 'inna haadzaa'], ['nuhrati', 'nushrati'],
  ['ma’asmihi', 'ma’asmihii'], ['(baca : 3 kali)', ''], ['يَارَبِّيْ', 'يَا رَبِّيْ'],
];
const used = new Set();
// NFC menyamakan urutan harakat (misalnya syaddah dan kasrah), supaya pencocokan tidak meleset.
const fix = (text) => fixes.reduce((out, [bad, good], i) => (out.includes(bad.normalize('NFC')) ? (used.add(i), out.split(bad.normalize('NFC')).join(good.normalize('NFC'))) : out), text.normalize('NFC'));

const clean = (text) => fix(String(text).replace(/&apos;/g, "'").replace(/&amp;/g, '&').replace(/\u0640/g, ''))
  .replace(/\s*[،,]+\s*,?\s*/g, '، ')
  .replace(/\s+\.\s+/g, '، ')
  .replace(/اللهم/g, 'اللّٰهُمَّ')
  .replace(/^ا(?=لل\S*مَّ)/, 'اَ') // Allahumma di awal doa dibaca dengan fathah
  .replace(/\s+/g, ' ')
  .replace(/[،\s]+$/, '')
  .trim();

function verses(title) {
  const m = title.replace(/&apos;/g, "'").match(/^QS\.\s*(.+?)\s*:\s*(\d+)\s*[-–]\s*(\d+)/);
  if (!m) return null;
  const n = surahs[m[1].toLowerCase().replace(/’/g, "'")];
  if (!n) throw new Error('surah tidak dikenal: ' + m[1]);
  const all = quran(n), from = +m[2], to = +m[3];
  const list = all.slice(from - 1, to).map((v, i) => [v[0], v[1], v[2], from + i]);
  return { n, from, to, list: from === 1 && n !== 1 && n !== 9 ? [[...basmalah, 0], ...list] : list };
}

function item(raw, note) {
  const q = verses(raw.title);
  const count = raw.read || 1;
  if (q) {
    return {
      title: `QS ${names[q.n]}: ${q.from === q.to ? q.from : `${q.from}–${q.to}`}`,
      ...(note ? { note } : {}),
      arab: q.list.map(([a, , , no]) => (no ? `${a} \uFD3F${digits(no)}\uFD3E` : a)).join(' '),
      latin: q.list.map(([, l]) => l).join(' '),
      arti: q.list.map(([, , t, no]) => (no ? `(${no}) ${t}` : t)).join(' '),
      count,
      source: `QS ${names[q.n]}: ${q.from}–${q.to}. Teks, latin, dan terjemah Kemenag.`,
    };
  }
  const latin = clean(raw.latin).replace(/،/g, ',');
  return {
    title: latin.charAt(0).toUpperCase() + latin.split(' ').slice(0, 4).join(' ').replace(/[,.]+$/, '').slice(1) + '…',
    ...(note ? { note } : {}),
    arab: clean(raw.arab),
    latin: latin.charAt(0).toUpperCase() + latin.slice(1),
    arti: clean(raw.arti).replace(/،/g, ','),
    count,
    source: "Al-Ma'tsurat, Hasan al-Banna.",
  };
}

const out = {};
for (const kind of ['sugro', 'kubro']) {
  for (const time of ['pagi', 'petang']) {
    const raw = JSON.parse(fs.readFileSync(here(`matsurat/${kind}-${time}.json`))).slice(1);
    const list = [];
    let note = null;
    for (const r of raw) {
      if (!r.read) {
        note = 'Wirid rabithah: dibaca sambil menghadirkan wajah saudara seiman dan mendoakan mereka.';
        continue;
      }
      list.push(item(r, note));
      note = null;
    }
    out[`${kind === 'sugro' ? 'sughro' : 'kubro'}-${time}`] = list;
  }
}
const unused = fixes.filter((_, i) => !used.has(i));
if (unused.length) throw new Error('perbaikan tidak terpakai: ' + unused.map((f) => f[0]).join(' | '));

// Wirid usai salat. Bagian quran: [surah, ayat awal, ayat akhir] diambil dari teks Kemenag.
const salat = JSON.parse(fs.readFileSync(here('wirid.json'))).map(({ quran: q, ...rest }) => {
  if (!q) return { ...rest, source: 'Wirid dan doa setelah salat fardhu yang lazim di lingkungan Nahdlatul Ulama.' };
  const list = quran(q[0]).slice(q[1] - 1, q[2]).map((v, i) => [v[0], v[1], v[2], q[1] + i]);
  return {
    ...rest,
    arab: list.map(([a, , , no]) => `${a} \uFD3F${digits(no)}\uFD3E`).join(' '),
    latin: list.map(([, l]) => l).join(' '),
    arti: list.map(([, , t]) => t).join(' '),
    source: `QS ${names[q[0]]}: ${q[1] === q[2] ? q[1] : `${q[1]}–${q[2]}`}. Teks, latin, dan terjemah Kemenag.`,
  };
});
fs.writeFileSync(here('../assets/dzikir.json'), JSON.stringify({ ...out, salat }, null, 1));
console.log(Object.entries({ ...out, salat }).map(([k, v]) => `${k}: ${v.length} bacaan`).join(', '));
