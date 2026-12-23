// Penjelasan singkat untuk hari libur dan hari besar Islam, supaya tetap terbaca tanpa internet.

const HOLIDAYS = [
  [/tahun baru \d*\s*masehi/i, 'Hari pertama tahun Masehi.'],
  [/imlek/i, 'Tahun baru menurut penanggalan Tionghoa.'],
  [/nyepi/i, 'Tahun baru Saka bagi umat Hindu, dijalani dengan hening tanpa bepergian dan tanpa bekerja.'],
  [/wafat|jumat agung/i, 'Umat Kristiani mengenang wafatnya Yesus Kristus.'],
  [/paskah|kebangkitan/i, 'Umat Kristiani memperingati kebangkitan Yesus Kristus.'],
  [/kenaikan/i, 'Umat Kristiani memperingati kenaikan Yesus Kristus, 40 hari setelah Paskah.'],
  [/buruh/i, 'Hari untuk menghargai para pekerja di seluruh dunia.'],
  [/pancasila/i, 'Mengenang pidato Soekarno tentang Pancasila pada 1 Juni 1945.'],
  [/waisak/i, 'Umat Buddha memperingati kelahiran, pencerahan, dan wafatnya Buddha Gautama.'],
  [/kemerdekaan/i, 'Mengenang Proklamasi Kemerdekaan Indonesia pada 17 Agustus 1945.'],
  [/natal/i, 'Umat Kristiani merayakan kelahiran Yesus Kristus.'],
  [/idul\s?fitri/i, 'Hari raya setelah sebulan berpuasa Ramadan.'],
  [/idul\s?adha/i, 'Hari raya kurban, bertepatan dengan musim haji.'],
  [/isra/i, 'Memperingati perjalanan malam Nabi Muhammad dan turunnya perintah salat lima waktu.'],
  [/maulid/i, 'Memperingati kelahiran Nabi Muhammad.'],
  [/tahun baru islam|hijri/i, 'Hari pertama tahun Hijriah, 1 Muharam.'],
]
export function explainHoliday({ name, leave }) {
  const text = HOLIDAYS.find(([pattern]) => pattern.test(name))?.[1] ?? 'Hari libur nasional.'
  return leave ? `Cuti bersama yang ditetapkan pemerintah. ${text}` : text
}

const ISLAMIC = {
  'Tahun Baru Hijriah': 'Hari pertama bulan Muharam, awal tahun Hijriah.',
  Tasua: 'Tanggal 9 Muharam. Dianjurkan berpuasa, sehari sebelum Asyura.',
  Asyura: 'Tanggal 10 Muharam. Dianjurkan berpuasa.',
  'Maulid Nabi Muhammad': 'Tanggal 12 Rabiulawal, peringatan kelahiran Nabi Muhammad.',
  'Isra Mikraj': 'Peringatan perjalanan malam Nabi Muhammad dan turunnya perintah salat lima waktu.',
  'Nisfu Syakban': 'Pertengahan bulan Syakban, dua pekan sebelum Ramadan.',
  'Awal Ramadan': 'Hari pertama puasa wajib Ramadan.',
  "Nuzululqur'an": "Tanggal 17 Ramadan, diperingati di Indonesia sebagai malam turunnya Al-Qur'an.",
  Idulfitri: 'Tanggal 1 Syawal. Hari raya setelah sebulan berpuasa, diawali salat Id.',
  Arafah: 'Jemaah haji berkumpul di Arafah. Yang tidak berhaji dianjurkan berpuasa.',
  Iduladha: 'Hari raya kurban, diawali salat Id lalu penyembelihan hewan kurban.',
  'Hari Tasyrik': 'Tanggal 11 sampai 13 Zulhijah. Masih waktu berkurban, dan tidak boleh berpuasa.',
}
export const explainEvent = (name) => ISLAMIC[name]

export const FASTING = {
  forbidden: 'Pada Idulfitri, Iduladha, dan hari Tasyrik, umat Islam tidak boleh berpuasa.',
  ramadan: 'Puasa wajib dari subuh sampai maghrib.',
  sunnah: 'Boleh dikerjakan dan berpahala, tetapi tidak wajib.',
}
