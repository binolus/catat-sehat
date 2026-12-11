import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../data/csv_export_service.dart';
import '../data/database_helper.dart';
import '../data/pdf_report_service.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'family_profiles_screen.dart';
import 'pdf_preview_screen.dart';
import 'reference_standards_screen.dart';

class ProfileTab extends StatefulWidget {
  final UserProfile profile;
  final ProfileStats stats;
  final Future<void> Function(UserProfile updated) onProfileUpdated;

  const ProfileTab({
    super.key,
    required this.profile,
    required this.stats,
    required this.onProfileUpdated,
  });

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  Future<void> _openFamilyProfiles() async {
    final activeId = DatabaseHelper.instance.activeProfileId ?? widget.profile.id;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FamilyProfilesScreen(
          activeProfileId: activeId,
          onProfileSwitched: (_) async {
            // Reload dashboard by notifying parent
            await widget.onProfileUpdated(widget.profile);
          },
        ),
      ),
    );
    // After returning from family profiles, reload parent
    await widget.onProfileUpdated(widget.profile);
  }

  late TextEditingController _nameCtrl;
  late Gender _gender;
  String? _photoPath;
  bool _saving = false;
  bool _busyPdf = false;
  bool _busyCsv = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.profile.name);
    _gender = widget.profile.gender;
    _photoPath = widget.profile.photoPath;
  }

  @override
  void didUpdateWidget(covariant ProfileTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile.name != widget.profile.name &&
        _nameCtrl.text == oldWidget.profile.name) {
      _nameCtrl.text = widget.profile.name;
    }
    if (oldWidget.profile.gender != widget.profile.gender) {
      _gender = widget.profile.gender;
    }
    if (oldWidget.profile.photoPath != widget.profile.photoPath) {
      _photoPath = widget.profile.photoPath;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _snack(String msg, {Duration duration = const Duration(seconds: 3)}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: duration),
    );
  }

  Future<void> _pickPhoto() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 85,
      );
      if (picked == null) return;

      final appDir = await getApplicationSupportDirectory();
      final ext =
          p.extension(picked.path).isEmpty ? '.jpg' : p.extension(picked.path);
      final targetPath = p.join(
        appDir.path,
        'profile_avatar_${DateTime.now().millisecondsSinceEpoch}$ext',
      );
      await File(picked.path).copy(targetPath);

      final oldPath = _photoPath;
      if (oldPath != null && oldPath != targetPath) {
        final oldFile = File(oldPath);
        if (oldFile.existsSync()) {
          await oldFile.delete();
        }
      }

      final next = widget.profile.copyWith(
        name: _nameCtrl.text.trim().isEmpty
            ? widget.profile.name
            : _nameCtrl.text.trim(),
        gender: _gender,
        photoPath: targetPath,
      );
      await DatabaseHelper.instance.saveProfile(next);
      if (!mounted) return;
      setState(() => _photoPath = targetPath);
      await widget.onProfileUpdated(next);
      _snack('Foto profil disimpan secara lokal.');
    } catch (e) {
      _snack('Gagal memilih foto: $e');
    }
  }

  Future<void> _removePhoto() async {
    final oldPath = _photoPath;
    if (oldPath != null) {
      final oldFile = File(oldPath);
      if (oldFile.existsSync()) {
        await oldFile.delete();
      }
    }
    final next = widget.profile.copyWith(
      name: _nameCtrl.text.trim().isEmpty
          ? widget.profile.name
          : _nameCtrl.text.trim(),
      gender: _gender,
      clearPhoto: true,
    );
    await DatabaseHelper.instance.saveProfile(next);
    if (!mounted) return;
    setState(() => _photoPath = null);
    await widget.onProfileUpdated(next);
    _snack('Foto profil dihapus.');
  }

  Future<void> _showPhotoActions() async {
    final hasPhoto = _photoPath != null && File(_photoPath!).existsSync();
    if (!hasPhoto) {
      await _pickPhoto();
      return;
    }
    final cs = context.cs;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: cs.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final pcs = ctx.cs;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: pcs.dragHandle,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 14),
                ListTile(
                  leading: Icon(Icons.photo_library_outlined, color: pcs.primary),
                  title: Text(
                    'Ganti Foto Profil',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: pcs.textPrimary,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickPhoto();
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    color: pcs.statusFg(AppColors.highRed),
                  ),
                  title: Text(
                    'Hapus Foto Profil',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: pcs.statusFg(AppColors.highRed),
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _removePhoto();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _saveProfile() async {
    setState(() => _saving = true);
    final nextName =
        _nameCtrl.text.trim().isEmpty ? 'Pengguna' : _nameCtrl.text.trim();
    final next = widget.profile.copyWith(
      name: nextName,
      gender: _gender,
      photoPath: _photoPath,
      clearPhoto: _photoPath == null,
    );
    await DatabaseHelper.instance.saveProfile(next);
    await widget.onProfileUpdated(next);
    if (!mounted) return;
    setState(() => _saving = false);
    FocusScope.of(context).unfocus();
    _snack('Profil tersimpan.');
  }

  Future<void> _openReferenceStandards() async {
    final updated = await Navigator.push<UserProfile>(
      context,
      MaterialPageRoute(
        builder: (_) => ReferenceStandardsScreen(initialProfile: widget.profile),
      ),
    );
    if (updated != null) {
      await widget.onProfileUpdated(updated);
    }
  }

  Future<({DateTime start, DateTime end})?> _pickCustomDateRange() async {
    final cs = context.cs;
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    DateTime startDate = todayDate.subtract(const Duration(days: 30));
    DateTime endDate = todayDate;

    return showModalBottomSheet<({DateTime start, DateTime end})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: cs.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final pcs = ctx.cs;

          Widget dateField({
            required String label,
            required DateTime value,
            required VoidCallback onTap,
          }) {
            return InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: pcs.surfaceAlt,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: pcs.border, width: pcs.borderWidth),
                ),
                child: Row(
                  children: [
                    Icon(Icons.calendar_month_outlined, size: 20, color: pcs.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: pcs.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            formatShortDate(value),
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              color: pcs.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.edit_calendar_outlined, size: 18, color: pcs.textMuted),
                  ],
                ),
              ),
            );
          }

          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: pcs.dragHandle,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Pilih Rentang Tanggal PDF',
                    style: TextStyle(
                      fontSize: 17.5,
                      fontWeight: FontWeight.w800,
                      color: pcs.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Semua catatan kesehatan dalam rentang tanggal ini akan dicetak penuh ke laporan PDF.',
                    style: TextStyle(fontSize: 12.5, color: pcs.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  dateField(
                    label: 'Dari Tanggal',
                    value: startDate,
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: startDate,
                        firstDate: DateTime(2000),
                        lastDate: todayDate,
                        helpText: 'Pilih Tanggal Awal',
                      );
                      if (picked == null) return;
                      setModalState(() {
                        startDate = picked;
                        if (endDate.isBefore(startDate)) {
                          endDate = startDate;
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 10),
                  dateField(
                    label: 'Sampai Tanggal',
                    value: endDate,
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: endDate.isBefore(startDate) ? startDate : endDate,
                        firstDate: startDate,
                        lastDate: todayDate,
                        helpText: 'Pilih Tanggal Akhir',
                      );
                      if (picked == null) return;
                      setModalState(() => endDate = picked);
                    },
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    onPressed: () => Navigator.pop(
                      ctx,
                      (start: startDate, end: endDate),
                    ),
                    icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: const Text('Ekspor PDF Rentang Ini'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _exportDoctorPdf() async {
    final cs = context.cs;
    // -1 = custom date range, 0 = all history, >0 = lastDays
    final choice = await showModalBottomSheet<int?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: cs.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        final pcs = ctx.cs;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: pcs.dragHandle,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Ekspor Ringkasan PDF untuk Dokter',
                  style: TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w800,
                    color: pcs.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pilih rentang riwayat yang ingin dimasukkan ke laporan PDF.',
                  style: TextStyle(fontSize: 12.5, color: pcs.textSecondary),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: Icon(Icons.calendar_today_outlined, color: pcs.primary),
                  title: Text(
                    '30 Hari Terakhir',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: pcs.textPrimary,
                    ),
                  ),
                  onTap: () => Navigator.pop(ctx, 30),
                ),
                ListTile(
                  leading: Icon(Icons.date_range_outlined, color: pcs.primary),
                  title: Text(
                    '90 Hari Terakhir (3 Bulan)',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: pcs.textPrimary,
                    ),
                  ),
                  onTap: () => Navigator.pop(ctx, 90),
                ),
                ListTile(
                  leading: Icon(Icons.history_rounded, color: pcs.primary),
                  title: Text(
                    'Seluruh Riwayat',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: pcs.textPrimary,
                    ),
                  ),
                  onTap: () => Navigator.pop(ctx, 0),
                ),
                ListTile(
                  leading: Icon(Icons.edit_calendar_outlined, color: pcs.primary),
                  title: Text(
                    'Pilih Rentang Tanggal',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: pcs.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    'Tentukan Dari Tanggal & Sampai Tanggal sendiri',
                    style: TextStyle(fontSize: 12, color: pcs.textSecondary),
                  ),
                  onTap: () => Navigator.pop(ctx, -1),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (choice == null || !mounted) return;

    DateTime? startDate;
    DateTime? endDate;
    int? lastDays;

    if (choice == -1) {
      final range = await _pickCustomDateRange();
      if (range == null || !mounted) return;
      startDate = range.start;
      endDate = range.end;
    } else if (choice > 0) {
      lastDays = choice;
    }

    setState(() => _busyPdf = true);
    try {
      final bytes = await PdfReportService.buildSummaryPdf(
        lastDays: lastDays,
        startDate: startDate,
        endDate: endDate,
      );
      final periodLabel = PdfReportService.buildPeriodLabel(
        lastDays: lastDays,
        startDate: startDate,
        endDate: endDate,
      );
      final fileName = PdfReportService.buildFileName(
        lastDays: lastDays,
        startDate: startDate,
        endDate: endDate,
      );
      if (!mounted) return;
      setState(() => _busyPdf = false);
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PdfPreviewScreen(
            pdfBytes: bytes,
            periodLabel: periodLabel,
            suggestedFileName: fileName,
          ),
        ),
      );
    } catch (e) {
      _snack('Gagal membuat PDF: $e');
    } finally {
      if (mounted && _busyPdf) setState(() => _busyPdf = false);
    }
  }

  Future<void> _exportCsv() async {
    setState(() => _busyCsv = true);
    try {
      final uri = await CsvExportService.exportCsvViaSaf();
      if (uri == null) {
        _snack('Ekspor CSV dibatalkan.');
      } else {
        _snack(
          'File CSV berhasil disimpan! Siap dibuka di Excel atau Google Sheets.',
          duration: const Duration(seconds: 4),
        );
      }
    } catch (e) {
      _snack('Gagal mengekspor CSV: $e');
    } finally {
      if (mounted) setState(() => _busyCsv = false);
    }
  }

  Widget _statBox({
    required AppPalette cs,
    required IconData icon,
    required String value,
    required String label,
    Color? color,
  }) {
    final c = color ?? cs.primary;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: cs.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cs.border, width: cs.borderWidth),
          boxShadow: cs.cardShadow,
        ),
        child: Column(
          children: [
            Icon(icon, size: 20, color: c),
            const SizedBox(height: 6),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: cs.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: cs.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final displayName =
        _nameCtrl.text.trim().isEmpty ? widget.profile.name : _nameCtrl.text.trim();
    final lastDateText = widget.stats.lastRecordedAt != null
        ? formatShortDate(widget.stats.lastRecordedAt!)
            .replaceFirst(RegExp(r' \d{4}$'), '')
        : '–';

    final greenFg = cs.statusFg(AppColors.normalGreen);
    final greenBg = cs.statusBg(greenFg, AppColors.normalGreenBg);

    BoxDecoration cardDeco() => BoxDecoration(
          color: cs.cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cs.border, width: cs.borderWidth),
          boxShadow: cs.cardShadow,
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Text(
          'Profil',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: cs.textPrimary,
          ),
        ),
        const SizedBox(height: 14),

        // Avatar & Name hero card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          decoration: cardDeco(),
          child: Column(
            children: [
              GestureDetector(
                onTap: _showPhotoActions,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ProfileAvatar(
                      name: displayName,
                      photoPath: _photoPath,
                      size: 92,
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: cs.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: cs.cardBg, width: 2.5),
                        ),
                        child: Icon(
                          Icons.camera_alt_rounded,
                          size: 16,
                          color: cs.isDark ? const Color(0xFF061526) : Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                displayName,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: cs.textPrimary,
                ),
              ),
              const SizedBox(height: 7),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: greenBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_outline_rounded, size: 13.5, color: greenFg),
                    const SizedBox(width: 5),
                    Text(
                      'Privasi Lokal • Tanpa Akun',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: greenFg,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: _showPhotoActions,
                icon: const Icon(Icons.photo_camera_outlined, size: 17),
                label: Text(
                  _photoPath != null && File(_photoPath!).existsSync()
                      ? 'Ubah atau Hapus Foto'
                      : 'Pilih Foto Profil',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Quick Stats Row
        Row(
          children: [
            _statBox(
              cs: cs,
              icon: Icons.fact_check_outlined,
              value: '${widget.stats.totalRecords}',
              label: 'Total Catatan',
            ),
            const SizedBox(width: 10),
            _statBox(
              cs: cs,
              icon: Icons.medication_outlined,
              value: '${widget.stats.activeMedications}',
              label: 'Obat Aktif',
              color: AppColors.teal,
            ),
            const SizedBox(width: 10),
            _statBox(
              cs: cs,
              icon: Icons.schedule_rounded,
              value: lastDateText,
              label: 'Terakhir Catat',
              color: greenFg,
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Family profile management entry (Multi-Profil Keluarga, v1.2.0)
        OutlinedButton.icon(
          onPressed: _openFamilyProfiles,
          icon: const Icon(Icons.people_alt_outlined, size: 18),
          label: const Text('Kelola Profil Keluarga'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Doctor PDF Export Card (tepat di bawah ringkasan statistik)
        Container(
          padding: const EdgeInsets.all(18),
          decoration: cardDeco(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.picture_as_pdf_outlined, size: 19, color: AppColors.teal),
                  const SizedBox(width: 8),
                  Text(
                    'Laporan PDF untuk Dokter',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: cs.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Cetak ringkasan hasil pemeriksaan & jadwal obat aktif untuk dibawa saat kontrol. Bisa pilih 30 hari, 90 hari, seluruh riwayat, atau rentang tanggal sendiri.',
                style: TextStyle(
                  fontSize: 12.3,
                  height: 1.42,
                  color: cs.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _busyPdf ? null : _exportDoctorPdf,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: Text(_busyPdf ? 'Menyiapkan PDF...' : 'Lihat & Ekspor PDF untuk Dokter'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _busyCsv ? null : _exportCsv,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.table_chart_outlined, size: 18),
                label: Text(_busyCsv ? 'Menyiapkan CSV...' : 'Ekspor CSV / Spreadsheet'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Name & Gender form card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: cardDeco(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Identitas Ringkas',
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: cs.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Cukup foto & nama panggilan saja. Tidak perlu NIK, email, atau nomor HP.',
                style: TextStyle(
                  fontSize: 12.2,
                  color: cs.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _nameCtrl,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Nama Panggilan',
                  hintText: 'Masukkan nama Anda',
                  prefixIcon: Icon(Icons.badge_outlined, size: 20),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Jenis Kelamin (batas normal Asam Urat, HDL, SGOT/SGPT & Kreatinin)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: cs.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: Gender.values.map((g) {
                  final sel = g == _gender;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: g == Gender.male ? 8 : 0),
                      child: ChoiceChip(
                        label: Center(child: Text(g.label)),
                        selected: sel,
                        onSelected: (_) => setState(() => _gender = g),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _saving ? null : _saveProfile,
                child: Text(_saving ? 'Menyimpan...' : 'Simpan Profil'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Reference Standards Card
        Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: cardDeco(),
          child: Material(
            type: MaterialType.transparency,
            child: ListTile(
            onTap: _openReferenceStandards,
            leading: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(Icons.tune_rounded, size: 20, color: cs.primary),
            ),
            title: Text(
              'Standar Rujukan Medis',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14.5,
                color: cs.textPrimary,
              ),
            ),
            subtitle: Text(
              'Atur pedoman klinis & lab untuk 7 metrik dari satu tempat',
              style: TextStyle(fontSize: 12, color: cs.textSecondary),
            ),
            trailing: Icon(Icons.chevron_right_rounded, color: cs.textMuted),
          ),
          ),
        ),
      ],
    );
  }
}
