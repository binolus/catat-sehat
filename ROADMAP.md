# Roadmap Pengembangan Catat Sehat

Daftar rencana pengembangan **Catat Sehat** (`v1.0.0` – `v2.1.x`). Seluruh fitur tetap 100% offline, ringan, gratis tanpa iklan, tanpa akun, dan disimpan lokal di perangkat pengguna.

> **Catatan:** Urutan dan isi fitur dapat menyesuaikan masukan pengguna maupun temuan lapangan.

---

## v1.0.0 *(Dirilis)*
- Dasbor kustom (`Atur` urutan & visibilitas kartu)
- 7 metrik kesehatan utama (IMT, Tekanan Darah + Detak Jantung, Gula Darah, Kolesterol & Profil Lipid, Asam Urat, SGOT/SGPT, Ureum/Kreatinin) lengkap dengan pilihan standar klinis/lab
- Pengingat minum obat harian & ceklis kepatuhan
- Profil lokal privat, kunci biometrik/PIN, laporan PDF dokter, backup `.catatsehat` (Gzip + opsional enkripsi AES-256-GCM via Android SAF), dan cek pembaruan otomatis dari GitHub Releases

---

## v1.1.0 *(Not Released — digabung ke v1.1.2)*
- [x] **Mode Huruf Besar & Kontras Tinggi** — opsi cepat di Profil agar angka dan tombol lebih mudah dibaca orang tua
- [x] **Mode Gelap (Dark Mode)** — ikuti pengaturan sistem HP atau pilih manual
- [x] **Catatan Konteks Cepat & Pencarian Riwayat** — tambah tag singkat pada setiap catatan (misal *habis olahraga*, *kurang tidur*, *puasa*) serta cari/filter riwayat
- [x] **Peringatan Stok Obat** — hitung sisa tablet/kapsul otomatis tiap obat dicentang dan beri pengingat sebelum obat habis

## v1.1.1 *(Not Released — digabung ke v1.1.2)*
- [x] **Perbaikan Bug & Format Laporan PDF Dokter** — perbaiki kotak bertanda `X` (pakai font TTF Unicode + pemisah `|`), hapus label `(Offline)` di footer PDF, serta ganti kolom *Catatan* dengan kolom **Alasan / Rentang Nilai** + badge status berwarna agar langsung terbaca batas normal/optimalnya
- [x] **Pulihkan Data Mode Gabung (Merge)** — pilih gabungkan isi file `.catatsehat` dengan catatan yang sudah ada di HP (otomatis melewati data duplikat) atau timpa seluruh data

## v1.1.2 *(Dirilis)*
- [x] **Halaman Detail Riwayat & Edit Catatan (Semua 7 Metrik)** — ketuk kartu hasil pemeriksaan mana saja untuk membuka layar **Detail Riwayat** lengkap (tanggal, jam, seluruh angka parameter, status + penjelasan rentang acuan, dan catatan), disertai tombol **Edit** agar salah ketik bisa langsung diperbaiki tanpa perlu hapus-ulang, serta tombol **Hapus**

## v1.1.3 *(Dirilis)*
- [x] **Unduhan Update via Android DownloadManager** — unduhan APK tetap berjalan di latar belakang meski keluar ke Home launcher (tidak gagal koneksi)
- [x] **Tampilan Changelog di Dialog Update** — format catatan pembaruan (judul, bullet, tebal/miring) tanpa simbol Markdown mentah
- [x] **Perbaikan Tombol Hapus di Detail Riwayat** — proporsi & tinggi tombol Hapus dan Edit Catatan sejajar, tidak terjepit termasuk saat Mode Huruf Besar aktif
- [x] **Tombol Catatan Rilis (Changelog) di Profil** — lihat riwayat fitur & perbaikan tiap versi langsung dari aplikasi secara offline

## v1.1.4 *(Dirilis)*
- [x] **Halaman Setup Profil Awal (First-Time Onboarding)** — muncul sekali saat instalasi baru (pengguna lama saat update otomatis dilewati) untuk mengisi foto profil (opsional), nama panggilan, dan jenis kelamin, dilengkapi tombol **Lewati** serta opsi **Pulihkan Backup (.catatsehat)**
- [x] **Format Catatan Rilis & Roadmap Tanpa Slogan** — hapus judul slogan/jargon di halaman Catatan Rilis, roadmap, dan deskripsi GitHub Releases agar langsung nomor versi dan daftar perubahan

## v1.1.5 *(Dirilis)*
- [x] **Perbaikan Posisi Isi Kartu Pengingat Minum Obat di Beranda** — ikon, teks, dan tombol saat belum ada jadwal obat kini rata tengah di semua ukuran layar HP
- [x] **Perbaikan Label Pengingat Minum Obat** — ganti judul "Tindak Lanjut Kesehatan" menjadi "Pengingat Minum Obat" dan lengkapi teks tombol menjadi "Buat Pengingat Minum Obat"

## v1.1.6 *(Dirilis)*
- [x] **Unduhan Pembaruan Lebih Ringan (Split APK arm64-v8a + Universal)** — pilih APK otomatis sesuai arsitektur CPU HP (`Build.SUPPORTED_ABIS`) agar ukuran unduhan update di HP Android modern turun dari ~68 MB menjadi ~25 MB, dengan fallback APK universal untuk perangkat lama/emulator

---

## v1.1.7 *(Dirilis)*
- [x] **Perbaikan Notifikasi Pengingat Obat (Zona Waktu, Receiver & Doze)** — daftarkan receiver jadwal & pemulihan setelah restart HP di `AndroidManifest.xml`, gunakan zona waktu lokal perangkat (WIB/WITA/WIT) alih-alih UTC, dan pakai mode alarm tepat waktu (`alarmClock`) agar tahan Doze
- [x] **Pengaturan Notifikasi & Pengingat** — sakelar nyala/mati pengingat minum obat & peringatan stok, cek status izin notifikasi, alarm tepat waktu, dan penghemat baterai, tombol **Tes Notifikasi**, serta pintasan ke pengaturan nada sistem
- [x] **Edit Jam Minum di Riwayat Obat** — ketuk catatan obat yang sudah diminum di tab **Hari Ini** atau **Riwayat** untuk mengubah jam aktual minum obat tanpa mengubah stok
- [x] **Ekspor PDF Rentang Tanggal Kustom di Tab Profil** — kartu ekspor PDF dokter tetap di tab **Profil** tepat di bawah ringkasan statistik, dilengkapi pilihan rentang tanggal kustom (**Dari Tanggal** & **Sampai Tanggal** terpisah via kalender standar Android) selain 30 hari, 90 hari, dan seluruh riwayat
- [x] **Navigasi 3 Tab Bawah (Beranda, Profil, Pengaturan)** — tab **Pengaturan** tersendiri berisi Tampilan & Aksesibilitas, Notifikasi & Pengingat, Kunci Aplikasi, Cadangan `.catatsehat`, serta Cek Pembaruan & Catatan Rilis

---

## v1.1.8 *(Dirilis)*
- [x] **Rata-rata Otomatis Titik Grafik Tren (Minggu, Bulan & 1 Tahun)** — di semua 7 metrik kesehatan, catatan yang jatuh pada tanggal sama pada tampilan grafik **Minggu** dan **Bulan** digabung menjadi 1 titik rata-rata harian (tidak lagi muncul tanggal ganda), sementara tampilan **1 Tahun** digabung menjadi 1 titik rata-rata per bulan; tampilan **Hari** dan daftar **Riwayat Pencatatan** tetap menampilkan tiap catatan beserta jam aslinya

---

## v1.2.0 *(Dirilis)*
- [x] **Multi-Profil Keluarga** — riwayat pemeriksaan, jenis kelamin, standar lab, jadwal obat, dan laporan PDF terpisah per profil (misal *Saya*, *Ibu*, *Ayah*)
- [x] **Indikator Profil Aktif di Beranda** — mencegah salah memasukkan data antar anggota keluarga
- [x] **Cadangan `.catatsehat` Fleksibel** — pilih cadangkan satu profil tertentu atau seluruh profil keluarga dalam satu file terenkripsi
- [x] **Dukungan Layar Refresh Rate Tinggi (90/120Hz)** — minta mode refresh rate layar tertinggi di Android (`preferredRefreshRate`) agar animasi dan gulir halaman lebih halus di HP 90Hz/120Hz
- [x] **Notifikasi Pembaruan Aplikasi di Latar Belakang** — cek berkala ke GitHub Releases tanpa mengirim data kesehatan apa pun, lalu kirim notifikasi lokal 1x per versi baru (*"Pembaruan Catat Sehat vX.Y.Z tersedia"*); dilengkapi sakelar nyala/mati di tab **Pengaturan**
- [x] **Auto-hapus Sisa APK Pembaruan** — bersihkan otomatis sisa file `*.apk` unduhan versi lama saat aplikasi dibuka agar memori HP tidak menumpuk

---

## v1.2.1 *(Dirilis)*
- [x] **Refresh Rate Layar 90Hz / 120Hz di ColorOS / Realme UI** — perbaikan agar pilihan refresh rate 90Hz dan 120Hz benar-benar diterapkan di HP dengan ColorOS / Realme UI (misal Realme GT7) dengan menggunakan mode tampilan yang didukung sistem secara langsung, sehingga refresh rate tidak lagi tertahan di 60Hz
- [x] **Akses Kelola Profil Keluarga dari Tab Profil** — tombol **Kelola Profil Keluarga** kini tersedia langsung di tab **Profil**, sehingga lebih mudah menambah, mengubah, atau berpindah profil anggota keluarga

---

## v1.2.2 *(Dirilis)*
- [x] **Perbaikan Refresh Rate 90Hz / 120Hz & Penerapan Saat Aplikasi Dibuka**: memperbaiki sambungan pengaturan layar ke sistem Android dan menerapkan ulang pilihan refresh rate otomatis setiap kali aplikasi dibuka
- [x] **Perbaikan Cadangan & Pemulihan Multi-Profil Keluarga**: memisahkan urutan kartu per anggota keluarga serta menjaga data tiap profil tetap terpisah saat memulihkan cadangan satu profil maupun seluruh profil keluarga
- [x] **Pengingat Obat Lintas Profil & Pembersihan APK Lama**: jadwal minum obat semua anggota keluarga tetap aktif meski berpindah profil (tanpa menghapus notifikasi stok/pembaruan), dan pembersihan otomatis sisa file APK pembaruan kini menyasar folder unduhan aplikasi yang tepat
- [x] **Optimasi Kecepatan Buka Aplikasi, Beranda & Enkripsi Cadangan**: memuat data terbaru Beranda lebih ringan, menambah indeks database SQLite, mencegah cek pembaruan ganda (notifikasi cukup 1x per versi baru), serta memproses enkripsi cadangan di latar belakang agar layar tetap mulus

---

## v1.3.0 *(Not Released, digabung ke v1.4.0)*
- [x] **Lewati Notifikasi Obat Bila Sudah Diminum Lebih Awal**: jika obat sudah dicentang sebelum jam pengingat hari itu, notifikasi hari ini otomatis dilewati dan langsung dijadwalkan untuk besok pada jam yang sama (aktif lagi bila centang dibatalkan)
- [x] **Pengingat Tensi & Mode HBPM (InaSH / AHA / ESC)**: jadwal pengingat cek tekanan darah 2x sehari (pagi & malam) atau 1-3x seminggu saat tensi stabil, lengkap dengan timer jeda 1 menit untuk 2x ukur otomatis dirata-rata dan checklist singkat sebelum tensi
- [x] **Lampiran Foto Lembar Lab & Resep (Lokal)**: simpan foto terkompresi di penyimpanan internal aplikasi tanpa memenuhi galeri utama
- [x] **Metrik Opsional Tambahan** *(nonaktif secara default, bisa dinyalakan di `Atur`)*:
  - **HbA1c** (pemantauan rata-rata gula darah 3 bulanan)
  - **Saturasi Oksigen (SpO2) & Suhu Tubuh**
  - **Durasi & Pola Tidur**
  - **Lingkar Perut** (indikator risiko metabolik Kemenkes)
- [x] **Pengingat Jadwal Kontrol Dokter & Cek Lab Berkala**: misal pengingat cek HbA1c atau profil lipid setiap 3-6 bulan

---

## v1.4.0 *(Dirilis)*
- [x] **Catat Obat Insidental (Sesuai Kebutuhan) & Riwayat Obat Harian Gabungan**: catat obat yang diminum mendadak saat itu juga tanpa jadwal rutin (misal *Parasetamol 500 mg* karena pusing) lengkap dengan dosis, jam minum, dan alasan/keluhan, lalu tampilkan riwayat gabungan obat rutin dan insidental per tanggal (serta masuk ke Laporan PDF Dokter v2)
- [x] **Ringkasan Tren Otomatis Lokal**: perbandingan berbasis aturan klinis (selisih rata-rata tensi pagi vs malam, persentase kepatuhan minum obat, rata-rata gula darah, perubahan berat badan, dan jadwal kontrol terdekat)
- [x] **Laporan PDF Dokter v2**: menyertakan grafik tren ringkas, kepatuhan obat rutin, daftar obat insidental, dan metrik opsional
- [x] **Ekspor CSV / Spreadsheet**: ekspor seluruh metrik dan riwayat obat dalam format CSV (UTF-8 BOM) untuk diolah di Excel atau Google Sheets

---

## v1.4.1 *(Dirilis)*
- [x] **Navigasi 4 Tab dengan Dasbor Obat Tersendiri (`Beranda`, `Obat`, `Profil`, `Pengaturan`)**: memisahkan pengelolaan obat (progres harian, checklist rutin, obat insidental, jadwal, dan riwayat harian gabungan) ke tab **Obat** tersendiri, sementara **Beranda** cukup menampilkan strip pengingat tipis 1 baris saat ada obat belum diminum
- [x] **Perbaikan Tata Letak Tombol Obat Insidental & Jadwal Rutin**: merapikan ikon, label 1 baris, dan tinggi sejajar agar tidak terlipat pada layar sempit
- [x] **Pratinjau Laporan PDF di Dalam Aplikasi**: tampilkan pratinjau tiap halaman Laporan PDF Dokter langsung di layar HP (bisa gulir & zoom) tanpa harus menyimpan file dulu, disertai tombol **Simpan PDF** bila diperlukan

---

## v1.4.2 *(Digabung ke v1.5.0)*
- [x] **Navigasi Tombol Kembali (Back) ke Beranda Dulu**: menekan tombol kembali dari tab **Obat**, **Profil**, atau **Pengaturan** kini mengembalikan ke tab **Beranda** terlebih dahulu sebelum keluar dari aplikasi
- [x] **Perbaikan Strip Obat Selesai di Beranda**: teks centang hijau dipersingkat menjadi `Obat rutin hari ini selesai (X/Y)` tanpa pemotongan elipsis (`...`)
- [x] **Hapus Ekspor CSV**: menghapus tombol dan layanan ekspor CSV dari tab Profil agar fokus pada pratinjau & ekspor PDF Dokter
- [x] **Perbaikan Tombol & Form Catat Obat**: tombol diubah menjadi **Catat Obat**, dan form pencatatan obat kini mendukung ubah **tanggal** sekaligus **jam** minum

---

## v1.4.5 *(Digabung ke v1.5.0)*
- [x] **Sinkronisasi Lokal Android Health Connect (Detak Jantung, SpO2 & Tidur)**: baca data smartwatch/gelang pintar (seperti Realme Link via Google Fit, Samsung Health, Mi Fitness, Zepp, Fitbit) secara lokal dari **Android Health Connect** di perangkat tanpa akun dan tanpa server cloud

---

## v1.5.0 *(Dirilis)*
- [x] **Widget Layar Utama Android**: tampilkan jadwal minum obat berikutnya (centang langsung dari layar depan) dan ringkasan tensi/gula terakhir
- [x] **Pengingat Cadangan Berkala**: pengingat berkala (7, 14, 30, 60, atau 90 hari) untuk menyimpan file `.catatsehat` ke Google Drive atau memori HP
- [x] **Bantu Baca Angka dari Foto (OCR Offline di Perangkat)**: baca angka alat tensi digital atau lembar lab langsung di perangkat tanpa internet, tetap dengan konfirmasi manual sebelum disimpan

---

## v1.5.1 *(Dirilis)*
- [x] **Perbaikan Bug OCR Offline (`OCR_ERROR` / NullPointerException di Release APK)**: mengganti pembacaan gambar `InputImage.fromFilePath` ke `BitmapFactory.decodeFile` + rotasi EXIF (`InputImage.fromBitmap`), menambahkan inisialisasi aman `applicationContext`, serta aturan ProGuard/R8 untuk `com.google.mlkit.**` agar tidak terkena strip pada build rilis
- [x] **Widget Layar Utama Mengikuti Tema (Terang / Gelap / Sistem)**: warna latar, teks, dan tombol widget otomatis menyesuaikan pilihan tema aplikasi (`Terang`, `Gelap`, atau `Ikuti Sistem` Android)
- [x] **Desain Ulang Widget Layar Utama (Opsi B: Aksen Medis Kontras) & Lanjut Jadwal Otomatis**: pita header teal khas Catat Sehat + lencana progres obat, tombol **Minum** bentuk pil yang langsung lanjut ke jadwal obat berikutnya di layar depan tanpa harus membuka aplikasi dulu, serta 2 kolom ringkasan Tensi & Gula lengkap dengan lencana status klinis
- [x] **Simpan Langsung Hasil OCR Lembar Lab (Setelah Konfirmasi)**: di dialog hasil baca OCR foto lembar lab, pengguna bisa mengedit angka yang terbaca, mencentang metrik yang diinginkan, lalu langsung menyimpan ke catatan lokal (Gula Darah, HbA1c, Kolesterol, Asam Urat, Hati, Ginjal)
- [x] **Auto-Tampilkan Kartu SpO2/Tidur & Panduan Smartwatch di Health Connect**: tawaran 1-ketuk untuk menyalakan kartu `SpO2 & Suhu` atau `Tidur` di Beranda setelah sinkronisasi berhasil, dilengkapi panduan singkat menghubungkan smartwatch (Realme Link via Google Fit, Samsung Health, Mi Fitness, Zepp, Fitbit)
- [x] **Perapian Pengelompokan Menu Pengaturan**: merapikan struktur kartu, label bagian, dan teks status di tab Pengaturan agar lebih ringkas dan mudah dipindai

---

## v1.5.2 *(Dirilis)*
- [x] **Hapus Fitur & Menu OCR Foto**: menghapus tombol OCR di form Tensi dan penampil Foto Lab beserta dependensi ML Kit (`text-recognition`) agar aplikasi kembali ringan dan bebas gagal baca
- [x] **Suara & Getar Saat Timer HBPM 1 Menit Selesai**: menambahkan bunyi notifikasi/nada selesai dan getar otomatis saat hitung mundur jeda 1 menit pada Mode HBPM berakhir
- [x] **Perbaikan Ukuran & Tata Letak Widget 4x2 Anti-Terpotong**: merapatkan padding vertikal dan meletakkan lencana status (`Normal`, dll.) sejajar di samping label Tensi/Gula (bukan menumpuk baris ke-3) agar widget muat pas di ukuran `4x2` tanpa terpotong (clipping)
- [x] **Tombol Mode HBPM Sejajar di Bawah**: memindahkan akses Mode HBPM agar sejajar di sebelah tombol **Tambah Data Baru** di bagian bawah layar Tekanan Darah supaya tidak tersembunyi di AppBar
- [x] **Ingat & Saran Obat Otomatis di Form Catat Obat**: menampilkan daftar cepat obat yang pernah dicatat serta saran otomatis saat mengetik (misal ketik `"para"` langsung muncul pilihan `Parasetamol 500 mg` 1x klik yang otomatis mengisi nama, dosis, dan bentuk obat)
- [x] **Ringkas & Rapikan Seluruh Catatan Rilis (Changelog)**: menyederhanakan penjelasan seluruh versi terdahulu maupun baru agar ringkas, umum untuk publik, serta bebas dari detail pribadi, merek perangkat tertentu, atau detail teknis internal yang tidak perlu diketahui pengguna umum

---

## v1.5.3 *(Dirilis)*
- [x] **Saran Obat Hanya Muncul Saat Mengetik**: menghapus deretan chip "Obat yang Pernah Dicatat (1x klik)" di atas kolom input agar form Catat Obat lebih bersih, dan cukup memunculkan daftar saran otomatis saat pengguna mulai mengetik nama obat
- [x] **Perjelas Kolom Nama Obat & Jumlah Minum**: mengganti label `Nama Obat` + `Dosis` yang membingungkan menjadi **Nama & Kekuatan Obat** (contoh: `Kaditic 50 mg`) dan **Jumlah Minum** (contoh: `1`, `0.5`, `5 ml`) sejajar dengan **Bentuk / Satuan** (`Tablet`, `Kapsul`, `Sirup`, dll.) pada form Catat Obat maupun Jadwal Rutin
- [x] **Jadwal Obat dengan Tanggal Mulai & Durasi Hari (Obat Jangka Pendek / Antibiotik)**: pilihan pada form jadwal obat untuk **Rutin Terus-Menerus** atau **Durasi Terbatas** (pilih tanggal mulai + jumlah hari, misal 3, 5, 7, 14 hari atau isi sendiri). Dilengkapi penanda progres hari (misal `Hari 2/5`) dan otomatis berhenti mengingatkan setelah durasi selesai tanpa menghapus riwayat

---

## v1.5.4 *(Dirilis)*
- [x] **Tombol "Selesai" Jadwal Obat & Jaga Riwayat Minum Tetap Utuh**: menambahkan tombol **Selesai** pada jadwal obat (terutama saat stok habis `0` atau durasi berakhir) untuk mengarsipkan/menghentikan jadwal dan menghilangkan peringatan stok habis tanpa menghapus riwayat minum; sekaligus memperbaiki aksi **Hapus** jadwal agar riwayat minum sebelumnya tetap tersimpan secara default (dengan opsi konfirmasi terpisah bila memang ingin ikut menghapus riwayat)

---

## v2.0.0 *(Dirilis)*
- [x] **Migrasi Penuh ke Native Kotlin + Jetpack Compose**: APK universal turun dari ~68 MB (Flutter universal) / ~25 MB (`arm64-v8a`) menjadi **1,96 MB**, tetap kompatibel penuh dengan database SQLite v17 (`app_flutter/catat_sehat.db`) dan format backup `.catatsehat` (AES-256-GCM) dari v1.5.4 (`versionCode = 20000`)
- [x] **Overhaul UI/UX Gaya Oura Warm-Paper Wellness**: kanvas kertas hangat (`#F7F1E8`) & *Dark Ink-World* (`#101012`), disiplin 1 aksen biru (`#2A72DE`) khusus CTA primer, kontras tinggi & teks besar, serta *reduced motion*
- [x] **Interaksi & Grafik Baru**: scrubbing grafik tren + haptik + tombol stepper, *sliding pill* rentang waktu, *skeleton loading* berstruktur, dan *empty state* editorial

---

## v2.0.1 *(Dirilis)*
- [x] **Pemilih Jam Interaktif (`TimePicker`)**: ganti isian jam manual (misal `07:00, 19:00` di jadwal obat) dengan pemilih jam interaktif (chip jam yang bisa ditambah/ubah/hapus via `TimePicker` Material 3)
- [x] **Tombol `Catat Obat` & `Tambah Jadwal` di Bawah Layar Tab Obat**: pindahkan kedua tombol aksi dari header atas ke bagian bawah layar (seperti v1.5.4) agar header **Pengingat Obat** bersih dan mudah dijangkau ibu jari
- [x] **Detail Rentang Nilai Normal & Tidak Normal pada Ambang Nilai**: tampilkan rincian lengkap batas nilai normal, waspada/berisiko, dan tinggi di bottom sheet **Ambang Nilai** Tekanan Darah (serta semua metrik lainnya) menyesuaikan standar rujukan yang sedang aktif
- [x] **Pemilih Tanggal (`DatePicker`) pada Jadwal Kontrol & Cek Lab**: ganti pertanyaan *"Berapa hari dari hari ini?"* di form **Jadwal Kontrol Baru** dengan kalender pemilih tanggal langsung (`DatePicker`)
- [x] **Penampil Foto Layar Penuh (Zoom & Geser) di Foto Lab & Resep**: ketuk kartu lampiran foto lab/resep untuk membuka pratinjau ukuran penuh yang bisa di-zoom (*pinch-to-zoom* & geser), ditambah form judul/kategori/catatan, pilihan Kamera/Galeri, serta konfirmasi sebelum hapus
- [x] **Layar Pembaruan Aplikasi Bergaya Morphe Manager**: halaman pembaruan penuh (bukan dialog polos) dengan header ikon + versi, kartu ringkasan transisi versi (`vX -> vY`), jumlah rilis baru, chip kategori (**Fitur Baru**, **Perbaikan**, **Optimasi**), timeline rilis vertikal *expandable* dengan kartu daftar perubahan ter-parse dari GitHub Releases, serta 2 tombol pill bawah (**GitHub** & **Unduh & Pasang** dengan progres unduhan)

---

## v2.0.2 *(Dirilis)*
- [x] **Perbaikan Crash Saat Membuka Layar Pembaruan**: ganti pemuatan ikon aplikasi di layar Pembaruan dari `painterResource(R.mipmap.ic_launcher)` (yang gagal pada adaptive icon XML Android 8+) ke konversi bitmap aman via `ContextCompat.getDrawable(...).toBitmap()`, serta perbarui progres unduhan di Main thread dengan `SnackbarHost` lokal

---

## v2.0.3 *(Dirilis)*
- [x] **Perombakan Tampilan Tab Riwayat Obat & Lebar Penuh `OuraCard`**:
  - Perbaiki `OuraCard` agar seluruh kartu daftar konsisten selebar penuh layar (`fillMaxWidth`), tidak menyusut selebar teks (*wrap-content*) seperti di tab **Riwayat Obat**
  - Kelompokkan riwayat minum obat per tanggal dengan header hari/tanggal yang bersih (misal *Hari Ini*, *Kemarin*, *25 Des 2026*) alih-alih mengulang tanggal di setiap kartu
  - Rapikan tata letak baris riwayat: pil jam minum aktual di kiri, nama obat + detail jadwal/alasan di tengah, badge kategori berwarna (**Rutin** vs **Insidental**), serta aksi ketuk untuk ubah jam minum aktual / hapus catatan (seperti v1.5.4)
  - Audit seluruh layar lain agar tidak ada lagi kartu yang menyusut atau berantakan
- [x] **Perbaikan Clipping & Keyboard (`IME`) pada Semua `ModalBottomSheet` Form**:
  - Terapkan `rememberModalBottomSheetState(skipPartiallyExpanded = true)`, area form *scrollable* (`weight(1f, fill = false)` + `verticalScroll`), footer tombol **Batal / Simpan** terpisah yang selalu utuh, serta `imePadding()` + `navigationBarsPadding()` + batas aman dari status bar pada seluruh sheet input (**Jadwal Kontrol Baru**, **Tambah Jadwal Obat**, **Catat Obat**, **Tambah Data Metrik**, **Lampiran Foto Lab**, dan **Profil Keluarga**) agar tombol aksi tidak pernah terpotong saat keyboard muncul

---

## v2.0.4 *(Dirilis)*
- [x] **Jam Kontrol & Pengingat Fleksibel pada Kontrol & Cek Lab**: tambah pemilih **Jam Kontrol** (`TimePicker`) berdampingan dengan tanggal, serta pengaturan waktu pengingat sebelumnya dengan preset cepat (**Tepat Waktu**, **30 Menit**, **1 Jam**, **3 Jam**, **6 Jam**, **1 Hari**, **2 Hari**) dan opsi **Kustom** bebas (menit/jam/hari) lengkap dengan pratinjau waktu notifikasi aktual dan dukungan edit jadwal

---

## v2.0.5 *(Dirilis)*
- [x] **Tarik untuk Segarkan (Pull-to-Refresh) di Beranda & Tab Obat**: tarik layar ke bawah pada tab **Beranda** maupun tab **Obat** (Hari Ini, Jadwal, dan Riwayat) untuk menyegarkan data metrik, status minum obat hari ini, sinkronisasi widget, dan pengecekan pergantian hari secara instan disertai umpan balik getar halus
- [x] **Refresh Otomatis Pengingat Obat Saat Ganti Hari & Resume Aplikasi**: segarkan otomatis data Beranda, Tab Obat (`todayKey` dan label header *Hari Ini* / *Kemarin* di Riwayat tidak lagi terkunci di hari sebelumnya), dan Widget setiap kali aplikasi kembali ke layar (`onResume`) maupun saat melewati tengah malam (`00:00`) meski aplikasi tidak pernah ditutup
- [x] **Perbaikan Kontras Ikon Status Bar di Mode Terang & Label Pintasan**: sesuaikan `isAppearanceLightStatusBars` / `isAppearanceLightNavigationBars` dengan tema aktif agar jam dan ikon status bar berwarna gelap (tajam terbaca) pada tema *Warm Paper* terang, serta rapikan label pintasan `"Foto Lab"` agar tidak terpotong elipsis

---

## v2.0.6 *(Dirilis)*
- [x] **Pratinjau Laporan PDF di Dalam Aplikasi (Dengan Zoom, Simpan & Bagikan)**: tampilkan pratinjau halaman A4 Laporan PDF Dokter secara langsung di layar menggunakan `PdfRenderer` bawaan Android (bisa gulir & *pinch-to-zoom* dengan ketuk halaman) sebelum menyimpan file, lengkap dengan tombol **Simpan PDF** dan **Bagikan** serta opsi **Rentang Tanggal Kustom** (`DatePicker`)
- [x] **Hapus Kartu "Standar Rujukan Aktif" dari Tab Profil**: bersihkan kartu daftar 7 standar rujukan *read-only* yang penuh dan tidak rata di tab Profil agar halaman Profil lebih ringkas dan fokus (pengaturan standar rujukan tetap tersedia langsung di tiap halaman metrik)

---

## v2.0.7 *(Dirilis — Pemulihan Paritas Penuh v1.5.4)*
- [x] **Desain Ulang Laporan PDF Dokter v2 (Setara v1.5.4)**: kembalikan tata letak PDF medis terstruktur di `PdfReportService.kt` — header dua kolom, tabel ber-header warna & zebra-striping (`Ringkasan Nilai Terakhir`, `Jadwal Obat Aktif`, dan riwayat tiap metrik), badge status berwarna, kolom **Alasan / Rentang Nilai** + catatan, **Grafik Tren Ringkas** (Tekanan Darah & Gula Darah), persentase **Kepatuhan Obat Rutin** + tabel **Obat Insidental (PRN)**, **4 Metrik Opsional** (HbA1c, SpO2/Suhu, Tidur, Lingkar Perut), seluruh data pada rentang kustom, serta footer nomor halaman (`Hal X/Y`)
- [x] **Detail Riwayat & Edit Catatan pada Semua 11 Metrik**: ketuk kartu riwayat pemeriksaan untuk melihat detail lengkap (parameter, rentang acuan, catatan) serta tombol **Edit** untuk mengubah angka, tanggal/jam, atau catatan tanpa harus hapus dan input ulang
- [x] **Mode HBPM Lengkap (Checklist, 2x Ukur Otomatis Rata-rata & Timer 1 Menit)**: kembalikan checklist 4 langkah sebelum ukur (InaSH/AHA/ESC), form Pengukuran 1 & 2 otomatis dirata-rata dan simpan, hitung mundur jeda 1 menit dengan bunyi & getar saat selesai, serta pilihan pola jadwal (HBPM 7 hari vs stabil 1–3x seminggu)
- [x] **Edit Jadwal Obat, Bentuk/Satuan, Tanggal Mulai Durasi & Konfirmasi Hapus**: tambahkan aksi **Edit** pada jadwal obat rutin, pilihan **Bentuk / Satuan** (`Tablet`, `Kapsul`, `Sirup`, dll.), **Tanggal Mulai** untuk durasi terbatas, serta dialog konfirmasi saat menghapus jadwal (dengan opsi tetap simpan atau ikut hapus riwayat minum)
- [x] **Pengaturan Notifikasi Lengkap, Refresh Rate 60/90/120Hz & Interval Pengingat Cadangan**: kembalikan panel status izin notifikasi (Izin Notifikasi Android, Alarm Tepat Waktu / Doze, Penghemat Baterai, zona waktu + jumlah pengingat aktif), tombol **Tes Notifikasi** & **Nada & Sistem**, pemilih **Refresh Rate Layar** (`60Hz` / `90Hz` / `120Hz` via `preferredDisplayModeId`), pilihan interval pengingat cadangan (`7 / 14 / 30 / 60 / 90 hari`), serta sakelar cek pembaruan latar belakang
- [x] **Layar Android Health Connect Lengkap**: pilih rentang sinkronisasi (`7 / 14 / 30 hari`), tampilkan ringkasan hasil impor (SpO2, tidur, detak jantung, duplikat dilewati), tawaran 1-ketuk menyalakan kartu `SpO2` / `Tidur` di Beranda bila masih tersembunyi, serta panduan singkat menghubungkan smartwatch

---

## v2.0.8 *(Dirilis — Perbaikan & Audit Menyeluruh UI Anti-Terpotong)*
- [x] **Perbaikan Form Mode HBPM (Input Lega, Keyboard-Safe IME & Badge Status Utuh)**: ubah input Pengukuran 1 dan 2 dari 3 kolom sempit menjadi 2 kolom (`Sistolik` + `Diastolik`) dan baris `Nadi (opsional)` agar label `"Diastolik"` tidak patah huruf; tambahkan `.imePadding()` agar kolom Pengukuran 2 dan catatan selalu terlihat di atas keyboard; serta perbaiki kartu rata-rata 2x pengukuran agar badge status (`Optimal`, `Normal Berisiko`, dan lainnya) tampil utuh tanpa terpotong `Opti...`
- [x] **Hilangkan Pemotongan Teks (`...`) pada Tombol, Grafik Tren & Bar Pedoman**: perbaiki proporsi tombol bawah Tekanan Darah (`Mode HBPM` + `Tambah Data`) agar tidak menjadi `Mode H...`, perbaiki tombol Pengaturan (`Tes Notifikasi` + `Nada Sistem`) agar tidak menjadi `Nada & Sist...`, ubah pil pembacaan grafik tren menjadi 2 baris rapi (nilai lengkap di atas, tanggal di bawah) agar tidak terpotong `Rata-...`, serta izinkan bar pedoman rujukan tampil 2 baris utuh
- [x] **Audit & Perbaikan UI Menyeluruh di Seluruh Layar**: hapus `Ellipsis` yang memotong tombol aksi (`OuraPrimaryButton` / `OuraSecondaryButton`), `StatusPill`, kartu pintasan Beranda (`QuickTile`), dan kartu metrik 2 kolom (gunakan `heightIn(min = ...)` agar aman saat Mode Huruf Besar); ubah pilihan aturan makan obat ke `FlowRow` agar tidak mepet; serta tambahkan `.imePadding()` di seluruh layar ber-input teks (`HbpmScreen`, `ProfileTabContent`, `OnboardingScreen`, `MetricDetailScreen`)

---

## v2.1.0 *(Direncanakan — Backlog Fitur)*
- [ ] **Widget Layar Utama Tambahan (2x2 & 4x1)**: tambah 3 ukuran widget baru di luar `4x2`, yaitu `2x2` khusus **Obat Berikutnya** (dengan tombol **Minum**), `2x2` khusus **Ringkasan Tensi & Gula**, dan `4x1` pita horizontal ringkas **Obat Berikutnya**
- [ ] **Ketuk Bagian Widget Langsung ke Halaman Terkait**: ketuk area **Tensi** untuk membuka detail Tekanan Darah, **Gula** untuk Gula Darah, dan **Obat** untuk tab Obat (tombol **Minum** instan tetap dipertahankan)
- [ ] **App Shortcuts (Tekan Tahan Ikon Aplikasi)**: 4 pintasan cepat dari launcher Android untuk langsung membuka form **Catat Tensi**, **Catat Gula**, **Catat Obat**, dan layar **Mode HBPM**
- [ ] **Tombol Tambah Cepat (FAB) di Beranda**: tombol `+` di tab **Beranda** yang membuka bottom sheet pilih cepat (Tensi, Gula, Catat Obat, IMT, Mode HBPM, dan metrik aktif lainnya) agar nyaman dijangkau satu tangan
- [ ] **Mode Gelap AMOLED (Hitam Pekat)**: sakelar terpisah **Hitam Pekat (AMOLED)** di tab Pengaturan untuk layar OLED saat tema **Gelap** atau **Ikuti HP** (mode malam) aktif
- [ ] **4 Pilihan Warna Aksen Utama**: preset **Biru Medis** (default), **Teal Sehat**, **Hijau Emerald**, dan **Indigo Tenang** per profil yang diterapkan ke tema aplikasi dan header Widget Layar Utama *(opsional—pertimbangkan keselarasan dengan disiplin 1 aksen Oura di `DESIGN.md`)*
- [ ] **Transisi & Interaksi Lebih Halus**: animasi perpindahan tab, efek sentuh ringan pada kartu, serta getaran halus (haptic feedback) saat mencentang obat atau menyimpan catatan
- [ ] **Toggle Garis Rata-rata Periode di Grafik Tren**: tombol kecil pada grafik untuk menyalakan atau mematikan **garis putus-putus rata-rata periode** (tooltip & scrubbing sudah hadir sejak v2.0.0)

---

## Punya Usulan Fitur?
Sampaikan saran atau laporkan kendala lewat halaman [**GitHub Issues**](https://github.com/binolus/catat-sehat/issues).
