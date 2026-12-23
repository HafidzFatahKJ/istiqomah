# Rencana Istiqomah 4

Status: 4.0, 4.1, dan 4.2 selesai dibangun 14 Desember 2026 dan menunggu dicoba di HP.

## Keputusan

| Hal | Keputusan |
|---|---|
| Gaya | Pixel hanya untuk gambar dan ikon. Teks, angka, dan daftar memakai huruf biasa |
| Menu | Hari ini, Ibadah, Keuangan, Kalender, Lainnya |
| PnL dan uang | Dompet Trading terpisah. PnL mengubah saldonya. Uang masuk ke dompet harian lewat penarikan |
| Dompet harian | Dibuat sendiri, saldo awal diisi sendiri dan boleh 0. Saldo bisa disesuaikan |
| Kurs | Diunduh otomatis, bisa diubah. Hanya untuk perkiraan total. Penarikan memakai rupiah yang diterima |
| Keuangan | Pemasukan, pengeluaran, pindah dompet, batas belanja, target tabungan, utang piutang, sedekah, kalkulator zakat |
| Al-Qur'an per ayat | Tulisan Indonesia (Kemenag) dengan terjemah |
| Al-Qur'an per halaman | Mushaf Madinah sepenuhnya: 604 halaman, 15 baris |
| Font mushaf | Diunduh bertahap sekitar 66 KB per halaman, ada Unduh semua (39 MB). Sebelum itu memakai satu font Madinah |
| Fitur Al-Qur'an | Terakhir dibaca, cari surah, lompat juz dan halaman, khatam, simpan ayat dan catatan, murottal, latin, tafsir |
| Ayat hari ini | Acak dari seluruh Al-Qur'an, tetap sama sepanjang hari |
| Kategori habit | Ibadah, Kesehatan, Belajar, Kerja, Keuangan, Keluarga dan sosial, Rumah, Diri. Bisa ditambah, diubah, disembunyikan |
| Fitur lain | Habit dengan jumlah, dzikir dan tasbih, widget, jurnal, kiblat, kunci sidik jari |

## Tahap

1. **4.0:** desain dan menu baru, kategori, habit dengan jumlah, seluruh keuangan.
2. **4.1:** Al-Qur'an, ayat acak, khatam, murottal, tafsir, dzikir.
3. **4.2:** widget, jurnal, kiblat, kunci sidik jari.

Setiap tahap: tes otomatis, uji layar, APK, dicoba di HP, perbaikan, lalu lanjut ke tahap berikutnya.

## Anggapan

1. Data versi 3.3 tetap ada. PnL lama tidak mengubah saldo dompet Trading, karena saldo awalnya diisi pengguna saat dompet dibuat.
2. Kelompok Hidup sehat menjadi Kesehatan. Udzur hanya mengecualikan salat dan Ibadah.
3. Data keuangan tetap di HP dan ikut cadangan Excel. Format file naik ke versi 3, dan file lama tetap bisa dikembalikan.
4. Tetap ringan untuk HP dengan RAM di bawah 3 GB.

## Hasil dari hal yang belum pasti

1. Izin LPMQ Isep Misbah tidak bisa dipastikan. Huruf per ayat memakai Scheherazade New.
2. Huruf mushaf Madinah tidak disertakan di APK. Aplikasi mengunduhnya dari Quran Foundation. Tafsir dan murottal diambil dari EQuran.id.
3. Kerangka huruf seluruh 6.236 ayat sudah dicocokkan otomatis dengan teks Utsmani. Bedanya hanya di 10:96 dan 72:16, karena kebiasaan penulisan.
