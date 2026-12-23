# Riwayat versi

Berkas APK yang disebut di sini tidak disertakan di repositori.

## Versi 7.0.1

APK: `Istiqomah-7.0.1.apk`. Perpindahan halaman lebih ringan: daftar panjang (surah, juz, dzikir, bacaan, riwayat uang) disusun sedikit demi sedikit setelah halaman diam, ayat disiapkan di latar belakang sebelum halamannya bergeser, dan pindah surah atau halaman mushaf kini bergeser halus. Kembali dari bacaan membuka daftar dan tempat yang sama. Kelancaran diukur dengan `flutter/tool/ukur.dart`.

## Versi 7.0

APK: `Istiqomah-7.0.apk` (memperbarui 5.0 sampai 6.0 tanpa kehilangan data). Warna, tema, dan huruf tidak berubah.

- **Tugas dan Jadwal:** tugas punya tenggat, langkah, dan kelompok. Jadwal punya jam, tempat, teman, dan bisa berulang tiap pekan. Agenda lama menjadi jadwal. Keduanya bisa dibagikan sebagai teks dan file kalender.
- **Pengingat:** tugas sehari sebelum dan pada hari tenggat, jadwal 30 menit sebelumnya. Ada tombol Selesai dan Tunda 1 jam.
- **Penyemangat:** habit bisa menempel pada kebiasaan lain (Setelah apa), ajakan mulai lagi setelah terlewat, perayaan, dan ringkasan malam mulai pukul 20.00.
- **Widget:** Hari ini (hitung mundur salat, lima pintu yang bisa diketuk, daftar habit) dan Jadwal dan tugas. Susunannya mengikuti ukuran widget.
- **Gerak:** halaman bergeser sesuai arah, rincian bisa digeser ke kanan untuk kembali, dan ikon menu bergerak saat dipilih. Mengikuti pilihan Animasi di Lainnya.
- **Tata letak:** satu sampai tiga kolom menurut lebar layar, dan menu pindah ke kiri di tablet atau HP yang direbahkan.
- **Bagian yang dipakai:** Tugas, Keuangan, dan PnL bisa disembunyikan tanpa menghapus datanya.

Diuji dengan 71 tes aplikasi dan 18 tes Android. Pembaruan 6.0 ke 7.0, widget, tombol notifikasi, serta ukuran tablet dan HP lipat dicoba di emulator Android 14. Belum dicoba di HP sungguhan.

## Versi 6.0

APK: `Istiqomah-6.0.apk` (memperbarui 5.0 sampai 5.4 tanpa kehilangan data). Warna, tema, dan huruf tidak berubah, hanya tata letaknya.

- **Panel per kelompok:** judul di luar, isinya di dalam satu panel. Jarak antarkelompok sama di semua layar.
- **Hari ini:** pita 7 hari untuk pindah tanggal, nama habit membuka rincian 30 hari, dan uang, jurnal, muraja'ah menjadi satu panel. Udzur ada di tombol tiga titik.
- **Lainnya:** semua pengaturan ada di sini, nilainya langsung terlihat di kanan. Ada halaman **Tentang**.
- **Keuangan:** tombol catat selalu di kanan bawah, dan Rencana menjadi daftar ringkas yang membuka layarnya sendiri.
- **Kalender dan Rekap:** kisi tanggal dalam satu panel. Kemajuan tiap habit serta level dan lencana punya layarnya sendiri.

Diuji dengan 60 tes otomatis, dan pembaruan 5.4 ke 6.0 dicoba di emulator Android 14. Belum dicoba di HP sungguhan.

## Versi 5.4

APK: `Istiqomah-5.4.apk` (memperbarui 5.0 sampai 5.3.1 tanpa kehilangan data).

- **Centang semua** di Hari ini: pilih habit yang ikut, lalu centang sekaligus. Pilihannya diingat, bisa diurungkan, dan salat yang belum masuk waktunya tidak ikut.
- **Ikon, layar pembuka, pintu, kubah, dan widget** memakai keluarga biru yang sama dengan aplikasi. Latar pembuka berganti perlahan menjadi warna langit saat itu.
- Gambar ikon dan layar pembuka dibuat dengan `node tool/pembuka.mjs`. Warna latarnya ada di `ic_launcher_background.xml` dan `brand` di `opening.dart`, keduanya harus sama.

## Versi 5.3.1

`Istiqomah-5.3.1.apk` menyelaraskan warna: semua waktu memakai satu keluarga biru, malam tanpa campuran ungu dan oranye, dan emas hanya untuk lentera dan penanda. Gambar langit tetap mengikuti waktu. Data tidak berubah.

## Versi 5.3

APK: `Istiqomah-5.3.apk` (memperbarui 5.0 sampai 5.2 tanpa kehilangan data).

- **Langit mengikuti waktu:** warna aplikasi mengikuti waktu salat, terang dari Subuh sampai Ashar dan gelap sejak Maghrib. Pilihan Terang atau Gelap yang sudah disimpan tidak berubah.
- **Animasi pembuka:** pintu masjid terbuka lalu masuk ke Hari ini, 1,2 detik. Ketuk untuk melewati.
- **Hari ini** dikelompokkan menjadi Pagi, Siang, Sore, Malam, dan Kapan saja.
- **Masjid tumbuh menurut level** (level 3, 5, 8, 12, 16), dan lentera menyala saat semua habit hari itu selesai.
- **Rekap pekan** setiap Ahad, bisa dibagikan sebagai gambar.
- **Perkenalan dua langkah:** kota, lalu habit. Dompet ditanyakan di Keuangan.

Diuji dengan 57 tes otomatis. Pembaruan 5.1 ke 5.2 lalu 5.3 sudah dicoba di emulator Android 14: data tetap ada dan tidak ada galat. Belum dicoba di HP sungguhan.

Huruf judul: Pixelify Sans, SIL OFL 1.1. Gambar layar pembuka dibuat dengan `node tool/pembuka.mjs` dari folder `flutter`.

## Versi 5.2

APK: `Istiqomah-5.2.apk` (sama-sama memperbarui 5.0/5.1 tanpa kehilangan data).

- **Kekuatan habit** (0–100%) tampil di samping hari beruntun.
- **Muraja'ah hafalan** (Ibadah): per surah, per halaman, atau ½ dan ¼ halaman. Jarak ulang 1, 3, 7, 14, 30 hari, dengan batas per hari. Masuk cadangan Excel (sheet Hafalan).
- **Bacaan** (Ibadah): Tahlil susunan NU Online, Surah Yasin, Asmaul Husna, doa harian, dan imsakiyah Ramadhan dari jadwal salat kota. Ayat Al-Qur'an memakai teks Kemenag. Sumber teks ada di `flutter/tool/sumber`.
- **Level dan lencana** (Kalender, Rekap habit): 10 poin per habit/ibadah selesai, 100 per khatam. Lencana Pintu, Lentera, Kubah, Menara, Khatam, Hafiz, Lunas.

Diuji dengan 51 tes otomatis. Belum dicoba di emulator maupun HP.

## Versi 5.1

`Istiqomah-5.1.apk` memperbarui 5.0 tanpa menghapus data. Isinya: huruf Al-Qur'an LPMQ Isep Misbah (Kemenag) untuk semua teks Arab, mode per halaman tanpa unduhan huruf, Al-Ma'tsurat Sughro dan Kubro, wirid dan doa setelah salat fardhu sesuai PDF, pengingat Al-Ma'tsurat, hari puasa sunah untuk habit, dan catatan qadha. Salat yang belum masuk waktunya tidak bisa dicentang, dan dompet yang masih bersaldo tidak bisa dihapus. Pembaruan 5.0 ke 5.1 sudah dicoba di emulator Android 14: data utuh dan tidak ada galat. Belum dicoba di HP sungguhan.

## Versi 5.0 (Flutter)

Folder `flutter/` berisi versi 5.0 dengan fitur yang sama, dan APK-nya `Istiqomah-5.0.apk`. `Istiqomah.apk` adalah versi 4.2. Pembaruan dari 4.2 ke 5.0 sudah dicoba di emulator Android 14 dan datanya pindah utuh, tetapi belum di HP sungguhan. Buat cadangan sebelum memasang. Hasil dan cara memeriksanya ada di [docs/rencana-flutter.md](rencana-flutter.md).
