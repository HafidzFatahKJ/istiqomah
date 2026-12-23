// Penjelasan singkat untuk hari libur dan hari besar Islam, supaya tetap terbaca tanpa internet.

const _holidays = [
  (r'tahun baru \d*\s*masehi', 'Hari pertama tahun Masehi.'),
  (r'imlek', 'Tahun baru menurut penanggalan Tionghoa.'),
  (r'nyepi', 'Tahun baru Saka bagi umat Hindu, dijalani dengan hening tanpa bepergian dan tanpa bekerja.'),
  (r'wafat|jumat agung', 'Umat Kristiani mengenang wafatnya Yesus Kristus.'),
  (r'paskah|kebangkitan', 'Umat Kristiani memperingati kebangkitan Yesus Kristus.'),
  (r'kenaikan', 'Umat Kristiani memperingati kenaikan Yesus Kristus, 40 hari setelah Paskah.'),
  (r'buruh', 'Hari untuk menghargai para pekerja di seluruh dunia.'),
  (r'pancasila', 'Mengenang pidato Soekarno tentang Pancasila pada 1 Juni 1945.'),
  (r'waisak', 'Umat Buddha memperingati kelahiran, pencerahan, dan wafatnya Buddha Gautama.'),
  (r'kemerdekaan', 'Mengenang Proklamasi Kemerdekaan Indonesia pada 17 Agustus 1945.'),
  (r'natal', 'Umat Kristiani merayakan kelahiran Yesus Kristus.'),
  (r'idul\s?fitri', 'Hari raya setelah sebulan berpuasa Ramadan.'),
  (r'idul\s?adha', 'Hari raya kurban, bertepatan dengan musim haji.'),
  (r'isra', 'Memperingati perjalanan malam Nabi Muhammad dan turunnya perintah salat lima waktu.'),
  (r'maulid', 'Memperingati kelahiran Nabi Muhammad.'),
  (r'tahun baru islam|hijri', 'Hari pertama tahun Hijriah, 1 Muharam.'),
];

String explainHoliday(String name, {bool leave = false}) {
  final text = _holidays.where((item) => RegExp(item.$1, caseSensitive: false).hasMatch(name)).firstOrNull?.$2 ?? 'Hari libur nasional.';
  return leave ? 'Cuti bersama yang ditetapkan pemerintah. $text' : text;
}

const islamicDays = {
  'Tahun Baru Hijriah': 'Hari pertama bulan Muharam, awal tahun Hijriah.',
  'Tasua': 'Tanggal 9 Muharam. Dianjurkan berpuasa, sehari sebelum Asyura.',
  'Asyura': 'Tanggal 10 Muharam. Dianjurkan berpuasa.',
  'Maulid Nabi Muhammad': 'Tanggal 12 Rabiulawal, peringatan kelahiran Nabi Muhammad.',
  'Isra Mikraj': 'Peringatan perjalanan malam Nabi Muhammad dan turunnya perintah salat lima waktu.',
  'Nisfu Syakban': 'Pertengahan bulan Syakban, dua pekan sebelum Ramadan.',
  'Awal Ramadan': 'Hari pertama puasa wajib Ramadan.',
  "Nuzululqur'an": "Tanggal 17 Ramadan, diperingati di Indonesia sebagai malam turunnya Al-Qur'an.",
  'Idulfitri': 'Tanggal 1 Syawal. Hari raya setelah sebulan berpuasa, diawali salat Id.',
  'Arafah': 'Jemaah haji berkumpul di Arafah. Yang tidak berhaji dianjurkan berpuasa.',
  'Iduladha': 'Hari raya kurban, diawali salat Id lalu penyembelihan hewan kurban.',
  'Hari Tasyrik': 'Tanggal 11 sampai 13 Zulhijah. Masih waktu berkurban, dan tidak boleh berpuasa.',
};

const fastingNotes = {
  'forbidden': 'Pada Idulfitri, Iduladha, dan hari Tasyrik, umat Islam tidak boleh berpuasa.',
  'ramadan': 'Puasa wajib dari subuh sampai maghrib.',
  'sunnah': 'Boleh dikerjakan dan berpahala, tetapi tidak wajib.',
};
