<img src="docs/gambar/kepala.png" width="100%" alt="Istiqomah, habit, ibadah, dan keuangan harian dalam satu aplikasi Android">

Aplikasi Android untuk mencatat habit, ibadah, dan keuangan harian, dengan hiasan pixel bertema Arab. Semua data tersimpan di HP, tanpa akun.

## Tampilan

<table>
  <tr>
    <td width="25%" align="center"><img src="docs/gambar/tugas.png" alt="Tugas"><br><b>Tugas</b></td>
    <td width="25%" align="center"><img src="docs/gambar/pekan.png" alt="Jadwal pekan"><br><b>Jadwal pekan</b></td>
    <td width="25%" align="center"><img src="docs/gambar/widget.png" alt="Widget"><br><b>Widget</b></td>
    <td width="25%" align="center"><img src="docs/gambar/perkenalan.png" alt="Perkenalan"><br><b>Perkenalan</b></td>
  </tr>
</table>

Di tablet, halaman Hari ini memakai tiga kolom:

<img src="docs/gambar/beranda.png" width="100%" alt="Halaman Hari ini di tablet">

## Fitur

- **Hari ini:** salat 5 waktu, habit per kategori, serta belanja dan PnL hari itu.
- **Ibadah:** jadwal salat, habit ibadah, Al-Qur'an per ayat atau per halaman, khatam, murottal, tafsir, dzikir, kiblat, serta puasa dan hari besar terdekat.
- **Keuangan:** dompet, pemasukan, pengeluaran, PnL, batas belanja, target tabungan, utang piutang, sedekah, dan perkiraan zakat.
- **Jadwal:** tugas dengan tenggat, jadwal sepekan, serta kalender Masehi dan Hijriah.
- **Lainnya:** rekap habit, jurnal, habit, kategori, suara pengingat, cadangan, dan pengaturan.
- **Internet:** jadwal salat, hari libur, dan kurs diperbarui otomatis, lalu disimpan. Teks Al-Qur'an dan dzikir sudah ada di aplikasi. Tafsir, murottal, dan huruf mushaf diambil saat dibuka.
- **Widget dan kunci:** widget hari ini serta widget jadwal dan tugas yang bisa dicentang, dan kunci dengan sidik jari.
- **Cadangan:** file Excel yang bisa dibuka, diubah, dan dipulihkan. Formatnya ada di PRD bagian 8, 17, dan 19.

Catatan:

- Saat ditandai udzur, salat dan ibadah hari itu tidak dihitung dan hari beruntun tidak putus.
- Tanggal Hijriah memakai kalender Umm al-Qura, jadi bisa berbeda sehari dari penetapan Kemenag.
- Jam pengingat salat bisa diisi sendiri, atau mengikuti jadwal Kemenag sesuai kota.

## Teknologi

| Bagian | Dipakai |
|---|---|
| Aplikasi | Flutter dan Dart |
| Widget, pengingat, kunci sidik jari | Kode Android bawaan |
| Cadangan | Berkas Excel (`archive`, `xml`) |
| Versi lama (4.2) | Vue 3 dan Capacitor |

## Menjalankan

Butuh Flutter dengan Dart 3.14.3 atau lebih baru, dan Android SDK.

```sh
cd flutter
flutter pub get
flutter run
```

Menjalankan tes dan membuat APK:

```sh
flutter test
flutter build apk --release
```

Versi 7.0 diuji dengan 71 tes aplikasi dan 18 tes Android, lalu dicoba di emulator Android 14. Aplikasi belum dicoba di HP sungguhan.

## Struktur

```
flutter/   aplikasi yang sekarang (7.0.1)
app/       versi lama 4.2, Vue 3 dan Capacitor
docs/      rancangan, riwayat versi, dan mockup
```

Untuk versi 4.2: `cd app`, lalu `npm install` dan `npm run dev`.

## Dokumen

- [Rancangan produk (PRD)](docs/PRD.md)
- [Riwayat versi](docs/riwayat-versi.md)
- [Rencana perpindahan ke Flutter](docs/rencana-flutter.md)

## Kredit

- Huruf: Plus Jakarta Sans, Pixelify Sans, dan Scheherazade New (SIL OFL 1.1), serta LPMQ Isep Misbah dari Kementerian Agama.
- Teks Al-Qur'an: Kementerian Agama.
- Dzikir: [fitrahive/dua-dhikr](https://github.com/fitrahive/dua-dhikr), MIT. Tahlil: susunan NU Online.
- Adzan: "Beautiful adhan" oleh Adam-synagda, [Wikimedia Commons](https://commons.wikimedia.org/wiki/File:Beautiful_adhan.ogg), CC0.
- Gambar pixel dibuat dari kode.

## Tentang

Dibuat oleh Hafidz Fatah Kamaluddin Jabbar.
