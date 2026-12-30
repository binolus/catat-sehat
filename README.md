<p align="center">
  <img src="app/src/main/res/drawable-xxhdpi/splash_logo.png" alt="Catat Sehat" width="112" />
</p>

<h1 align="center">Catat Sehat v2.0.7</h1>

<p align="center">
  <strong>Aplikasi pencatatan kesehatan mandiri Android (Native Kotlin + Jetpack Compose) yang 100% offline, ultra-ringan (~2 MB), dan privat.</strong><br/>
  Tanpa akun • Tanpa NIK • Tanpa server • Data sepenuhnya di tangan Anda.
</p>

<p align="center">
  <a href="https://binolus.loc.cc/catat-sehat/">
    <img src="https://img.shields.io/badge/Website-Catat%20Sehat-1C1B1A?style=for-the-badge" alt="Website Catat Sehat" />
  </a>
  <a href="https://github.com/binolus/catat-sehat/releases/latest">
    <img src="https://img.shields.io/github/v/release/binolus/catat-sehat?label=Unduh%20APK&color=2A72DE&style=for-the-badge" alt="Unduh APK Terbaru" />
  </a>
  <a href="https://github.com/binolus/catat-sehat/actions/workflows/ci.yml">
    <img src="https://img.shields.io/github/actions/workflow/status/binolus/catat-sehat/ci.yml?branch=main&label=CI&style=for-the-badge" alt="CI Status" />
  </a>
  <img src="https://img.shields.io/badge/Kotlin-Jetpack%20Compose-4A4741?style=for-the-badge&logo=kotlin&logoColor=white" alt="Kotlin Jetpack Compose" />
  <a href="LICENSE">
    <img src="https://img.shields.io/github/license/binolus/catat-sehat?color=1F6E43&style=for-the-badge" alt="GPLv3 License" />
  </a>
</p>

---

## Yang Baru di v2.0.7

- **Laporan PDF Dokter v2 (Setara v1.5.4):** Header dua kolom, tabel terstruktur ber-header biru & zebra-striping (`Ringkasan Nilai Terakhir`, `Jadwal Obat Aktif`, riwayat seluruh metrik), badge status berwarna, kolom **Alasan / Rentang Nilai** + catatan, **Grafik Tren Ringkas** (Tekanan Darah & Gula Darah), persentase **Kepatuhan Obat Rutin** + tabel **Obat Insidental (PRN)**, **4 Metrik Opsional**, dan nomor halaman `Hal X/Y`.
- **Detail Riwayat & Edit Catatan (Semua 11 Metrik):** Ketuk kartu riwayat mana saja untuk melihat penjelasan rentang acuan dan langsung **Edit** angka, tanggal/jam, atau catatan.
- **Mode HBPM Lengkap:** Checklist 4 langkah sebelum ukur, kalkulator 2x ukur otomatis rata-rata & simpan, **timer jeda 1 menit dengan bunyi & getar**, serta pilihan pola jadwal (HBPM 7 hari / stabil 3x atau 1x seminggu).
- **Edit Jadwal Obat & Konfirmasi Hapus Aman:** Tambah aksi **Edit**, pemilih **Bentuk / Satuan**, **Tanggal Mulai** untuk durasi terbatas, dan dialog konfirmasi hapus yang menjaga riwayat minum tetap tersimpan secara default.
- **Pengaturan Lengkap & Layar Health Connect:** Panel status izin notifikasi + **Tes Notifikasi** + **Nada & Sistem**, pemilih **Refresh Rate 60/90/120Hz**, interval pengingat cadangan (`7–90 hari`), sakelar cek pembaruan otomatis, serta layar **Android Health Connect** lengkap dengan rentang `7/14/30 hari`, tawaran tampilkan kartu `SpO2/Tidur`, dan panduan smartwatch.

## Pembaruan Utama Seri v2.0

- **Migrasi Penuh ke Native Kotlin & Jetpack Compose:** Ukuran APK universal turun drastis dari ~68 MB (Flutter universal) / ~25 MB (`arm64-v8a`) menjadi hanya **~2 MB universal**, dengan waktu buka instan dan konsumsi RAM jauh lebih hemat.
- **Overhaul Desain Oura Warm-Paper Wellness (`DESIGN.md`):** Kanvas kertas hangat (`#F7F1E8`) dan *Dark Ink-World* (`#101012`) yang tenang, disiplin 1 aksen Action Blue (`#2A72DE`) khusus CTA utama, mode **Kontras Tinggi** & **Teks Besar**, serta dukungan *reduced motion*.
- **Interaksi, Grafik & Kontrol Lebih Nyaman:** Grafik tren interaktif dengan *scrubbing* haptik + tombol stepper, pemilih jam & tanggal interaktif (`TimePicker` / `DatePicker`), pengingat jadwal kontrol fleksibel (preset & kustom), penampil foto lab layar penuh (*pinch-to-zoom*), riwayat obat terkelompok per tanggal dengan edit/hapus, serta layar pembaruan aplikasi lengkap.
- **Upgrade Langsung dari v1.5.4:** Memakai `applicationId`, kunci penandatanganan, database SQLite v17 (`app_flutter/catat_sehat.db`), serta format cadangan `.catatsehat` (Gzip + AES-256-GCM) yang kompatibel penuh dengan versi v1.x.

> Kode sumber versi Flutter lama (v1.5.4) tetap diarsipkan pada branch `v1-flutter`. Lihat riwayat lengkap & rencana fitur di [ROADMAP.md](ROADMAP.md).

---

## Fitur Utama

- **Dasbor Kesehatan Kustom:** Pantau 7 metrik utama + 4 metrik tambahan (HbA1c, SpO2 & Suhu, Tidur, Lingkar Perut) dengan pengaturan urutan & visibilitas kartu (`Atur`).
- **7 Standar Rujukan Klinis yang Dapat Dipilih:** Kemenkes RI, WHO Asia-Pasifik, WHO Global, ESC-ESH/InaSH, ACC/AHA, JNC 7, PERKENI/ADA, WHO/IDF, NCEP ATP III, WHO/ESC, RSUP, POCT, IRA/ACR, IFCC DiaSys, Roche Cobas, dan IFCC P-5-P.
- **Pengingat Minum Obat & Insidental (PRN):** Jadwal rutin, durasi terbatas (misal antibiotik 5 hari), pemantauan sisa stok + notifikasi lokal, dan catatan obat insidental.
- **Multi-Profil Keluarga & Privasi Lokal:** Kelola profil anggota keluarga terpisah secara offline, dilengkapi **Kunci Biometrik / PIN** bawaan Android.
- **Cadangan `.catatsehat` (Android SAF):** Kompresi Gzip + opsional enkripsi **AES-256-GCM (PBKDF2-HMAC-SHA256 100.000 iterasi)**, simpan/pulihkan langsung ke Google Drive, OneDrive, atau memori HP.
- **Laporan PDF Dokter, Mode HBPM 7 Hari, Kontrol & Lab, Lampiran Foto Lab/Resep, Android Health Connect, dan Home Screen Widget.**

---

## Build dari Source

Prasyarat: **JDK 21** dan **Android SDK 36**.

```bash
git clone https://github.com/binolus/catat-sehat.git
cd catat-sehat
./gradlew testReleaseUnitTest
./gradlew assembleRelease
```

> Untuk menandatangani rilis produksi dengan keystore sendiri, buat `key.properties` di root repo berisi `storePassword`, `keyPassword`, `keyAlias`, dan `storeFile` (file ini masuk `.gitignore`).

---

## Catatan Medis

Catat Sehat adalah alat bantu pencatatan mandiri, **bukan alat diagnosis medis**. Konsultasikan hasil pemeriksaan laboratorium maupun keputusan pengobatan dengan dokter atau tenaga kesehatan.

## Lisensi

Dirilis di bawah lisensi **GNU General Public License v3.0 (GPLv3)**, lihat file [LICENSE](LICENSE).
