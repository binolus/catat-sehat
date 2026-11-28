# Roadmap Pengembangan Catat Sehat

Rencana pengembangan **Catat Sehat** untuk 5 rilis ke depan (`v1.1.0` – `v1.5.0`). Seluruh fitur tetap memegang prinsip inti aplikasi: **100% offline, ringan, gratis tanpa iklan, tanpa akun, dan privasi penuh di perangkat pengguna**.

> **Catatan:** Jadwal dan urutan fitur dapat menyesuaikan masukan pengguna maupun temuan lapangan setelah rilis berjalan.

---

## v1.0.0 — Rilis Perdana *(Tersedia)*
- Dasbor kustom (`Atur` urutan & visibilitas kartu)
- 7 metrik kesehatan utama (IMT, Tekanan Darah + Detak Jantung, Gula Darah, Kolesterol & Profil Lipid, Asam Urat, SGOT/SGPT, Ureum/Kreatinin) lengkap dengan pilihan standar klinis/lab
- Pengingat minum obat harian & ceklis kepatuhan
- Profil lokal privat, kunci biometrik/PIN, laporan PDF dokter, backup `.catatsehat` (Gzip + opsional enkripsi AES-256-GCM via Android SAF), dan cek pembaruan otomatis dari GitHub Releases

---

## v1.1.2 — Lebih Nyaman Dipakai Sehari-hari *(Rilis gabungan langsung v1.1.0 + v1.1.1 + v1.1.2)*
Fokus membuat pemakaian rutin makin cepat, nyaman dibaca, dan ramah bagi pengguna lanjut usia.

### v1.1.0 *(Not Released — digabung ke v1.1.2)*
- [ ] **Mode Huruf Besar & Kontras Tinggi** — opsi cepat di Profil agar angka dan tombol lebih mudah dibaca orang tua
- [ ] **Mode Gelap (Dark Mode)** — ikuti pengaturan sistem HP atau pilih manual
- [ ] **Catatan Konteks Cepat & Pencarian Riwayat** — tambah tag singkat pada setiap catatan (misal *habis olahraga*, *kurang tidur*, *puasa*) serta cari/filter riwayat
- [ ] **Peringatan Stok Obat** — hitung sisa tablet/kapsul otomatis tiap obat dicentang dan beri pengingat sebelum obat habis

### v1.1.1 *(Not Released — digabung ke v1.1.2)*
- [ ] **Perbaikan Bug & Format Laporan PDF Dokter** — perbaiki kotak bertanda `X` (pakai font TTF Unicode + pemisah `|`), hapus label `(Offline)` di footer PDF, serta ganti kolom *Catatan* dengan kolom **Alasan / Rentang Nilai** + badge status berwarna agar langsung terbaca batas normal/optimalnya
- [ ] **Pulihkan Data Mode Gabung (Merge)** — pilih gabungkan isi file `.catatsehat` dengan catatan yang sudah ada di HP (otomatis melewati data duplikat) atau timpa seluruh data

### v1.1.2 *(Rilis berikutnya)*
- [ ] **Halaman Detail Riwayat & Edit Catatan (Semua 7 Metrik)** — ketuk kartu hasil pemeriksaan mana saja untuk membuka layar **Detail Riwayat** lengkap (tanggal, jam, seluruh angka parameter, status + penjelasan rentang acuan, dan catatan), disertai tombol **Edit** agar salah ketik bisa langsung diperbaiki tanpa perlu hapus-ulang, serta tombol **Hapus**

---

## v1.2.0 — Multi-Profil Keluarga
Fokus membantu satu HP mencatat kesehatan lebih dari satu anggota keluarga (misal *Saya*, *Ibu*, *Ayah*).
- [ ] **Ganti Profil Cepat** — riwayat pemeriksaan, jenis kelamin, standar lab, jadwal obat, dan laporan PDF terpisah per profil
- [ ] **Indikator Profil Aktif di Beranda** — mencegah salah memasukkan data antar anggota keluarga
- [ ] **Cadangan `.catatsehat` Fleksibel** — pilih cadangkan satu profil tertentu atau seluruh profil keluarga dalam satu file terenkripsi

---

## v1.3.0 — Cek Lab Lebih Lengkap, Foto Lab & Pengingat Tensi (HBPM)
Fokus mendampingi pemeriksaan berkala di rumah maupun laboratorium agar arsip tetap rapi walau kertas lab hilang.
- [ ] **Pengingat Tensi & Mode HBPM (InaSH / AHA / ESC)** — jadwal pengingat cek tekanan darah 2x sehari (pagi & malam) selama 3–7 hari jelang kontrol dokter atau 1–3x seminggu saat tensi stabil, lengkap dengan timer jeda 1 menit untuk 2x ukur otomatis dirata-rata dan checklist singkat sebelum tensi
- [ ] **Lampiran Foto Lembar Lab & Resep (Lokal)** — simpan foto terkompresi di penyimpanan internal aplikasi tanpa memenuhi galeri utama
- [ ] **Metrik Opsional Tambahan** *(nonaktif secara default, bisa dinyalakan di `Atur`)*:
  - **HbA1c** (pemantauan rata-rata gula darah 3 bulanan)
  - **Saturasi Oksigen (SpO2) & Suhu Tubuh**
  - **Lingkar Perut** (indikator risiko metabolik Kemenkes)
- [ ] **Pengingat Jadwal Kontrol Dokter & Cek Lab Berkala** — misal pengingat cek HbA1c atau profil lipid setiap 3–6 bulan

---

## v1.4.0 — Ringkasan Tren & PDF Dokter Lebih Lengkap
Fokus membantu pengguna dan dokter membaca pola kesehatan lebih cepat tanpa mengirim data ke server atau AI eksternal.
- [ ] **Ringkasan Tren Otomatis Lokal** — perbandingan berbasis aturan klinis (misal selisih rata-rata tensi pagi vs malam dan persentase kepatuhan minum obat bulanan)
- [ ] **Laporan PDF Dokter v2** — menyertakan grafik tren ringkas, daftar obat rutin aktif, dan ringkasan kepatuhan minum obat
- [ ] **Ekspor CSV / Spreadsheet** — bagi pengguna yang ingin mengolah data lebih lanjut di komputer

---

## v1.5.0 — Widget Layar Depan & Baca Angka dari Foto
Fokus mengurangi hambatan pencatatan rutin.
- [ ] **Widget Layar Utama Android** — tampilkan jadwal minum obat berikutnya (centang langsung dari layar depan) dan ringkasan tensi/gula terakhir
- [ ] **Pengingat Cadangan Berkala** — pengingat halus berkala (misal tiap 30 hari) untuk menyimpan file `.catatsehat` ke Google Drive atau memori HP
- [ ] **Bantu Baca Angka dari Foto (OCR Offline di Perangkat)** — baca angka alat tensi digital atau lembar lab langsung di perangkat tanpa internet, tetap dengan konfirmasi manual sebelum disimpan

---

## Punya Usulan Fitur?
Sampaikan saran atau laporkan kendala lewat halaman [**GitHub Issues**](https://github.com/binolus/catat-sehat/issues).
