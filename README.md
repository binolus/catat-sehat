<p align="center">
  <img src="android/app/src/main/res/drawable-xxhdpi/splash_logo.png" alt="Catat Sehat" width="112" />
</p>

<h1 align="center">Catat Sehat</h1>

<p align="center">
  <strong>Aplikasi pencatatan kesehatan mandiri Android yang 100% offline, ringan, dan privat.</strong><br/>
  Tanpa akun • Tanpa NIK • Tanpa server • Data sepenuhnya di tangan Anda.
</p>

<p align="center">
  <a href="https://binolus.github.io/catat-sehat/">
    <img src="https://img.shields.io/badge/Website-Catat%20Sehat-132238?style=for-the-badge" alt="Website Catat Sehat" />
  </a>
  <a href="https://github.com/binolus/catat-sehat/releases/latest">
    <img src="https://img.shields.io/github/v/release/binolus/catat-sehat?label=Unduh%20APK&color=1976D2&style=for-the-badge" alt="Unduh APK Terbaru" />
  </a>
  <a href="https://github.com/binolus/catat-sehat/actions/workflows/ci.yml">
    <img src="https://img.shields.io/github/actions/workflow/status/binolus/catat-sehat/ci.yml?branch=main&label=CI&style=for-the-badge" alt="CI Status" />
  </a>
  <img src="https://img.shields.io/badge/Platform-Android-04B4AC?style=for-the-badge&logo=android&logoColor=white" alt="Android" />
  <a href="LICENSE">
    <img src="https://img.shields.io/github/license/binolus/catat-sehat?color=1E9E5A&style=for-the-badge" alt="GPLv3 License" />
  </a>
</p>

---

## Tangkapan Layar

| Beranda & Pengingat Obat | Setup Profil Awal | Tekanan Darah & Tren |
| :---: | :---: | :---: |
| <img src="docs/screenshots/01_beranda.png" width="220" alt="Beranda Catat Sehat" /> | <img src="docs/screenshots/05_onboarding.png" width="220" alt="Setup Profil Awal" /> | <img src="docs/screenshots/02_tekanan_darah.png" width="220" alt="Tekanan Darah" /> |

| Kolesterol & Profil Lipid | Profil & Privasi Lokal | Catatan Rilis (Offline) |
| :---: | :---: | :---: |
| <img src="docs/screenshots/03_kolesterol_lipid.png" width="220" alt="Kolesterol & Profil Lipid" /> | <img src="docs/screenshots/04_profil.png" width="220" alt="Profil Privat" /> | <img src="docs/screenshots/06_catatan_rilis.png" width="220" alt="Catatan Rilis Offline" /> |

---

## Fitur Utama

- **Dasbor Kesehatan Kustom**: pantau seluruh metrik dari satu layar, lengkap dengan pengaturan urutan & visibilitas kartu (`Atur`).
- **7 Metrik Kesehatan + Standar Rujukan Klinis yang Dapat Dipilih**: cocokkan klasifikasi aplikasi dengan lembar hasil laboratorium atau pedoman klinis pilihan Anda.
- **Pengingat Minum Obat**: atur jadwal minum obat harian, aturan makan, notifikasi lokal, serta centang kepatuhan harian.
- **Privasi Penuh & Kunci Aplikasi**: seluruh data tersimpan lokal di SQLite perangkat; cukup foto & nama panggilan, plus **Kunci Biometrik / PIN** bawaan perangkat.
- **Backup Unik `.catatsehat` (Android SAF)**: terkompresi Gzip dengan **opsional enkripsi AES-256-GCM (PBKDF2 100.000 iterasi)** — simpan atau pulihkan langsung ke **Google Drive**, OneDrive, atau memori HP lewat pemilih berkas Android tanpa login cloud di dalam aplikasi.
- **Ekspor Ringkasan PDF untuk Dokter**: buat laporan ringkas (30 hari / 90 hari / seluruh riwayat) dalam sekali ketuk.
- **Cek Pembaruan Otomatis**: periksa dan pasang rilis APK terbaru langsung dari GitHub Releases lewat menu **Profil → Cek Pembaruan Aplikasi**.

---

## 7 Metrik & Standar Rujukan yang Didukung

| Metrik | Parameter | Pilihan Standar Rujukan |
| :--- | :--- | :--- |
| **Tinggi & Berat Badan (IMT)** | Tinggi, Berat, IMT | Kemenkes RI, WHO Asia-Pasifik, WHO Global |
| **Tekanan Darah** | Sistolik, Diastolik, Detak Jantung | Kemenkes RI / ESC-ESH / InaSH, ACC/AHA, JNC 7 |
| **Gula Darah** | Sewaktu, Puasa, 2 Jam PP | PERKENI / ADA, WHO / IDF |
| **Kolesterol & Profil Lipid** | Total *(wajib)*, LDL, HDL, Trigliserida *(opsional)* | Kemenkes RI / NCEP ATP III / AHA, WHO / ESC |
| **Asam Urat** | Kadar Asam Urat (berbasis gender) | Kemenkes RI / RSUP, Roche / BioSystems, POCT |
| **Fungsi Hati** | SGOT (AST) & SGPT (ALT) | IFCC / DiaSys, Kemenkes 2011, Roche Cobas, IFCC P-5-P |
| **Fungsi Ginjal** | Ureum & Kreatinin | Kemenkes / Lab RS (Jaffé), Roche Jaffé Gen.2, Enzimatik IDMS |

---

## Cara Pasang (Android)

1. Buka halaman [**Releases Terbaru**](https://github.com/binolus/catat-sehat/releases/latest) dan unduh file `catat-sehat-v*.apk`.
2. Buka file APK di perangkat Android Anda (izinkan *Pasang aplikasi tidak dikenal* jika diminta).
3. Untuk pembaruan berikutnya, buka **Profil → Cek Pembaruan Aplikasi** — data catatan & jadwal obat tetap aman saat diperbarui.

---

## Build dari Source

Prasyarat: **Flutter 3.50+** (Dart 3.14+), **JDK 21**, dan **Android SDK 37**.

```bash
git clone https://github.com/binolus/catat-sehat.git
cd catat-sehat
flutter pub get
flutter test
flutter build apk --release
```

> Untuk menandatangani rilis produksi dengan keystore sendiri, buat `android/key.properties` berisi `storePassword`, `keyPassword`, `keyAlias`, dan `storeFile` (file ini sudah masuk `.gitignore`).

---

## Catatan Medis

Catat Sehat adalah alat bantu pencatatan mandiri, **bukan alat diagnosis medis**. Konsultasikan hasil pemeriksaan laboratorium maupun keputusan pengobatan dengan dokter atau tenaga kesehatan.

## Catatan Pengembangan

Sebagian besar penulisan kode pada proyek ini dibantu oleh AI menggunakan **OpenCode** dengan **Antigravity**. Meski demikian, seluruh fitur, alur pemakaian, dan rilis APK selalu diuji secara mandiri di perangkat Android pribadi sebelum dipublikasikan.

## Roadmap

Lihat rencana pengembangan `v1.1.0` – `v1.5.0` di [ROADMAP.md](ROADMAP.md).

## Lisensi

Dirilis di bawah lisensi **GNU General Public License v3.0 (GPLv3)** — lihat file [LICENSE](LICENSE).
