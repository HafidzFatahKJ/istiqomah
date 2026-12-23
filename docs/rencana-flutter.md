# Rencana pindah ke Flutter (Istiqomah 5.0)

Status: tahap 1 sampai 6 selesai (15 Desember 2026), hasilnya `Istiqomah-5.0.apk`. Pembaruan dari 4.2 ke 5.0 sudah dicoba di emulator Android 14 dan datanya pindah utuh. Yang belum dicoba hanya hal yang butuh HP sungguhan (lihat bagian akhir).

## Aturan

1. Versi Flutter dibuat di folder baru `flutter/`. Folder `app/` dan `Istiqomah.apk` versi 4.2 tidak diubah sampai versi Flutter lengkap.
2. Fitur, tampilan, dan kata-kata sama dengan 4.2. Fitur baru menunggu setelah pindah.
3. Data tidak hilang. ID aplikasi (`id.rutinpips.app`) dan kunci tanda tangan tetap sama, sehingga 5.0 terpasang sebagai pembaruan. Data lama dibaca dari penyimpanan Capacitor, lalu disalin. Data lama tidak dihapus.
4. File cadangan Excel tetap versi 4 dan bisa dipakai bolak-balik antara 4.2 dan 5.0.
5. Setiap tahap selesai jika tesnya lolos dan hasilnya sama dengan versi lama.

## Yang dipakai ulang

| Bagian | Cara |
|---|---|
| Pengingat, adzan, notifikasi menetap, widget, kunci (Java) | Logikanya dipakai ulang. Penghubungnya diganti dari plugin Capacitor ke MethodChannel |
| Teks Al-Qur'an, dzikir, huruf, suara, gambar pixel | Data yang sama |
| Logika (hijriah, keuangan, pengingat, cadangan) | Ditulis ulang di Dart, lalu hasilnya dibandingkan dengan versi JavaScript memakai masukan yang sama |
| Tampilan Vue | Ditulis ulang menjadi widget Flutter |

## Tahap

| Tahap | Isi | Selesai jika |
|---|---|---|
| 1. Persiapan | Flutter SDK, proyek kosong, percobaan bagian berisiko | APK percobaan jadi dengan ID dan tanda tangan yang sama. Huruf Al-Qur'an tampil benar |
| 2. Logika dan data | Semua isi `src/lib`, pembacaan data 4.2, cadangan Excel | Hasil Dart sama dengan JavaScript, dan file Excel terbuka tanpa galat |
| 3. Kerangka dan Hari ini | Tema, menu, ikon pixel, panduan awal, habit, pengingat, suara | Pengingat lolos tes Android, dan layar cocok dengan 4.2 |
| 4. Keuangan dan Kalender | Dompet, catatan uang, PnL, rencana, kalender, rekap | Saldo sama dengan 4.2 untuk data yang sama |
| 5. Ibadah | Al-Qur'an, khatam, murottal, tafsir, dzikir, kiblat | Per ayat dan per halaman cocok dengan 4.2 |
| 6. Penutup | Jurnal, cadangan, pengaturan, kunci, widget | Pembaruan dari 4.2 ke 5.0 tidak mengubah data, lalu APK dikirim |

## Yang dicoba lebih dulu di tahap 1

1. **Huruf per halaman.** Flutter tidak menyediakan cara melepas huruf yang sudah dimuat. Membaca banyak halaman bisa menambah pemakaian memori. Ini perlu diukur karena targetnya HP dengan RAM di bawah 3 GB.
2. **Tulisan Arab Kemenag.** Tanda waqaf dan harakat harus tampil sama seperti di 4.2.
3. **Excel.** Rumus, format, dan daftar pilihan di cadangan harus tetap ada. Jika paket Dart tidak sanggup, pembuat filenya ditulis sendiri.
4. **Ukuran APK.** Kemungkinan lebih besar dari 7,6 MB karena mesin Flutter ikut di dalamnya. Angka pastinya diukur.

Jika salah satunya gagal, hasilnya dilaporkan dulu sebelum lanjut ke tahap 2.

## Unduhan

| Nama | Sumber | Ukuran |
|---|---|---|
| Flutter SDK 3.50.3 stable untuk Windows | storage.googleapis.com/flutter_infra_release | 1,87 GB (zip) |
| Mesin Android dan paket Flutter | storage.googleapis.com, pub.dev, maven.google.com, Maven Central | Belum diketahui, perkiraan beberapa ratus MB |
| Komponen Android SDK, jika diminta Flutter | dl.google.com | NDK r28c (28.2.13676358), 748 MB zip. Dibutuhkan Flutter untuk mengecilkan mesinnya di APK rilis |

Zip diperiksa dengan SHA-256 resmi `83e0f5179acbef95a2f01db609753820296834fb7b4e15907a425726fb9963b3` sebelum dibuka, lalu dipasang di folder lokal.

## Hasil percobaan tahap 1

1. **Huruf per halaman:** tampil sama dengan mushaf di 4.2. Flutter tidak membaca WOFF2 atau WOFF, jadi aplikasi mengunduh WOFF (sekitar 88 KB per halaman) dan mengubahnya menjadi TTF. Di mesin Flutter di laptop, memori bertambah sekitar 0,4 MB per halaman yang dibuka (120 halaman). Pengukuran di HP belum dilakukan.
2. **Tulisan Arab Kemenag:** tanda waqaf dan harakat tampil benar pada ayat contoh (2:255, 4:139, 7:196, 2:1). Pada huruf pengganti mushaf, nomor ayat memakai kurung hias karena Flutter tidak memasukkan nomor ke lingkaran U+06DD.
3. **Excel:** penulis dan pembaca ditulis sendiri di `lib/core/xlsx.dart`. File ujinya terbuka di Microsoft Excel, rumusnya terhitung, dan contoh cadangan 4.2 terbaca.
4. **APK:** 17,9 MB untuk HP 64-bit (arm64-v8a) dan 15,4 MB untuk HP 32-bit, lebih besar dari 4.2 (7,6 MB) karena mesin Flutter ikut di dalamnya. ID aplikasi dan tanda tangan sama dengan 4.2.
5. **Versi APK terpisah:** Flutter menambah 1000 atau 2000 pada versionCode untuk APK per jenis prosesor. Rilis akhir harus memakai satu cara penomoran yang tetap, karena Android menolak pembaruan dengan nomor lebih kecil.

## Hasil tahap 2

Isi `src/lib` yang berupa logika dan data sudah dipindah ke `flutter/lib/core/`, `lib/store.dart`, dan `lib/phone.dart`. Empat berkas yang melekat pada layar atau HP ikut tahapnya masing-masing: `pixel.js` (tahap 3), `murottal.js` (tahap 5), `device.js` dan `file.js` (tahap 6). Bagian Android untuk pengingat, kunci, dan widget dipasang di tahap 3 dan 6.

| Pemeriksaan | Hasil |
|---|---|
| Dart dibanding JavaScript 4.2 untuk 4 kumpulan data acak (habit, keuangan, pengingat, widget, khatam, gabung cadangan, sidik data) | Sama |
| Tanggal Hijriah tahun 1990 sampai 2079, dan juz untuk 6.236 ayat | Sama |
| Cadangan 4.2 dibaca 5.0, dan cadangan 5.0 dibaca 4.2 | Isinya sama |
| Cadangan 5.0 dibuka di Microsoft Excel | 0 galat rumus |
| Data 4.2 disalin sekali ke penyimpanan 5.0, data asli tetap utuh | Lolos di simulasi Android (Robolectric) |

Cara mengulang pemeriksaan, dari folder `flutter/`: `node tool/contoh.mjs`, `flutter test`, lalu `node tool/periksa.mjs`.

## Hasil tahap 3

Yang sudah berjalan di 5.0: tema terang dan gelap, menu, gambar pixel, panduan awal, Hari ini, habit, kategori, suara pengingat, menu Lainnya, pengaturan, dan kunci aplikasi. Formulir jurnal dan PnL dari layar Hari ini juga sudah ada. Pengaturan dan kunci dipindah lebih awal dari tahap 6 karena kota dan jam salat dipakai di sini.

Saat tahap 3 selesai, layar Ibadah, Keuangan, Kalender, Jurnal, dan Cadangan masih berisi keterangan sementara (`lib/views/soon.dart`).

| Pemeriksaan | Hasil |
|---|---|
| Pengingat dan penyimpanan di simulasi Android (Robolectric) | 8 dan 2 tes lolos |
| Tes Dart: logika, data, cadangan, gambar pixel, dan layar | 30 lolos |
| Gambar pixel dibanding 4.2 | Sama di setiap titik |
| Letak tulisan dibanding 4.2 di lebar 360 (Hari ini, Lainnya, Habit, Kategori, Suara, Pengaturan) | Lebar tulisan sama. Letaknya berbeda beberapa piksel, dan jarak yang berbeda lalu disesuaikan |
| Layar 320 dengan huruf 160%, 360 dengan huruf 200%, dan tablet 800 | Tidak ada tulisan yang keluar dari tempatnya |
| APK percobaan | 22,0 MB (64-bit) dan 19,7 MB (32-bit). ID dan tanda tangan sama dengan 4.2 |

Beda yang disengaja: keterangan kecil di Pengaturan dan Suara pengingat seragam 13 piksel (di 4.2 sebagian 15), area sentuh tautan lebih besar, dan tombol di judul pindah ke bawah saat huruf HP besar.

Belum diperiksa: notifikasi, adzan, pilih suara dari HP, sidik jari, dan kelancaran animasi di HP sungguhan.

Menyimpan gambar setiap layar ke `build/gambar`: jalankan `flutter test test/app_test.dart` dengan variabel lingkungan `GAMBAR=1`.

Catatan rilis: suara adzan dan lonceng sempat terbuang dari APK rilis karena dipanggil lewat nama. Sekarang dijaga oleh `res/raw/keep.xml`. Setiap rilis, pastikan `raw/adzan` dan `raw/lonceng` muncul di `aapt2 dump resources`. Tes Robolectric tidak memeriksa hal ini.

## Hasil tahap 4

Yang sudah berjalan di 5.0: Keuangan (Ringkasan, Riwayat, PnL, Rencana) dan Kalender (Masehi, Hijriah, lembar per tanggal, agenda, Rekap habit), dengan formulir catatan uang, dompet, target, utang piutang, kategori uang, dan agenda. Tombol "Catat belanja" di Hari ini sekarang membuka formulirnya.

| Pemeriksaan | Hasil |
|---|---|
| Saldo, total, dan semua tulisan di 6 halaman dibanding 4.2, dengan data contoh yang sama | Sama |
| Letak tulisan dibanding 4.2 di lebar 360 | Bergeser sekitar 10 piksel ke atas secara merata |
| Tes Dart: logika, data, cadangan, gambar pixel, dan layar | 34 lolos |
| Layar 320 dengan huruf 160%, 360 dengan huruf 200%, dan tablet 800 | Tidak ada tulisan yang keluar dari tempatnya |

Beda yang disengaja: pemilih tanggal memakai kalender dalam bahasa Indonesia (di 4.2 bawaan WebView), dan nama yang kosong diberi pesan "Nama belum diisi."

Belum diperiksa: pemilih tanggal, usapan ganti bulan, dan pengingat agenda serta jatuh tempo di HP sungguhan.

## Hasil tahap 5

Yang sudah berjalan di 5.0: Ibadah, Al-Qur'an per ayat dan per halaman, target khatam, ayat tersimpan dengan catatan, murottal, tafsir, dzikir dan tasbih, serta arah kiblat.

| Pemeriksaan | Hasil |
|---|---|
| Berkas Al-Qur'an dan dzikir dibanding 4.2 | Sama persis |
| Tulisan di 8 tampilan (daftar surah, juz, simpanan, Surah Al-A'la, tasbih, 3 dzikir) dibanding 4.2 | Sama |
| Ibadah dibanding 4.2 | Tulisan sama sampai jam salat. Jamnya berbeda karena 4.2 di browser mengunduh jadwal baru |
| Pemotongan paragraf tafsir untuk 400 ayat (surah 2, 18, 112) | Sama |
| Tes Dart | 40 lolos |
| Tes Android (Robolectric) | 11 lolos, termasuk sudut kompas |
| Layar 320 dengan huruf 160%, 360 dengan huruf 200%, dan tablet 800 | Tidak ada tulisan yang keluar dari tempatnya |
| APK uji | 22,9 MB (64-bit) dan 20,6 MB (32-bit). ID dan tanda tangan sama dengan 4.2 |

Beda yang disengaja:

- Ayat yang dituju tampil tepat di atas layar, dan surah panjang disusun seperlunya supaya ringan.
- Pesan galat murottal tampil di atas menu, bukan di ujung surah.
- Murottal berhenti sementara saat ada telepon atau earphone dicabut.
- Huruf mushaf diunduh dalam bentuk WOFF, sekitar 85 KB per halaman dan 50 MB untuk semuanya (di 4.2 sekitar 66 KB dan 39 MB). Huruf yang sudah diunduh di 4.2 tidak terbawa dan perlu diunduh lagi.

Belum diperiksa di HP sungguhan: suara murottal dan sambungan antar ayat, kompas, izin dan pencarian lokasi, getaran, unduhan huruf, serta pemakaian memori saat membaca banyak halaman.

## Hasil tahap 6

Jurnal, Cadangan, dan widget sudah dipindah, jadi semua layar 4.2 sudah ada di 5.0. `lib/views/soon.dart` dihapus.

| Pemeriksaan | Hasil |
|---|---|
| Tulisan di Lainnya, Jurnal (2 bulan), dan Cadangan dibanding 4.2 | Sama, kecuali nomor versi |
| Tes Dart | 44 lolos |
| Tes Android (Robolectric) | 16 lolos |
| Cadangan 5.0 dibaca 4.2 | 4 file terbaca sama |
| Semua kumpulan data contoh 4.2 disalin ke penyimpanan 5.0 | Sama persis, data asli tetap utuh |
| Nama widget, penerima pengingat, ID, dan tanda tangan di kedua APK | Sama |
| Layar 320 dengan huruf 160%, 360 dengan huruf 200%, dan tablet 800 | Tidak ada tulisan yang keluar dari tempatnya |

APK akhir: satu berkas untuk HP 32-bit dan 64-bit, 41,1 MB, versionCode 9 (4.2 memakai 8). SHA-256 `31635dd329036a37208f6e26e49c0131fb9208cfb36fd2d22e4e829240058889`. Cara membuatnya: `flutter build apk --release --target-platform android-arm,android-arm64`. Jangan memakai `--split-per-abi` untuk rilis, karena nomornya menjadi 1000-an dan pembaruan berikutnya dari berkas tunggal akan ditolak Android.

Beda yang disengaja:

- File Excel dibuat dan dibaca di proses terpisah supaya layar tidak macet.
- Pemilih file juga menerima jenis file umum, karena sebagian aplikasi penyimpanan tidak mengenali jenis Excel.
- Jika pengingat gagal dipasang setelah pemulihan, pesannya tidak lagi menyebut data tidak berubah.


## Uji di emulator

Emulator Android 14 (Pixel, 720x1520). 5.0 berjalan lewat penerjemah arm64, jadi kecepatannya tidak mewakili HP sungguhan.

| Pemeriksaan | Hasil |
|---|---|
| Pasang 4.2, isi data contoh (termasuk emoji, tanda kutip, dan tulisan Arab di jurnal), pasang widget | Berjalan |
| Pasang 5.0 di atas 4.2 | Diterima sebagai pembaruan, tanggal pasang pertama tetap |
| 15 kumpulan data dibanding 4.2 | Sama persis. Data asli 4.2 tetap utuh. Yang berubah hanya catatan versi pengingat dan jam pembaruan data online |
| Widget di layar utama | Tetap ada, isinya benar, mengetuknya membuka aplikasi |
| Pengingat Dzuhur dengan aplikasi tertutup | Muncul tepat 11.48 dengan suara adzan. Tombol "Sudah salat" mencentang Dzuhur, widget pindah ke Ashar |
| HP dinyalakan ulang | Pengingat Ashar terpasang lagi, widget diperbarui |
| Buat cadangan lalu Bagikan | Nama file benar. Ditutup tanpa memilih: tanggal cadangan tidak berubah. File dari HP terbaca sama oleh 4.2 |
| Pemilih file | File yang bukan cadangan ditolak. Cadangan contoh: ringkasan benar, Ganti semua berhasil, Batalkan mengembalikan data seperti semula |
| Al-Qur'an per ayat dan per halaman | Huruf mushaf terunduh dan tampil benar. 60 halaman dibuka berturut-turut tanpa error |
| Murottal | Berbunyi dan pindah ayat sendiri. Berhenti sebentar saat ada telepon, lalu lanjut |
| Arah kiblat | Izin lokasi diminta. Dari Bandung: 295°, sekitar 8.031 km. Petunjuk putar mengikuti kompas |
| Kunci aplikasi | Meminta kunci layar HP saat dibuka |
| Hari ini, Ibadah, Dzikir, Keuangan, Kalender | Tampil normal, tidak ada error di log |
| Memori setelah membuka 60 halaman mushaf | Sekitar 190 sampai 260 MB. 4.2 memakai sekitar 80 MB ditambah sekitar 180 MB proses WebView terpisah |

Temuan yang sudah diperbaiki: setelah ada ketukan dari keyboard fisik, Android memberi bayangan gelap tipis ke seluruh layar aplikasi. Penyebabnya penanda fokus bawaan Android di tampilan Flutter. Penanda itu dimatikan di `MainActivity.kt`.

Yang perlu HP sungguhan: kompas asli, getaran, suara di pengeras HP, sidik jari, dan kecepatan di HP dengan RAM di bawah 3 GB.
