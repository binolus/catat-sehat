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
      version: '1.5.4',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Tombol "Selesai" untuk Jadwal Obat',
          description:
              'Tandai jadwal obat sebagai Selesai saat stok habis atau masa minum berakhir agar pengingat dan peringatan stok berhenti, tanpa kehilangan riwayat minum obat.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.fix,
          title: 'Riwayat Minum Obat Tetap Utuh Saat Jadwal Dihapus',
          description:
              'Menghapus jadwal pengingat kini mempertahankan riwayat minum obat sebelumnya secara bawaan (dengan opsi konfirmasi bila memang ingin ikut dihapus).',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.5.3',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Jadwal Obat Durasi Terbatas (Misal Antibiotik)',
          description:
              'Jadwal obat kini bisa diatur mulai tanggal tertentu selama jumlah hari yang diinginkan (misal 3, 5, 7, atau 14 hari), lengkap dengan penanda progres hari dan berhenti otomatis setelah selesai.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Kolom Nama Obat & Jumlah Minum Lebih Jelas',
          description:
              'Memperjelas kolom Nama & Kekuatan Obat serta Jumlah Minum + Bentuk/Satuan di form Catat Obat dan Jadwal Obat agar tidak membingungkan.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Form Catat Obat Lebih Bersih',
          description:
              'Saran obat yang pernah dicatat kini hanya muncul saat mengetik nama obat sehingga tampilan form tetap rapi.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.5.2',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Ingat Obat & Saran Otomatis di Form Catat Obat',
          description:
              'Obat yang pernah dicatat kini diingat otomatis dan muncul sebagai pilihan cepat maupun saran saat mengetik untuk diisi dalam 1 klik.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Tombol Mode HBPM Lebih Mudah Dijangkau & Bunyi Timer Selesai',
          description:
              'Tombol Mode HBPM dipindah sejajar di samping Tambah Data Baru di bagian bawah layar Tekanan Darah, dan timer jeda 1 menit kini berbunyi serta bergetar saat selesai.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.fix,
          title: 'Perbaikan Ukuran Widget Layar Utama 4x2',
          description:
              'Tata letak widget dirapatkan agar muat pas di ukuran 4x2 tanpa terpotong.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Penghapusan Menu OCR & Perapian Catatan Rilis',
          description:
              'Menu pembacaan foto OCR dihapus agar ukuran aplikasi kembali ringan, serta seluruh catatan rilis diringkas agar lebih nyaman dibaca.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.5.1',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Desain Baru Widget Layar Utama & Tema Otomatis',
          description:
              'Tampilan widget diperbarui dengan header warna khas, lencana status Tensi & Gula, dukungan Mode Terang/Gelap/Sistem, dan tombol Minum yang langsung lanjut ke jadwal berikutnya.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Auto-Tampilkan Kartu Health Connect & Perapian Pengaturan',
          description:
              'Menambahkan pintasan 1-ketuk untuk menampilkan kartu SpO2/Tidur setelah sinkronisasi Health Connect, panduan singkat menghubungkan smartwatch, serta pengelompokan menu Pengaturan.',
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
              'Tarik data Detak Jantung, SpO2, dan Durasi Tidur dari perangkat wearable secara lokal di perangkat tanpa akun dan tanpa cloud.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Widget Layar Utama Android',
          description:
              'Tampilkan jadwal minum obat berikutnya dengan tombol centang Minum langsung dari layar depan beserta ringkasan tensi dan gula darah terakhir.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Pengingat Cadangan Berkala',
          description:
              'Atur pengingat cadangan otomatis tiap 7, 14, 30, 60, atau 90 hari beserta status waktu cadangan terakhir di Pengaturan.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Penyempurnaan Navigasi, Beranda & Catat Obat',
          description:
              'Tombol kembali dari tab lain kembali ke Beranda dulu, teks status obat di Beranda lebih ringkas, dan form Catat Obat mendukung ubah tanggal serta jam.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.4.1',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Dasbor Obat Tersendiri (Navigasi 4 Tab)',
          description:
              'Pengelolaan minum obat kini memiliki tab Obat tersendiri di navigasi bawah, sementara Beranda menampilkan strip pengingat ringkas 1 baris.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Pratinjau Laporan PDF di Dalam Aplikasi',
          description:
              'Laporan PDF Dokter bisa langsung dilihat dan diperbesar di layar sebelum memilih simpan.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.fix,
          title: 'Perbaikan Tata Letak Tombol di Halaman Obat',
          description:
              'Merapikan proporsi dan label tombol agar tetap sejajar rapi di berbagai ukuran layar dan huruf.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.4.0',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Catat Obat Insidental & Riwayat Harian Gabungan',
          description:
              'Catat obat yang diminum sesuai kebutuhan tanpa jadwal rutin, lengkap dengan riwayat harian gabungan obat rutin dan insidental.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Lewati Notifikasi Obat Bila Sudah Diminum Lebih Awal',
          description:
              'Jika obat sudah dicentang sebelum jam pengingat hari itu, notifikasi hari ini otomatis dilewati.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Pengingat Tensi & Mode HBPM',
          description:
              'Pengingat cek tekanan darah berkala lengkap dengan checklist persiapan, timer jeda 1 menit, dan hitung rata-rata otomatis 2x ukur.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Lampiran Foto Lembar Lab & Resep Lokal',
          description:
              'Simpan foto hasil lab atau resep secara lokal di dalam aplikasi lengkap dengan filter kategori dan penampil zoom.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: '4 Metrik Opsional Tambahan & Pengingat Kontrol Dokter',
          description:
              'Tambahan metrik HbA1c, SpO2 & Suhu, Durasi Tidur, Lingkar Perut (dapat dinyalakan di menu Atur), serta pengingat jadwal kontrol dokter/lab berkala.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Ringkasan Tren Lokal & Laporan PDF Dokter v2',
          description:
              'Ringkasan perbandingan tensi pagi vs malam, kepatuhan obat, dan laporan PDF dokter dengan grafik tren ringkas.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.2.2',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.fix,
          title: 'Perbaikan Refresh Rate Layar & Multi-Profil Keluarga',
          description:
              'Pilihan refresh rate otomatis diterapkan saat aplikasi dibuka, urutan kartu dipisah per anggota keluarga, dan pengingat obat tetap aktif lintas profil.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Peningkatan Kecepatan & Stabilitas',
          description:
              'Pembukaan Beranda lebih ringan, pembersihan berkas pembaruan lebih rapi, dan proses cadangan berjalan lebih mulus.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.2.1',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.fix,
          title: 'Perbaikan Penerapan Refresh Rate 90Hz / 120Hz',
          description:
              'Memperbaiki penerapan pilihan refresh rate tinggi agar lebih konsisten pada berbagai perangkat yang mendukung layar 90Hz atau 120Hz.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Akses Cepat Kelola Profil Keluarga',
          description:
              'Tombol Kelola Profil Keluarga kini tersedia langsung di tab Profil.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.2.0',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Multi-Profil Keluarga & Cadangan Fleksibel',
          description:
              'Kelola beberapa profil anggota keluarga secara terpisah, lengkap dengan pilihan cadangan satu profil atau seluruh keluarga.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Pengaturan Refresh Rate & Notifikasi Pembaruan',
          description:
              'Tambahan pilihan refresh rate layar (60Hz/90Hz/120Hz), notifikasi pembaruan otomatis, serta pembersihan berkas pembaruan lama.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.1.8',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Rata-rata Otomatis Titik Grafik Tren',
          description:
              'Catatan pada hari yang sama di grafik Minggu/Bulan digabung menjadi rata-rata harian, dan pada grafik 1 Tahun menjadi rata-rata bulanan.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.1.7',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.fix,
          title: 'Perbaikan Keandalan Notifikasi Pengingat Obat',
          description:
              'Menyesuaikan penjadwalan notifikasi dengan zona waktu lokal perangkat dan menjaga pengingat tetap aktif setelah perangkat dinyalakan ulang.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Pengaturan Notifikasi, Edit Jam Minum & PDF Rentang Kustom',
          description:
              'Kontrol status izin notifikasi, ubah jam aktual minum obat di riwayat, pilih rentang tanggal sendiri untuk PDF, serta navigasi 3 tab.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.1.6',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.improvement,
          title: 'Unduhan Pembaruan Lebih Ringan',
          description:
              'Aplikasi otomatis memilih paket pembaruan yang paling sesuai dengan perangkat sehingga lebih hemat kuota.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.1.5',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.fix,
          title: 'Perapian Kartu Pengingat Minum Obat di Beranda',
          description:
              'Menyelaraskan tata letak dan label kartu pengingat obat agar konsisten di semua ukuran layar.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.1.4',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Setup Profil Awal',
          description:
              'Layar pengisian profil singkat dan opsi pemulihan cadangan saat aplikasi pertama kali dipasang.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.1.3',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Halaman Catatan Rilis & Perbaikan Unduhan Pembaruan',
          description:
              'Menambahkan halaman catatan rilis offline, pemformatan catatan pembaruan yang rapi, dan unduhan pembaruan yang tetap berjalan di latar belakang.',
        ),
      ],
    ),
    ChangelogRelease(
      version: '1.1.2',
      items: [
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Edit Riwayat, Mode Gelap, Stok Obat & Mode Gabung Cadangan',
          description:
              'Ketuk riwayat untuk melihat detail dan mengedit data, dukungan Mode Gelap/Huruf Besar/Kontras Tinggi, peringatan stok obat, perbaikan tampilan PDF Dokter, serta pemulihan cadangan Mode Gabung.',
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
              'Pantau IMT, Tekanan Darah + Detak Jantung, Gula Darah, Kolesterol, Asam Urat, Fungsi Hati, dan Fungsi Ginjal lengkap dengan pilihan standar rujukan.',
        ),
        ChangelogEntry(
          type: ChangelogBadgeType.feature,
          title: 'Pengingat Minum Obat & Beranda Fleksibel',
          description:
              'Atur jadwal pengingat obat harian serta tampilkan atau urutkan kartu metrik kesehatan sesuai kebutuhan.',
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
