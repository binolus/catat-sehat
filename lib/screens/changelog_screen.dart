import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

enum ChangelogBadgeType { feature, fix, improvement }

class ChangelogEntry {
  final ChangelogBadgeType type;
  final String title;
  final String description;

  const ChangelogEntry({
    required this.type,
    required this.title,
    required this.description,
  });
}

class ChangelogRelease {
  final String version;
  final List<ChangelogEntry> items;

  const ChangelogRelease({
    required this.version,
    required this.items,
  });
}

class AppChangelogs {
  static const List<ChangelogRelease> releases = [
    ChangelogRelease(
      version: '1.5.1',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.fix,
          title: 'Perbaikan OCR Offline di Build Rilis Android',
          description:
              'Memperbaiki error OCR_ERROR (NullPointerException) saat membaca foto alat tensi dan lembar lab dengan pembacaan Bitmap + rotasi EXIF langsung serta aturan ProGuard/R8 untuk ML Kit.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Widget Layar Utama Desain Baru (Aksen Medis Kontras) & Tema Otomatis',
          description:
              'Tampilan widget diperbarui dengan pita header teal khas Catat Sehat, lencana status klinis Tensi & Gula, dukungan otomatis Mode Terang / Gelap / Ikuti Sistem, serta tombol Minum yang langsung lanjut ke jadwal obat berikutnya di layar depan.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Simpan Langsung Hasil OCR Lembar Lab (Setelah Konfirmasi)',
          description:
              'Angka yang terbaca dari foto lembar lab kini bisa langsung diedit, dicentang per metrik, dan disimpan otomatis ke catatan kesehatan.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Auto-Tampilkan Kartu Health Connect & Perapian Menu Pengaturan',
          description:
              'Menambahkan tombol 1-ketuk untuk menampilkan kartu SpO2/Tidur setelah sinkronisasi Health Connect, panduan singkat menghubungkan smartwatch, serta label kelompok di halaman Pengaturan.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.5.0',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Sinkronisasi Lokal Android Health Connect',
          description:
              'Tarik data Detak Jantung, SpO2, dan Durasi Tidur dari smartwatch/gelang pintar (Realme Link via Google Fit, Samsung Health, Mi Fitness, Zepp, Fitbit) secara 100% lokal di perangkat tanpa akun dan tanpa server cloud.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Widget Layar Utama Android',
          description:
              'Tampilkan jadwal minum obat berikutnya dengan tombol centang Minum langsung dari layar depan beserta ringkasan tekanan darah dan gula darah terakhir.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Pengingat Cadangan Berkala (.catatsehat)',
          description:
              'Atur pengingat cadangan otomatis tiap 7, 14, 30, 60, atau 90 hari beserta catatan waktu cadangan terakhir di menu Pengaturan.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Bantu Baca Angka dari Foto (OCR Offline di Perangkat)',
          description:
              'Baca angka layar alat tensi digital maupun lembar hasil lab langsung di perangkat tanpa internet (ML Kit on-device), tetap dengan konfirmasi manual sebelum disimpan.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Penyempurnaan Navigasi, Beranda & Form Catat Obat',
          description:
              'Tombol kembali dari tab Obat/Profil/Pengaturan kembali ke Beranda dulu, teks strip obat selesai di Beranda tidak lagi terpotong elipsis, tombol diubah menjadi Catat Obat dengan pilihan ubah tanggal & jam, serta ekspor CSV dihapus agar lebih ringkas.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.4.1',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Navigasi 4 Tab dengan Dasbor Obat Tersendiri',
          description:
              'Pengelolaan minum obat kini memiliki tab Obat tersendiri di navigasi bawah (Beranda, Obat, Profil, Pengaturan) lengkap dengan kartu progres harian, sementara Beranda cukup menampilkan strip pengingat ringkas 1 baris.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Pratinjau Laporan PDF di Dalam Aplikasi',
          description:
              'Laporan PDF Dokter kini bisa langsung dilihat dan diperbesar di layar HP tanpa harus menyimpan file terlebih dahulu, disertai tombol Simpan PDF bila diperlukan.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.fix,
          title: 'Perbaikan Tombol Obat Insidental & Jadwal Rutin',
          description:
              'Memperbaiki label, ikon, dan tinggi tombol di halaman Obat agar tetap 1 baris dan sejajar rapi pada layar HP sempit maupun saat Mode Huruf Besar aktif.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.4.0',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Catat Obat Insidental & Riwayat Obat Harian Gabungan',
          description:
              'Catat obat yang diminum mendadak tanpa jadwal rutin lengkap dengan dosis, jam minum, dan alasan/keluhan (misal pusing atau demam). Tab Riwayat kini mengelompokkan gabungan obat rutin dan insidental per tanggal.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Lewati Notifikasi Obat Bila Sudah Diminum Lebih Awal',
          description:
              'Jika jadwal obat sudah dicentang sebelum jam pengingat hari itu, notifikasi hari ini otomatis dilewati dan langsung dijadwalkan untuk besok pada jam yang sama.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Pengingat Tensi & Mode HBPM (InaSH / AHA / ESC)',
          description:
              'Jadwal pengingat cek tekanan darah berkala (2x/hari pagi & malam, 3x/minggu, atau 1x/minggu), dilengkapi checklist sebelum ukur, timer jeda 1 menit, dan hitung rata-rata otomatis 2x pengukuran.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Lampiran Foto Lembar Lab & Resep (Lokal)',
          description:
              'Simpan foto lembar hasil lab atau resep terkompresi dari kamera maupun galeri ke penyimpanan internal aplikasi tanpa memenuhi galeri utama HP, lengkap dengan filter kategori dan penampil zoom.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: '4 Metrik Opsional Tambahan (HbA1c, SpO2 & Suhu, Tidur, Lingkar Perut)',
          description:
              'Nonaktif secara default dan dapat dinyalakan melalui menu Atur di Beranda, lengkap dengan klasifikasi klinis, grafik tren, serta dukungan penuh cadangan .catatsehat.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Pengingat Kontrol Dokter & Cek Lab Berkala',
          description:
              'Atur pengingat kontrol dokter atau pemeriksaan lab rutin tiap 1, 3, 6, atau 12 bulan dengan hitung mundur hari dan geser jadwal otomatis saat ditandai selesai.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Ringkasan Tren Otomatis Lokal, Laporan PDF Dokter v2 & Ekspor CSV',
          description:
              'Perbandingan tensi pagi vs malam dan kepatuhan obat secara lokal, laporan PDF dokter v2 dengan grafik tren ringkas + obat rutin/insidental + metrik opsional, serta ekspor CSV/Spreadsheet dari tab Profil.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.2.2',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.fix,
          title: 'Perbaikan Refresh Rate 90Hz / 120Hz & Penerapan Saat Aplikasi Dibuka',
          description:
              'Memperbaiki sambungan pengaturan layar ke sistem Android dan menerapkan ulang pilihan refresh rate otomatis setiap kali aplikasi dibuka.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.fix,
          title: 'Perbaikan Cadangan & Pemulihan Multi-Profil Keluarga',
          description:
              'Memisahkan urutan kartu per anggota keluarga serta menjaga data tiap profil tetap terpisah saat memulihkan cadangan satu profil maupun seluruh profil keluarga.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.fix,
          title: 'Pengingat Obat Lintas Profil & Pembersihan APK Lama',
          description:
              'Jadwal minum obat semua anggota keluarga tetap aktif meski berpindah profil (tanpa menghapus notifikasi stok/pembaruan), dan pembersihan otomatis sisa file APK pembaruan kini menyasar folder unduhan aplikasi yang tepat.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Optimasi Kecepatan Buka Aplikasi, Beranda & Enkripsi Cadangan',
          description:
              'Memuat data terbaru Beranda lebih ringan, menambah indeks database SQLite, mencegah cek pembaruan ganda (notifikasi cukup 1x per versi baru), serta memproses enkripsi cadangan di latar belakang agar layar tetap mulus.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.2.1',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.fix,
          title: 'Refresh Rate Layar 90Hz / 120Hz di ColorOS / Realme UI',
          description:
              'Perbaikan agar pilihan refresh rate 90Hz dan 120Hz benar-benar diterapkan di HP dengan ColorOS / Realme UI (misal Realme GT7). Kini menggunakan mode tampilan yang didukung sistem secara langsung, sehingga refresh rate tidak lagi tertahan di 60Hz.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Akses Kelola Profil Keluarga dari Tab Profil',
          description:
              'Tombol "Kelola Profil Keluarga" kini tersedia langsung di tab Profil, sehingga lebih mudah menambah, mengubah, atau berpindah profil anggota keluarga.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.2.0',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Multi-Profil Keluarga',
          description:
              'Tambah, ubah, dan berpindah antar profil anggota keluarga. Tiap profil punya catatan kesehatan, jadwal obat, dan standar lab sendiri. Berpindah atau menghapus profil tidak pernah menghapus catatan kesehatan profil lain.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Cadangan per Profil atau Semua Profil',
          description:
              'Saat ekspor .catatsehat, pilih apakah hanya mencadangkan profil yang sedang aktif atau seluruh data seluruh anggota keluarga sekaligus.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Refresh Rate Layar 90Hz / 120Hz',
          description:
              'Pengaturan baru untuk memilih refresh rate layar sesuai dukungan perangkat: 60Hz, 90Hz, atau 120Hz.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Notifikasi Pembaruan Otomatis',
          description:
              'Sakelar di Pengaturan untuk memberi tahu lewat notifikasi saat ada versi baru Catat Sehat di GitHub, tanpa perlu membuka aplikasi.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Pembersihan File APK Pembaruan',
          description:
              'File APK pembaruan yang sudah terpasang otomatis dibersihkan dari penyimpanan, tidak menumpuk di memori perangkat.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.1.8',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Rata-rata Otomatis Titik Grafik Tren (Minggu, Bulan & 1 Tahun)',
          description:
              'Di semua 7 metrik kesehatan, beberapa catatan pada tanggal yang sama di grafik Minggu dan Bulan kini digabung menjadi 1 titik rata-rata harian (tidak lagi memunculkan tanggal ganda). Di grafik 1 Tahun, catatan pada bulan yang sama digabung menjadi 1 titik rata-rata bulanan. Grafik Hari dan daftar Riwayat Pencatatan tetap menampilkan tiap catatan lengkap dengan jam aslinya.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.1.7',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.fix,
          title: 'Perbaikan Notifikasi Pengingat Obat (Zona Waktu, Receiver & Doze)',
          description:
              'Mendaftarkan receiver jadwal & pemulihan setelah restart HP di AndroidManifest, memakai zona waktu lokal perangkat (WIB/WITA/WIT) alih-alih UTC, serta mengganti penjadwalan ke mode alarm tepat waktu agar tahan Doze.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Pengaturan Notifikasi & Pengingat',
          description:
              'Sakelar nyala/mati pengingat minum obat dan peringatan stok, cek status izin notifikasi, alarm tepat waktu, dan penghemat baterai, tombol Tes Notifikasi, serta pintasan ke pengaturan nada sistem.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Edit Jam Minum di Riwayat Obat',
          description:
              'Ketuk catatan obat yang sudah diminum di tab Hari Ini atau Riwayat untuk mengubah jam aktual minum obat (untuk kasus obat sudah diminum tapi terlambat menekan tombol Minum).',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Ekspor PDF Rentang Tanggal Kustom',
          description:
              'Pilihan Pilih Rentang Tanggal dengan pemilih Dari Tanggal dan Sampai Tanggal terpisah di samping 30 hari, 90 hari, dan seluruh riwayat. Semua catatan pada rentang pilihan dicetak penuh.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Navigasi 3 Tab (Beranda, Profil, Pengaturan)',
          description:
              'Menu Tampilan & Aksesibilitas, Notifikasi, Kunci Aplikasi, Cadangan .catatsehat, Cek Pembaruan, dan Catatan Rilis dipindah ke tab Pengaturan. Kartu Ekspor PDF Dokter tetap di tab Profil tepat di bawah ringkasan statistik.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.1.6',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Unduhan Pembaruan Lebih Ringan (Split APK)',
          description:
              'Rilis menyediakan APK khusus arm64-v8a (~25 MB) dan cadangan universal. Aplikasi otomatis memilih paket yang cocok dengan CPU HP sehingga unduhan update jauh lebih hemat kuota.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.1.5',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.fix,
          title: 'Posisi Isi Kartu Pengingat Minum Obat di Beranda',
          description:
              'Ikon, teks, dan tombol saat belum ada jadwal obat kini rata tengah secara konsisten di semua ukuran layar HP.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Label Kartu & Tombol Pengingat Minum Obat',
          description:
              'Mengganti judul "Tindak Lanjut Kesehatan" di Beranda menjadi "Pengingat Minum Obat" dan melengkapi teks tombol menjadi "Buat Pengingat Minum Obat".',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.1.4',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Setup Profil Awal (First-Time Onboarding)',
          description:
              'Saat instalasi baru, isi foto profil (opsional), nama panggilan, dan jenis kelamin dalam satu layar. Dilengkapi tombol Lewati dan Pulihkan Backup (.catatsehat). Pengguna lama saat update otomatis melewati layar ini.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Format Catatan Rilis Lebih Ringkas',
          description:
              'Menghapus judul slogan pada daftar catatan rilis agar langsung menampilkan nomor versi dan poin perubahan.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.1.3',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.fix,
          title: 'Unduhan Pembaruan Tahan Latar Belakang',
          description:
              'Unduhan APK memakai layanan DownloadManager bawaan Android sehingga tetap berjalan tanpa error meski keluar sebentar ke beranda HP.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Tampilan Catatan Pembaruan di Dialog Update',
          description:
              'Daftar perubahan pada dialog update diformat rapi dengan judul dan poin-poin tanpa simbol Markdown mentah.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.fix,
          title: 'Tombol Hapus di Detail Riwayat Diperbaiki',
          description:
              'Proporsi, tinggi, dan ruang teks tombol Hapus serta Edit Catatan sejajar dan tidak terjepit meski Mode Huruf Besar aktif.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Halaman Catatan Rilis (Changelog) Offline',
          description:
              'Lihat riwayat fitur dan perbaikan setiap versi aplikasi kapan saja langsung dari tab Profil.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.1.2',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Detail Riwayat & Edit Catatan (Semua 7 Metrik)',
          description:
              'Ketuk kartu riwayat mana saja untuk melihat tanggal, jam, seluruh nilai parameter, status beserta rentang acuan, dan langsung Edit jika ada salah ketik tanpa perlu hapus ulang.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Mode Gelap, Huruf Besar & Kontras Tinggi',
          description:
              'Atur tema Terang/Gelap/Ikuti Sistem serta tombol cepat huruf besar dan kontras tinggi di Profil.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Catatan Konteks Cepat & Pencarian Riwayat',
          description:
              'Tambahkan tag konteks sekali ketuk (seperti puasa, habis olahraga, kurang tidur) serta cari dan filter riwayat berdasarkan status.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Peringatan Stok Obat Otomatis',
          description:
              'Sisa stok tablet/kapsul otomatis berkurang saat obat ditandai diminum, dilengkapi tombol isi ulang cepat dan notifikasi saat stok menipis.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.fix,
          title: 'Perbaikan & Desain Ulang PDF Dokter',
          description:
              'Menggunakan font Unicode agar bebas simbol kotak silang, footer lebih bersih, serta kolom Alasan / Rentang Nilai dengan badge status berwarna.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Pulihkan Backup Mode Gabung (Merge)',
          description:
              'Gabungkan isi file cadangan .catatsehat dengan catatan lama di HP secara aman (otomatis melewati data duplikat) atau pilih Timpa Semua Data.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.0.0',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: '7 Metrik Kesehatan & Standar Rujukan Fleksibel',
          description:
              'Pantau IMT, Tekanan Darah + Detak Jantung, Gula Darah, Kolesterol & Profil Lipid, Asam Urat, SGOT & SGPT, serta Ureum & Kreatinin lengkap dengan pilihan standar Kemenkes RI, WHO, PERKENI, dan lab.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Pengingat Minum Obat & Beranda Fleksibel',
          description:
              'Atur jadwal pengingat obat harian serta tampilkan/urutkan kartu metrik kesehatan sesuai kebutuhan.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Cadangan Terenkripsi, Kunci Biometrik & PDF Dokter',
          description:
              'Simpan cadangan .catatsehat terenkripsi AES-256, aktifkan kunci sidik jari/PIN, dan ekspor ringkasan PDF untuk konsultasi dokter.',
        ),
      ],
    ),
  ];
}

class ChangelogScreen extends StatelessWidget {
  final String currentVersion;

  const ChangelogScreen({
    super.key,
    required this.currentVersion,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final cleanCurrent = currentVersion.split('+').first.trim();

    return Scaffold(
      backgroundColor: cs.bgBottom,
      appBar: AppBar(
        title: const Text('Catatan Rilis'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
        itemCount: AppChangelogs.releases.length,
        separatorBuilder: (_, _) => const SizedBox(height: 14),
        itemBuilder: (context, index) {
          final rel = AppChangelogs.releases[index];
          final isCurrent = rel.version == cleanCurrent;

          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isCurrent
                    ? cs.primary.withValues(alpha: cs.isHighContrast ? 0.9 : 0.45)
                    : cs.border,
                width: isCurrent ? 1.5 : cs.borderWidth,
              ),
              boxShadow: cs.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: cs.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'v${rel.version}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: cs.isDark
                              ? const Color(0xFF061526)
                              : Colors.white,
                        ),
                      ),
                    ),
                    if (isCurrent)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: cs.statusBg(
                            cs.statusFg(AppColors.normalGreen),
                            const Color(0xFFE8F7EE),
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Versi Terpasang',
                          style: TextStyle(
                            fontSize: 11.2,
                            fontWeight: FontWeight.w700,
                            color: cs.statusFg(AppColors.normalGreen),
                          ),
                        ),
                      ),
                  ],
                ),
                Divider(height: 22, color: cs.border),
                for (int i = 0; i < rel.items.length; i++) ...[
                  if (i > 0) const SizedBox(height: 12),
                  _ChangelogItemRow(entry: rel.items[i]),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ChangelogItemRow extends StatelessWidget {
  final ChangelogEntry entry;

  const _ChangelogItemRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final (label, rawColor, lightBg) = switch (entry.type) {
      ChangelogBadgeType.feature => (
          'Baru',
          AppColors.primary,
          const Color(0xFFEAF3FD),
        ),
      ChangelogBadgeType.fix => (
          'Perbaikan',
          AppColors.normalGreen,
          const Color(0xFFE8F7EE),
        ),
      ChangelogBadgeType.improvement => (
          'Peningkatan',
          AppColors.riskOrange,
          const Color(0xFFFFF4E5),
        ),
    };
    final fg = cs.statusFg(rawColor);
    final bg = cs.statusBg(fg, lightBg);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                entry.title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: cs.textPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          entry.description,
          style: TextStyle(
            fontSize: 12.6,
            height: 1.42,
            color: cs.textSecondary,
          ),
        ),
      ],
    );
  }
}
