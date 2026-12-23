# PRD Istiqomah 4.0

| | |
|---|---|
| Status | Tahap 4.0 dibangun 14 Desember 2026. Pemasangan dan notifikasi masih perlu diuji di HP |
| Tanggal | 14 Desember 2026 |
| Platform | Android 8 ke atas |
| Versi sekarang | 4.0 |
| Lampiran | [contoh-cadangan-istiqomah.xlsx](contoh-cadangan-istiqomah.xlsx) |

> Bagian 1 sampai 16 ditulis untuk versi 3. Untuk menu, gaya, dan keuangan, yang berlaku adalah bagian 17. Gambar rancangan di bagian 5 dan 6 masih tampilan versi 3.0. Tahap berikutnya ada di [rencana-4.md](rencana-4.md).

## 1. Ringkasan

Istiqomah membantu pengguna menjaga salat, ibadah harian, dan kebiasaan sehat, serta mencatat satu angka PnL per hari. Versi 3.0 menambah tiga hal:

1. **Gaya pixel bertema Arab** untuk seluruh tampilan.
2. **Cadangan Excel** yang bisa dibuka, dibaca, dan dipulihkan.
3. **Alur yang lebih mudah**, dengan panduan awal, urungkan, dan pesan yang jelas.

### Masalah yang diselesaikan

| Masalah | Jawaban |
|---|---|
| Ibadah harian mudah terlewat tanpa disadari | Checklist harian dan rekap bulanan |
| Lupa mencentang membuat catatan tidak akurat | Hari sebelumnya bisa dilengkapi |
| Streak putus karena udzur terasa tidak adil | Hari udzur tidak dihitung |
| Data hilang saat HP rusak atau aplikasi dihapus | Cadangan Excel dan pemulihan |
| Jurnal trading terlalu rumit | Satu total untung atau rugi per hari |

### Pengguna utama

Muslim yang memakai HP Android, ingin rutin beribadah dan hidup sehat, dan sesekali mencatat hasil trading. Aplikasi dipakai beberapa kali sehari, masing-masing kurang dari satu menit, sering dengan satu tangan.

### Ukuran keberhasilan

| Ukuran | Target |
|---|---|
| Mencentang satu salat sejak aplikasi terbuka | 1 ketukan |
| Mencatat PnL dari tab Hari ini | Paling lama 15 detik |
| Membuat cadangan dari tab Hari ini | Paling banyak 4 ketukan |
| Cadangan lalu pulihkan di HP kosong | Semua data sama persis |

Ukuran ini diuji langsung. Aplikasi tidak mengirim data pemakaian.

### Di luar cakupan 3.0

Sambungan MT5 atau Exness, akun dan sinkronisasi cloud, arah kiblat, isi Al-Qur'an, fitur sosial, dan versi iPhone.

## 2. Daftar fitur

Prioritas: **P0** wajib, **P1** penting, **P2** setelah 3.0.

| ID | Fitur | Prioritas | Status |
|---|---|---|---|
| F01 | Checklist salat 5 waktu | P0 | Ada, ganti tampilan |
| F02 | Checklist ibadah dan hidup sehat | P0 | Ada, ganti tampilan |
| F03 | Melengkapi hari sebelumnya | P0 | Ada |
| F04 | Penanda udzur | P0 | Ada |
| F05 | Streak per habit | P0 | Ada |
| F06 | Tambah, ubah, dan hapus habit | P0 | Ada |
| F07 | Ide habit siap pakai | P1 | Ada |
| F08 | Pengingat per habit | P0 | Ada |
| F09 | Rekap bulanan dan kalender | P0 | Ada, ganti tampilan |
| F10 | PnL harian, kalender, dan total bulanan | P0 | Ada, ganti tampilan |
| F11 | Tanggal Hijriah perkiraan | P1 | Ada |
| F12 | Gaya pixel Arab, tema Siang dan Malam | P0 | Baru |
| F13 | Ekspor cadangan Excel | P0 | Baru |
| F14 | Pulihkan dari Excel, dengan pratinjau | P0 | Baru |
| F15 | Batalkan pemulihan terakhir | P0 | Baru |
| F16 | Pengingat membuat cadangan | P1 | Baru |
| F17 | Panduan awal 3 langkah | P1 | Baru |
| F18 | Urungkan hapus habit dan hapus PnL | P1 | Baru |
| F19 | Jadwal salat Kemenag dan pengingat otomatis menurut kota | P1 | Ada di 3.1, lihat bagian 15 |
| F20 | Widget layar utama | P2 | Nanti |
| F21 | Kalender Masehi dan Hijriah | P0 | Ada di 3.1 |
| F22 | Agenda pribadi dengan pengingat | P1 | Ada di 3.1 |
| F23 | Data internet diperbarui otomatis | P0 | Otomatis sejak 3.2 |
| F24 | Libur nasional dan cuti bersama | P1 | Ada di 3.1 |
| F25 | Ayat hari ini | P1 | Ada di 3.1 |
| F26 | Penjelasan lengkap saat tanggal diketuk | P0 | Baru di 3.2 |
| F27 | Ringkasan bulan dan perbandingan dengan bulan lalu | P1 | Baru di 3.2 |
| F28 | Animasi pixel dengan pilihan Lengkap dan Ringan | P1 | Baru di 3.2 |
| F29 | Ringan untuk HP dengan RAM di bawah 3 GB | P0 | Baru di 3.2 |
| F30 | Notifikasi adzan untuk salat dan lonceng untuk habit | P0 | Baru di 3.3 |
| F31 | Notifikasi menetap sampai dikerjakan | P0 | Baru di 3.3 |
| F32 | Suara pengingat diatur satu per satu, termasuk file sendiri | P0 | Baru di 3.3 |

## 3. Alur

### Peta aplikasi

```
Istiqomah
|
+-- Hari ini
|   +-- Kota, sambungan --> Pengaturan
|   +-- Kemajuan, salat berikutnya
|   +-- Salat 5 waktu, berhalangan
|   +-- Ibadah, hidup sehat
|   +-- Ayat, PnL hari ini
|
+-- Kalender (Masehi / Hijriah)
|   +-- Ketuk tanggal --> Penjelasan
|       +-- Libur, hari besar, puasa
|       +-- Habit --> Hari ini
|       +-- PnL, agenda
|       +-- Jadwal salat
|
+-- Rekap
|   +-- Rata-rata, bulan lalu
|   +-- Kalender --> Hari ini
|
+-- PnL
|   +-- Total, kalender, form
|
+-- Habit
|   +-- Daftar, ide, form
|
+-- Pengaturan (dari Hari ini)
    +-- Jadwal salat, pengingat
    +-- Cadangan data
    +-- Tampilan, internet
```

### Pemakaian pertama

```
[1] Pilih habit
     |
     v
[2] Pilih kota (boleh dilewati)
     |    jam salat dan pengingat
     v
[3] Cara pakai, lalu Mulai
     |
     +--> punya cadangan? Kembalikan
     v
Hari ini
```

Pengguna versi lama tidak melihat panduan ini dan datanya tetap ada.

### Pemakaian harian

```
Buka --> Hari ini
           |
           +--> ketuk pintu salat
           |      ketuk lagi = batal
           |
           +--> ketuk habit
           |
           +--> lupa kemarin?
           |      [<] lalu centang
           |
           +--> PnL: Catat
                  Untung/Rugi
                  angka --> Simpan
```

### Cadangan dan pemulihan

```
Pengaturan --> Cadangan
             |
   +---------+---------+
   v                   v
Buat cadangan       Pulihkan
   |                   |
   v                   v
File .xlsx          Pilih file
   |                   |
   v                   v
Bagikan ke          File valid?
Drive, WA, dll.     |        |
                  tidak      ya
                    v        v
                  Pesan   Pratinjau
                  error      |
                             v
                      Gabungkan atau
                      Ganti semua
                             |
                             v
                      Selesai, bisa
                      dibatalkan
```

## 4. Logika

### Istilah

| Istilah | Arti |
|---|---|
| Dijadwalkan | Tanggal berada di antara `mulai` dan sebelum `diarsipkan`, dan harinya termasuk `hari` habit |
| Dihitung | Dijadwalkan, dan tanggal itu bukan udzur. Kelompok `sehat` tetap dihitung saat udzur |
| Hari | Pukul 00.00 sampai 23.59 menurut zona waktu HP |

### Aturan habit

1. **Persentase hari** = habit dihitung yang selesai / semua habit yang dihitung. Jika tidak ada yang dihitung, kalender tidak menampilkan persen.
2. **Streak** dihitung mundur dari hari ini:
   - selesai: tambah 1;
   - dihitung tetapi tidak selesai: berhenti, kecuali hari ini;
   - tidak dihitung: dilewati tanpa memutus.
3. **Rekap bulan** = jumlah selesai / jumlah dihitung, hanya sampai hari ini. Habit yang tetap dikerjakan saat udzur masuk ke keduanya.
4. **Isya setelah tengah malam:** pengguna membuka hari sebelumnya lalu mencentangnya. Aplikasi tidak memindahkan centang otomatis.
5. **Menghapus habit** hanya mengarsipkannya. Rekap lama tidak berubah.
6. **Mengubah hari habit** berlaku juga untuk rekap lama, karena riwayat jadwal tidak disimpan. Form menampilkan keterangan ini.
7. Salat 5 waktu tidak bisa dihapus atau diganti namanya. Hanya jam pengingatnya yang bisa diubah.
8. Tanggal di masa depan tidak bisa diisi.

### Aturan PnL

1. Satu tanggal hanya punya satu catatan. Menyimpan lagi berarti mengganti.
2. Pengguna memilih Untung atau Rugi lalu mengisi angka tanpa tanda minus.
3. Angka dibulatkan ke 2 desimal untuk USD dan USC, atau tanpa desimal untuk IDR.
4. Total bulan = jumlah semua catatan bulan itu. Nilai 0 bukan hari untung maupun rugi.
5. Mengganti mata uang hanya mengganti label, tanpa konversi.
6. PnL tidak dihubungkan dengan ibadah: tidak ada skor gabungan atau perbandingan keduanya.

### Membaca angka PnL

| Ketikan | USD, USC | IDR |
|---|---|---|
| `7,25` | 7,25 | Ditolak |
| `7.25` | 7,25 | Ditolak |
| `1.000` | 1.000 | 1.000 |
| `1.250,50` | 1.250,50 | Ditolak |
| `-5` atau `abc` | Ditolak | Ditolak |

Pemisah terakhir yang diikuti 1 atau 2 angka dianggap desimal. Hasil bacaan selalu tampil di bawah kolom, misalnya `= -7,25 USD`, sebelum disimpan.

### Pengingat

- Satu pengingat per habit, berulang pada hari yang dipilih. Pengingat salat mengikuti jadwal kota.
- Izin notifikasi baru diminta saat ada pengingat pertama. Jika ditolak, muncul petunjuk membuka pengaturan HP.
- Mengubah, menghapus, atau mengembalikan data menjadwalkan ulang semua pengingat.
- Habit yang sudah dicentang atau tidak dihitung hari itu tidak diingatkan.
- Pengingat cadangan (F16) muncul di tab Hari ini jika sudah 14 hari sejak cadangan terakhir dan ada data baru. Menutupnya menunda 7 hari.

Rincian suara dan notifikasi menetap ada di bagian 16.

## 5. Gaya pixel Arab

### Arah

Tampilannya seperti game 16-bit yang berlatar kota tua Arab: masjid berkubah, menara, pohon kurma, gurun, ubin bintang, dan pintu kayu berpaku emas. Elemen khasnya adalah **lima pintu salat**. Pintu yang belum dikerjakan tertutup. Saat dicentang, pintunya terbuka dan memperlihatkan langit pada waktu salat itu.

![Tab Hari ini, Rekap, dan PnL](mockup/layar-utama.png)

### Warna

| Peran | Siang | Malam |
|---|---|---|
| Latar | `#F2DFB8` pasir | `#12183F` langit malam |
| Kartu | `#FFF6DF` gading | `#1D2659` biru tua |
| Teks | `#1C2350` (11,4:1) | `#F7E9C6` (11,8:1) |
| Teks sekunder | `#5B5570` (5,4:1) | `#B3B5D6` (7,1:1) |
| Aksen | `#0F6B78` toska (4,7:1) | `#5FD0CF` toska muda (7,7:1) |
| Garis hias | `#D8981C` emas | `#F2BD45` emas |
| Untung | `#1F6B3A` (5,0:1) | `#7FDC9A` (8,6:1) |
| Rugi, hapus | `#A8321F` (5,1:1) | `#FF9B84` (7,0:1) |

Angka dalam kurung adalah kontras terendah terhadap latar atau kartu. Semuanya di atas batas 4,5:1. Emas hanya untuk hiasan, bukan teks. Tema mengikuti pengaturan HP dan bisa diubah manual.

### Huruf dan ukuran

| Elemen | Ukuran |
|---|---|
| Huruf | Jersey 15, disertakan di aplikasi |
| Judul layar | 32 px |
| Judul kartu | 25 px |
| Isi | 22 px |
| Menu, label pintu, nama hari, dan tanggal | 19 px |
| Angka di dalam kalender | 18 px, ukuran terkecil |
| Angka PnL utama | 50 px |
| Target sentuh | Minimal 48 x 48 px. Kotak kalender 44 x 50 px karena harus muat 7 kolom |

Jersey 15 lebih kecil dari huruf biasa pada ukuran yang sama, sehingga angkanya dibuat lebih besar. Huruf ini dipilih karena 2, 5, 6, 7, dan 8 mudah dibedakan. Huruf pixel lain yang dicoba membuat 5, 2, dan S terlihat hampir sama, sehingga berisiko untuk angka PnL.

### Gambar pixel

| Gambar | Ukuran asli | Tampil | Keterangan |
|---|---|---|---|
| Pemandangan | 300 x 62, dipotong selebar layar | 2x | Hanya di tab Hari ini. Langitnya mengikuti jam HP |
| Pintu salat | 20 x 30 | 3x | Tertutup, terbuka, atau udzur |
| Ubin bintang | 16 x 16 | 1x dan 3x | Garis pembatas dan hari 100% di kalender |
| Ikon menu | 10 x 10 | 3x | Pintu, kalender, koin dinar, lentera |

**Pintu**

| Keadaan | Gambar |
|---|---|
| Belum | Pintu kayu tertutup |
| Selesai | Pintu terbuka, langit sesuai waktu salat |
| Udzur | Pintu tertutup dan diredupkan, dengan label Udzur |

**Langit pemandangan**

| Jam HP | Langit |
|---|---|
| 04.00-05.59 | Subuh |
| 06.00-14.59 | Siang |
| 15.00-17.29 | Sore |
| 17.30-18.59 | Senja |
| 19.00-03.59 | Malam berbintang |

Langit hanya hiasan dan **bukan penanda masuk waktu salat**.

### Aturan pembuatan

1. Semua gambar dibuat dari kode, lalu diperbesar dengan kelipatan bulat supaya pixel tetap tajam.
2. Tulisan adalah teks asli, bukan gambar, sehingga bisa diperbesar dan dibacakan TalkBack.
3. Sudut kotak bertingkat satu pixel. Tidak ada sudut bulat, bayangan halus, atau gradasi halus.
4. Nama habit yang panjang turun ke baris baru, tidak dipotong.
5. Status tidak hanya dibedakan oleh warna. Selalu ada gambar, tanda `+` atau `-`, atau kata.
6. Animasi bergerak per langkah seperti gim pixel. Daftarnya ada di bagian 15.
7. Tidak ada gambar manusia, hewan, atau wajah. Tidak ada ayat atau lafaz yang dijadikan hiasan, dan masjidnya bukan tiruan masjid tertentu.

## 6. Rancangan layar

Contoh layar bisa dibuka di browser lewat [mockup/index.html](mockup/index.html). Datanya contoh, dan tombolnya belum berfungsi.

### Hari ini, Rekap, dan PnL

![Tab Hari ini, Rekap, dan PnL](mockup/layar-utama.png)

- **Hari ini:** pemandangan, tanggal, lima pintu salat, udzur, ibadah, hidup sehat, lalu PnL.
- **Rekap:** angka di bawah tanggal adalah persentase. Hari 100% berubah menjadi ubin bintang. Mengetuk tanggal membuka hari itu.
- **PnL:** total bulan, tombol catat, dan kalender. Angka di kalender dibulatkan. Daftar catatan lengkap ada di bawahnya.

### Form PnL, Habit, dan Cadangan

![Form PnL dan pesan gagal, tab Habit, dan layar Cadangan](mockup/layar-lain.png)

- **Form PnL:** pilih Untung atau Rugi, lalu isi angka. Hasil bacaannya tampil sebelum disimpan.
- **Pesan gagal:** menyebut sheet, baris, penyebab, dan keadaan data di HP.
- **Habit:** pengingat, ide habit, Cadangan, dan Tampilan. Habit yang kelompoknya kosong menampilkan "Belum ada habit" dan tombol Pilih dari ide.
- **Cadangan:** buat file, lalu pratinjau isi file sebelum dipulihkan.

### Tema Malam

![Tab Hari ini dengan tema Malam, kelima pintu terbuka](mockup/tema-malam.png)

## 7. Kemudahan pakai

| Prinsip | Penerapan |
|---|---|
| Langsung berguna | Aplikasi terbuka di Hari ini, dan salat berada paling atas |
| Satu tangan | Menu dan tombol utama di bagian bawah |
| Tidak takut salah | Centang bisa dibatalkan. Hapus habit dan PnL punya tombol Urungkan selama 6 detik |
| Bahasa sehari-hari | "Simpan", "Pulihkan", "Lupa dicentang?", tanpa istilah teknis |
| Tidak menghakimi | Hari kosong hanya ditampilkan apa adanya, tanpa teguran |
| Pesan yang menolong | Setiap kegagalan menyebut penyebab dan langkah berikutnya |

### Aksesibilitas

- Gambar pixel disembunyikan dari TalkBack. Tombol dibacakan sebagai, misalnya, "Subuh, selesai".
- Tampilan tetap bisa dipakai pada ukuran huruf sistem 200%.
- Semua kolom punya label yang terlihat, dan pesan error dibacakan otomatis.

### Contoh teks

| Situasi | Teks |
|---|---|
| Semua selesai | Alhamdulillah, semuanya selesai. |
| Habit dihapus | Habit dihapus. [Urungkan] |
| Cadangan berhasil | Cadangan dibuat. Simpan di Google Drive agar aman jika HP rusak. |
| File salah | File ini bukan cadangan Istiqomah. Pilih file yang namanya diawali istiqomah-cadangan. |
| Baris salah | Sheet PnL baris 7: tanggal tidak terbaca. Perbaiki lalu pilih file lagi. Data di HP tidak berubah. |

## 8. Cadangan Excel

Contoh lengkapnya ada di [contoh-cadangan-istiqomah.xlsx](contoh-cadangan-istiqomah.xlsx).

**Nama file:** `istiqomah-cadangan-2026-12-14-1500.xlsx`

### Sheet

| Sheet | Isi | Dibaca saat pemulihan |
|---|---|---|
| Petunjuk | Cara membaca dan mengubah file | Tidak |
| Info | Identitas dan versi format | Ya |
| Habit | Daftar habit, termasuk yang diarsipkan | Ya |
| Centang | Satu baris per habit selesai per tanggal | Ya |
| Udzur | Satu baris per tanggal | Ya |
| PnL | Satu baris per tanggal | Ya |
| Agenda | Satu baris per acara. Baru di versi format 2 | Ya |
| Rekap | Ringkasan bulanan dengan rumus | Tidak |

### Info

| kunci | Contoh nilai | Aturan |
|---|---|---|
| format | `istiqomah-backup` | Harus sama persis |
| versi_format | `2` | Ditolak jika lebih baru dari yang dikenal aplikasi |
| versi_aplikasi | `3.3` | Keterangan saja |
| diekspor_pada | `2026-12-14T15:00:00+07:00` | Waktu ISO 8601 |
| mata_uang | `USD` | USD, IDR, atau USC |

### Habit

| Kolom | Tipe | Wajib | Aturan |
|---|---|---|---|
| id | Teks | Ya | Unik. Baris `subuh`, `dzuhur`, `ashar`, `maghrib`, dan `isya` harus ada |
| nama | Teks | Ya | 1 sampai 60 karakter |
| kelompok | Teks | Ya | `salat`, `ibadah`, atau `sehat` |
| hari | Teks | Ya | `Sen,Sel,Rab,Kam,Jum,Sab,Min`, minimal satu |
| jam | Teks | Tidak | `HH:MM`, 24 jam |
| mulai | Tanggal | Ya | Tidak boleh setelah hari ini |
| diarsipkan | Tanggal | Tidak | Tidak boleh sebelum `mulai` |

### Centang

| Kolom | Tipe | Wajib | Aturan |
|---|---|---|---|
| tanggal | Tanggal | Ya | Tidak boleh setelah hari ini |
| id_habit | Teks | Ya | Harus ada di sheet Habit |
| nama_habit | Teks | Tidak | Untuk dibaca manusia, diabaikan saat pemulihan |
| kelompok | Teks | Tidak | Dipakai rumus Rekap, diabaikan saat pemulihan |

### Udzur dan PnL

| Sheet | Kolom | Tipe | Wajib | Aturan |
|---|---|---|---|---|
| Udzur | tanggal | Tanggal | Ya | Unik, tidak boleh setelah hari ini |
| PnL | tanggal | Tanggal | Ya | Unik, tidak boleh setelah hari ini |
| PnL | jumlah | Angka | Ya | Positif untung, negatif rugi |
| PnL | catatan | Teks | Tidak | Maksimal 200 karakter |

### Agenda

| Kolom | Tipe | Wajib | Aturan |
|---|---|---|---|
| id | Teks | Ya | Unik |
| tanggal | Tanggal | Ya | Boleh di masa depan |
| judul | Teks | Ya | 1 sampai 80 karakter |
| jam | Teks | Tidak | `HH:MM`, 24 jam |

File versi format 1 tetap bisa dipulihkan tanpa agenda.

Tanggal disimpan sebagai tanggal Excel dengan tampilan `yyyy-mm-dd`. Aplikasi juga menerima teks `2026-12-14`, serta tanggal dan jam yang tersimpan sebagai angka Excel. Teks yang diawali `=`, `+`, `-`, atau `@` disimpan sebagai teks biasa, bukan rumus.

### Aturan pemulihan

1. Seluruh file diperiksa dulu. Jika ada satu baris salah, tidak ada data yang diubah.
2. Pratinjau menampilkan jumlah habit, centang, udzur, dan PnL, serta rentang tanggalnya.
3. Pengguna memilih salah satu:

| | Gabungkan | Ganti semua |
|---|---|---|
| Cocok untuk | Melengkapi data di HP | HP baru |
| Habit dengan id sama | Versi HP dipertahankan, dengan tanggal mulai yang paling awal | Memakai file |
| Centang dan udzur | Digabung tanpa duplikat | Memakai file |
| PnL tanggal sama | Versi HP dipertahankan | Memakai file |
| Data yang hanya ada di HP | Tetap ada | Dihapus |

4. Gabungkan ditolak jika kedua sisi punya PnL dengan mata uang berbeda.
5. Sebelum mengubah apa pun, aplikasi menyimpan salinan data lama. Tombol **Batalkan pemulihan** tersedia sampai pemulihan berikutnya.
6. Pengaturan tema tidak ikut dicadangkan.

## 9. Teknis

| Bagian | Pilihan |
|---|---|
| Aplikasi | Vue 3 dan Capacitor, melanjutkan kode 2.0 |
| Penyimpanan | Capacitor Preferences, satu dokumen JSON |
| Gambar dan huruf | Canvas dari `pixel.js`, huruf Jersey 15 (lisensi OFL) |
| Excel | `exceljs`, dimuat hanya saat Cadangan dibuka |
| Simpan dan bagikan file | `@capacitor/filesystem` dan `@capacitor/share` |
| Identitas aplikasi | Tetap `id.rutinpips.app` supaya bisa memperbarui versi 2.0 |

### Struktur data di HP

```
habits   [{ id, title, group, days, time, created, archived }]
log      { "2026-12-14": ["subuh", "ibadah-01"] }
excused  { "2026-12-05": true }
pnl      { "2026-12-14": { amount: -7.25, note: "" } }
currency "USD"
settings { theme, lastBackup, snoozeBackup, onboarded }   <- baru
```

### Syarat non-fungsional

- Semua fitur utama berjalan tanpa internet. Fitur Online dijelaskan di bagian 15.
- Data pribadi tidak dikirim ke mana pun, kecuali saat pengguna membagikan file cadangan sendiri.
- File cadangan tidak dienkripsi. Layar Cadangan memberi tahu hal ini karena isinya mencakup PnL.
- Aplikasi siap dipakai dalam 2 detik di HP kelas menengah.
- Ekspor data 3 tahun dengan 15 habit (sekitar 16.000 centang) selesai dalam 10 detik.

## 10. Kasus khusus

| Kasus | Perilaku |
|---|---|
| Aplikasi terbuka melewati tengah malam | Pindah ke hari baru, kecuali pengguna sedang melihat hari lain |
| Zona waktu HP berubah | Catatan lama tetap pada tanggalnya |
| Tanggal HP dimundurkan | Data tidak dihapus. Tanggal yang dianggap masa depan tidak bisa diubah |
| Habit dihapus pada hari dibuat | Tidak muncul di rekap |
| Pengguna membatalkan menu Bagikan | Tidak dicatat sebagai cadangan berhasil |
| Penyimpanan penuh | Data lama tetap aman dan muncul pesan gagal menyimpan |
| File Excel diubah di Google Sheets | Diterima selama sheet, kolom, dan isinya valid |

## 11. Kriteria diterima

| ID | Kriteria |
|---|---|
| A01 | Memperbarui dari 2.0 ke 3.0 tidak menghilangkan habit, centang, udzur, atau PnL |
| A02 | Ekspor, hapus data, lalu Ganti semua menghasilkan data yang sama persis |
| A03 | Memulihkan file yang sama dua kali dengan Gabungkan tidak menambah apa pun |
| A04 | File dengan satu baris salah ditolak, menyebut sheet dan nomor baris, dan data HP tidak berubah |
| A05 | Batalkan pemulihan mengembalikan data persis seperti sebelumnya |
| A06 | File cadangan terbuka di Excel tanpa peringatan dan Rekap tanpa error |
| A07 | Udzur tidak memutus streak salat dan ibadah, dan tidak memengaruhi kelompok sehat |
| A08 | Semua contoh pada tabel Membaca angka PnL sesuai |
| A09 | Tidak ada gulir ke samping pada lebar 360 px, termasuk dengan huruf 200% |
| A10 | Semua tombol bisa dipakai dengan TalkBack dan dibacakan dengan jelas |
| A11 | Pengingat muncul di HP sungguhan pada hari dan jam yang dipilih |

## 12. Tahapan

| Tahap | Isi | Selesai jika |
|---|---|---|
| 1 | Gaya pixel Arab pada semua layar | A07, A08, A09 |
| 2 | Ekspor dan pemulihan Excel | A02 sampai A06 |
| 3 | Panduan awal, urungkan, pengingat cadangan | Alur bagian 3 berjalan |
| 4 | APK 3.0 dan uji di HP | A01, A10, A11 |

## 13. Risiko

| Risiko | Penanganan |
|---|---|
| Huruf pixel melelahkan atau sulit dibaca | Isi minimal 22 px, teks singkat, dan uji di HP dengan huruf 200% |
| Android menunda pengingat demi menghemat baterai | Uji di HP pengguna dan sediakan petunjuk mematikan pembatasan baterai |
| Pengguna lupa mencadangkan | Pengingat setiap 14 hari |
| Kunci penandatangan APK hilang sehingga tidak bisa memperbarui | Simpan salinan `debug.keystore` di tempat aman |

## 14. Yang perlu disetujui

| No | Keputusan | Usulan |
|---|---|---|
| 1 | Gaya tampilan | Pixel 16-bit bertema Arab, dengan lima pintu salat |
| 2 | Tema | Siang dan Malam, mengikuti pengaturan HP |
| 3 | Letak Cadangan | Di tab Habit |
| 4 | Data yang sama saat Gabungkan | Versi HP dipertahankan |
| 5 | Jadwal salat otomatis | Dibangun di 3.1 |

## 15. Kalender, internet otomatis, dan animasi (3.2)

### Kalender

| | Masehi | Hijriah |
|---|---|---|
| Susunan | Bulan Masehi | Bulan Hijriah |
| Angka besar | Tanggal Masehi | Tanggal Hijriah |
| Angka kecil | Tanggal Hijriah | Tanggal dan bulan Masehi |

1. Tanggal merah dipakai untuk Minggu, libur nasional, dan cuti bersama.
2. Penanda di bawah tanggal: merah untuk libur, emas untuk hari besar Islam, toska untuk agenda. Garis hijau di dasar kotak menunjukkan bagian habit yang selesai.
3. Bulan bisa diganti dengan tombol panah atau menggeser kalender.
4. Tanggal Hijriah dihitung di HP dengan kalender Umm al-Qura, dan bisa disesuaikan sampai 2 hari di Pengaturan.

### Penjelasan tanggal

Mengetuk tanggal membuka lembar dari bawah layar. Urutannya tetap, dan bagian yang tidak berlaku tidak ditampilkan.

| Bagian | Isi |
|---|---|
| Libur nasional | Nama libur dan satu kalimat penjelasan. Cuti bersama disebutkan |
| Hari besar Islam | Nama dan arti harinya |
| Puasa | Puasa sunah, Ramadan, atau hari dilarang berpuasa |
| Habit | Jumlah selesai, daftar habit, dan tombol untuk melengkapi. Untuk tanggal mendatang hanya jumlahnya |
| PnL | Untung atau rugi beserta catatannya, bisa diubah langsung. Tidak tampil untuk tanggal mendatang |
| Agenda | Daftar acara dan tombol tambah |
| Jadwal salat | Delapan waktu, jika jadwal kota sudah tersimpan |

Semua penjelasan tersimpan di aplikasi dan tampil tanpa internet.

### Internet otomatis

Tidak ada pilihan mode. Aplikasi mengikuti sambungan HP.

```
Ada internet?
  |        |
  ya       tidak
  |        |
  v        v
Unduh     Pakai data
yang      tersimpan
perlu        |
  |          +--> tersambung lagi:
  v               unduh otomatis
Simpan di HP
```

1. Unduhan dimulai saat aplikasi dibuka atau internet kembali, paling sering sekali per jam jika sambungan tidak berubah. Jika gagal, dicoba lagi setelah 5 menit selama aplikasi dibuka.
2. Yang disimpan: jadwal salat 3 bulan, hari libur 2 tahun, dan ayat untuk 7 hari. Semuanya diperbarui jika sudah lebih dari seminggu.
3. Unduhan yang gagal tidak menghapus data tersimpan.
4. Yang dikirim hanya kode kota, bulan, tahun, dan nomor ayat. Habit, PnL, dan agenda tidak dikirim. Penyedia layanan tetap bisa melihat alamat IP.
5. Sejak 3.2 hari libur dan ayat diunduh tanpa persetujuan terpisah. Keterangannya ada di Pengaturan. Pengguna yang tidak mau memakai internet bisa mematikan sambungan HP.

| Data | Layanan |
|---|---|
| Jadwal salat Kemenag, daftar kota, dan ayat | api.myquran.com |
| Libur nasional dan cuti bersama | tanggalmerah.upset.dev |

### Istilah di layar

| Dulu | Sekarang |
|---|---|
| Umum, Islam | Masehi, Hijriah |
| Mode Offline, Mode Online | Tanpa internet, Tersambung |
| Udzur | Berhalangan (udzur) |
| Streak | Hari beruntun |
| Pulihkan | Kembalikan data |

### Animasi

| Gerakan | Lengkap | Ringan |
|---|---|---|
| Pintu salat terbuka | Ya | Ya |
| Tombol ditekan, kotak centang, garis kemajuan | Ya | Ya |
| Pindah halaman, lembar, dan bulan | Ya | Tidak |
| Awan siang dan bintang malam | Ya | Tidak |
| Bintang menyebar saat semua habit selesai | Ya | Tidak |

Pilihan awalnya Menyesuaikan HP: HP yang melaporkan RAM 2 GB atau kurang memakai Ringan. HP 3 GB bisa terbaca 2 atau 4, jadi pilihannya juga tersedia di Pengaturan. Jika HP memakai pengaturan kurangi gerakan, semua animasi mati kecuali pengguna memilih Lengkap.

### Ringan untuk HP kecil

1. Catatan harian tidak dipantau satu per satu, hanya bagian yang berubah.
2. Beberapa ketukan ditulis sekali setelah 0,4 detik, dan langsung ditulis saat aplikasi ditinggalkan.
3. Hitungan tanggal Hijriah dan bentuk tanggal disimpan supaya tidak diulang.
4. Pengingat disiapkan ulang paling banyak sekali sehari, setelah layar tampil.
5. Pembaca Excel baru dimuat saat layar Cadangan dipakai.
6. Animasi pindah halaman hanya memakai transform dan opacity.
7. APK dibangun sebagai versi rilis, bukan debug.

### Kriteria diterima

| ID | Kriteria |
|---|---|
| A12 | Tanpa internet, semua layar tetap terbuka dan data tersimpan tetap tampil |
| A13 | Saat internet kembali, status berubah dan data yang kurang diunduh tanpa tombol |
| A14 | Unduhan yang gagal tidak menghapus data tersimpan |
| A15 | File cadangan versi format 1 tetap bisa dikembalikan |
| A16 | Pengingat salat otomatis muncul di HP sesuai jadwal |
| A17 | Mengetuk tanggal menampilkan libur, hari besar, habit, PnL, dan agenda tanggal itu |
| A18 | Dengan data 3 tahun, mencentang habit terasa langsung di HP RAM 2 sampai 3 GB |

## 16. Suara dan notifikasi menetap (3.3)

### Suara

| Pengingat | Bawaan | Bisa diganti |
|---|---|---|
| Salat 5 waktu | Adzan | Per waktu salat |
| Habit | Lonceng | Per habit |
| Agenda | Lonceng | Satu pilihan untuk semua agenda |

1. Pilihannya: Adzan, Lonceng, Suara bawaan HP, Tanpa suara, dan file audio dari HP (paling besar 15 MB). Setiap suara bisa didengarkan dulu.
2. File pilihan disalin ke penyimpanan aplikasi dan dicoba diputar. File yang tidak bisa diputar ditolak. File dan pilihan suara tidak ikut cadangan Excel.
3. Adzan bawaan adalah "Beautiful adhan" oleh Adam-synagda dari Wikimedia Commons, berlisensi CC0, 2 menit 34 detik. Rekaman terkenal dari Makkah atau Mishary Alafasy tidak disertakan karena izinnya tidak ditemukan. Pengguna bisa memasang rekamannya sendiri.
4. Adzan bawaan sama untuk semua waktu, jadi rekaman khusus Subuh perlu dipilih sendiri.
5. Lonceng dibuat dari kode dengan `scripts/lonceng.mjs`.
6. Suara mengikuti volume notifikasi dan mode senyap HP.

### Notifikasi menetap

```
Waktunya tiba
     |
     v
Notifikasi dan suara
     |
     +--> Sudah --> tercentang, hilang
     |
     +--> diketuk --> aplikasi terbuka,
     |                notifikasi tetap
     |
     +--> diusap --> muncul lagi
                     tanpa suara
```

1. Notifikasi hilang jika tombol Sudah ditekan, habit dicentang atau ditandai berhalangan di aplikasi, atau hari berganti (paling sedikit 3 jam setelah muncul).
2. Sejak Android 14, sistem mengizinkan semua notifikasi biasa diusap. Aplikasi memunculkannya lagi.
3. Notifikasi dipasang lagi setelah HP dinyalakan ulang.
4. Menetap bisa dimatikan di Suara pengingat.
5. Pengingat yang terlambat lebih dari 30 menit muncul tanpa suara, dan yang lebih dari 2 jam dilewati.
6. HP yang membatasi aplikasi di latar belakang bisa menunda pengingat. Layar Suara pengingat mengarahkan ke pengaturan baterai.

### Kriteria diterima

| ID | Kriteria |
|---|---|
| A19 | Adzan berbunyi pada waktu salat saat layar mati |
| A20 | Notifikasi yang diusap muncul lagi, dan hilang setelah Sudah ditekan |
| A21 | Menekan Sudah saat aplikasi tertutup tetap mencentang habit |
| A22 | File audio pilihan berbunyi sebagai suara notifikasi |

## 17. Desain baru, kategori, dan keuangan (4.0)

### Menu

| Menu | Isi |
|---|---|
| Hari ini | Salat, habit per kategori, ringkasan uang, ayat |
| Ibadah | Jadwal salat, habit ibadah, puasa dan hari besar terdekat, ayat |
| Keuangan | Ringkasan, Riwayat, PnL, Rencana |
| Kalender | Kalender Masehi dan Hijriah, Rekap habit |
| Lainnya | Habit, kategori, suara, cadangan, pengaturan |

### Gaya

Pixel hanya dipakai untuk pemandangan, pintu salat, ikon, dan ubin. Teks memakai Plus Jakarta Sans (lisensi SIL OFL 1.1), isi 15px, sudut kartu 16px, dan tombol minimal 44px.

### Habit

1. Ada 8 kategori bawaan. Nama, ikon, dan warnanya bisa diubah, dan kategori baru bisa ditambah. Kategori Ibadah tidak bisa disembunyikan.
2. Habit bisa memakai jumlah, misalnya 8 gelas. Habit selesai saat hitungannya mencapai target. Mengetuk centang langsung memenuhi atau mengosongkan hitungan.
3. Udzur hanya mengecualikan salat dan kategori Ibadah.

### Keuangan

1. Semua dompet memakai rupiah, kecuali dompet Trading yang mengikuti mata uang PnL. Hanya ada satu dompet Trading.
2. Saldo awal dompet boleh 0. Mengubah saldo mencatat selisihnya sebagai penyesuaian, bukan pemasukan atau pengeluaran.
3. PnL mengubah saldo Trading sejak tanggal dompetnya dibuat. PnL hari itu yang sudah ada dianggap termasuk dalam saldo awal.
4. Penarikan adalah pindah uang. Rupiah yang diterima diperkirakan dari kurs dan bisa diganti.
5. Kurs diunduh dari Frankfurter (data bank sentral) sekali sehari, hanya jika ada dompet Trading selain rupiah. Kurs isian sendiri selalu didahulukan.
6. Pindah dompet, penyesuaian, dan utang piutang tidak dihitung sebagai pemasukan atau pengeluaran.
7. Batas belanja berlaku per bulan. Peringatan muncul mulai 80%.
8. Target tabungan menyimpan uang sendiri. Target baru bisa dihapus setelah uangnya dipindahkan.
9. Utang yang punya jatuh tempo diingatkan jam 09.00 pada tanggal itu.
10. Zakat mal = 2,5% dari uang, tabungan, dan piutang setelah dikurangi utang, jika mencapai nisab 85 gram emas. Harga emas diisi pengguna. Hasilnya hanya perkiraan.

### Cadangan versi 3

Sheet baru: Hitungan, Kategori, Dompet, Transaksi, KategoriUang, dan Utang. Sheet Habit mendapat kolom target, satuan, dan langkah. Rekap mendapat kolom pemasukan dan pengeluaran. File versi 1 dan 2 tetap bisa dikembalikan. Saat Ganti semua memakai file lama, data keuangan di HP tidak berubah karena file itu tidak memuatnya.

### Yang sudah diuji

Tes otomatis untuk saldo, kurs, batas, utang, target, zakat, pengingat, dan cadangan. Di browser: panduan awal, semua alur keuangan, pembaruan data dari 3.3, layar 360px, tema terang dan gelap, huruf 160%, dan data 3 tahun (4.384 catatan uang). Contoh cadangan dibuka di Microsoft Excel tanpa galat rumus.

## 18. Al-Qur'an dan dzikir (4.1)

1. **Per ayat:** teks, latin, dan terjemahan Kemenag dari EQuran.id ikut di dalam aplikasi. Tanda waqaf ditempelkan ke katanya, dan dua kode khusus huruf Kemenag (U+06D4 dan U+06D5) dilepas karena tampil salah di huruf lain. Huruf dan harakat tidak diubah.
2. **Per halaman:** susunan mushaf Madinah, 604 halaman dan 15 baris. Huruf tiap halaman diunduh dari Quran Foundation saat dibuka, atau sekaligus lewat Unduh semua. Sebelum terunduh, halaman memakai huruf pengganti dengan baris yang sama.
3. **Huruf Arab:** Scheherazade New (SIL OFL 1.1), karena izin LPMQ Isep Misbah untuk aplikasi belum bisa dipastikan. Huruf Madinah tidak dimasukkan ke APK karena izinnya melarang penyebaran ulang tanpa persetujuan tertulis.
4. **Cari:** nama surah atau nomor seperti 2:255, serta lompat ke juz dan halaman.
5. **Khatam:** satu target berjalan. Halaman dicatat saat tombolnya ditekan, bukan saat halaman dibuka.
6. **Simpan ayat** dengan catatan. **Tafsir** Kemenag dan **murottal** 6 qari butuh internet.
7. **Ayat hari ini** acak dari 6.236 ayat dan sama sepanjang hari.
8. **Dzikir:** pagi, petang, usai salat, dan tasbih. Hitungan diulang setiap hari. Menyelesaikan dzikir mencentang habit dengan nama yang sama, jika ada.

## 19. Widget, jurnal, kiblat, dan kunci (4.2)

1. **Widget:** tanggal, salat berikutnya, dan jumlah habit. Data disiapkan untuk 14 hari, jadi tetap berjalan tanpa membuka aplikasi. Keuangan tidak ditampilkan.
2. **Jurnal:** satu catatan dan suasana hati per hari.
3. **Kiblat:** lokasi diminta saat tombol ditekan, hanya disimpan di HP, dan tidak dikirim. HP tanpa sensor kompas hanya menampilkan sudutnya.
4. **Kunci:** sidik jari, wajah, atau kunci layar HP, saat dibuka dan setelah ditinggalkan lebih dari 1 menit. Kunci hanya menutup layar aplikasi. Data dan cadangan Excel tidak dienkripsi.

### Cadangan versi 4

Sheet baru: Jurnal, Ayat, Khatam, dan KhatamBaca. File versi 1 sampai 3 tetap bisa dikembalikan.

### Yang sudah diuji

Tes otomatis untuk kelengkapan teks (114 surah, 6.236 ayat, 604 halaman), pencarian, khatam, dzikir, kiblat, widget, dan cadangan. Di browser: kedua cara baca, keadaan tanpa internet, murottal, tafsir, khatam, dzikir, jurnal, kiblat dengan sensor tiruan, kunci dengan jawaban tiruan, layar 360px, tema gelap, dan huruf 160%. Widget diuji dengan Robolectric.

Belum diuji di HP: sidik jari, kompas, lokasi, dan tampilan widget di layar utama.
