import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../data/backup_service.dart';
import '../data/database_helper.dart';
import '../data/pdf_report_service.dart';
import '../data/update_service.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'changelog_screen.dart';
import 'reference_standards_screen.dart';

class ProfileTab extends StatefulWidget {
  final UserProfile profile;
  final ProfileStats stats;
  final Future<void> Function(UserProfile updated) onProfileUpdated;
  final Future<void> Function() onDataRestored;

  const ProfileTab({
    super.key,
    required this.profile,
    required this.stats,
    required this.onProfileUpdated,
    required this.onDataRestored,
  });

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  late TextEditingController _nameCtrl;
  late Gender _gender;
  String? _photoPath;
  bool _saving = false;
  bool _busyAction = false;
  bool _checkingUpdate = false;
  String _appVersion = '1.1.2';

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.profile.name);
    _gender = widget.profile.gender;
    _photoPath = widget.profile.photoPath;
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    final v = await UpdateService.getCurrentVersion();
    if (!mounted) return;
    setState(() => _appVersion = v);
  }

  Future<void> _checkAppUpdate() async {
    if (_checkingUpdate) return;
    setState(() => _checkingUpdate = true);
    try {
      final info = await UpdateService.checkForUpdate();
      if (!mounted) return;
      if (info.hasUpdate) {
        await showUpdateDialogSheet(context, info);
      } else if (info.noReleasePublishedYet) {
        _snack(
          'Belum ada rilis di GitHub (${UpdateService.githubRepo}). Versi terpasang: v${info.currentVersion}.',
          duration: const Duration(seconds: 4),
        );
      } else {
        _snack('Catat Sehat sudah versi terbaru (v${info.currentVersion}).');
      }
    } on UpdateException catch (e) {
      _snack(e.message, duration: const Duration(seconds: 4));
    } catch (e) {
      _snack('Gagal memeriksa pembaruan: $e');
    } finally {
      if (mounted) setState(() => _checkingUpdate = false);
    }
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

  Future<void> _updateAppearance(UserProfile next) async {
    await DatabaseHelper.instance.saveProfile(next);
    AppSettingsController.instance.applyProfile(next);
    await widget.onProfileUpdated(next);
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

  Future<void> _toggleAppLock(bool enable) async {
    final auth = LocalAuthentication();
    if (enable) {
      try {
        final supported = await auth.isDeviceSupported();
        if (!supported) {
          _snack('Perangkat ini belum mengaktifkan kunci layar atau biometrik.');
          return;
        }
        final ok = await auth.authenticate(
          localizedReason: 'Verifikasi untuk mengaktifkan Kunci Catat Sehat',
          biometricOnly: false,
          persistAcrossBackgrounding: true,
        );
        if (!ok) {
          _snack('Verifikasi dibatalkan.');
          return;
        }
      } catch (e) {
        _snack('Biometrik/kunci perangkat tidak tersedia: $e');
        return;
      }
    }
    final next = widget.profile.copyWith(appLockEnabled: enable);
    await DatabaseHelper.instance.saveProfile(next);
    await widget.onProfileUpdated(next);
    _snack(
      enable
          ? 'Kunci Aplikasi aktif. Catat Sehat akan meminta verifikasi saat dibuka.'
          : 'Kunci Aplikasi dinonaktifkan.',
    );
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

  Future<void> _exportCatatSehatBackup() async {
    final pwdCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool usePassword = false;
    bool obscure = true;
    String? errText;
    final cs = context.cs;

    final result = await showModalBottomSheet<({bool proceed, String? password})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: cs.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final pcs = ctx.cs;
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 22,
            ),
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
                  'Simpan Backup .catatsehat',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: pcs.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Di Android, Anda dapat menyimpan langsung ke Google Drive, OneDrive, atau penyimpanan perangkat lewat pemilih berkas sistem.',
                  style: TextStyle(fontSize: 12.5, color: pcs.textSecondary),
                ),
                const SizedBox(height: 12),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  value: usePassword,
                  onChanged: (v) => setModalState(() {
                    usePassword = v;
                    errText = null;
                  }),
                  title: Text(
                    'Kunci dengan Kata Sandi (AES-256)',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: pcs.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    'Disarankan jika menyimpan backup ke Google Drive.',
                    style: TextStyle(fontSize: 12, color: pcs.textSecondary),
                  ),
                ),
                if (usePassword) ...[
                  const SizedBox(height: 8),
                  TextField(
                    controller: pwdCtrl,
                    obscureText: obscure,
                    decoration: InputDecoration(
                      labelText: 'Kata Sandi Backup',
                      suffixIcon: IconButton(
                        icon: Icon(obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined),
                        onPressed: () => setModalState(() => obscure = !obscure),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: confirmCtrl,
                    obscureText: obscure,
                    decoration: const InputDecoration(
                      labelText: 'Ulangi Kata Sandi',
                    ),
                  ),
                  if (errText != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      errText!,
                      style: TextStyle(
                        fontSize: 12.2,
                        color: pcs.statusFg(AppColors.highRed),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () {
                    if (usePassword) {
                      final p1 = pwdCtrl.text.trim();
                      final p2 = confirmCtrl.text.trim();
                      if (p1.length < 4) {
                        setModalState(
                            () => errText = 'Kata sandi minimal 4 karakter.');
                        return;
                      }
                      if (p1 != p2) {
                        setModalState(
                            () => errText = 'Konfirmasi kata sandi tidak cocok.');
                        return;
                      }
                      Navigator.pop(ctx, (proceed: true, password: p1));
                    } else {
                      Navigator.pop(ctx, (proceed: true, password: null));
                    }
                  },
                  icon: const Icon(Icons.cloud_upload_outlined, size: 18),
                  label: const Text('Pilih Lokasi Simpan'),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (result == null || !result.proceed) return;

    setState(() => _busyAction = true);
    try {
      final savedUri =
          await BackupService.exportBackupViaSaf(password: result.password);
      if (savedUri == null) {
        _snack('Penyimpanan backup dibatalkan.');
      } else {
        final lockNote =
            result.password != null ? ' (terenkripsi AES-256)' : '';
        _snack(
          'Backup .catatsehat$lockNote berhasil disimpan!',
          duration: const Duration(seconds: 4),
        );
      }
    } catch (e) {
      _snack('Gagal menyimpan backup: $e');
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _restoreCatatSehatBackup() async {
    setState(() => _busyAction = true);
    ({String fileName, dynamic bytes})? picked;
    try {
      picked = await BackupService.pickBackupFile();
    } catch (e) {
      _snack('Gagal membuka pemilih file: $e');
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
    if (picked == null || !mounted) return;

    final fileBytes = picked.bytes;
    final encrypted = CatatSehatBackupCodec.isEncrypted(fileBytes);

    final pwdCtrl = TextEditingController();
    bool obscure = true;
    RestoreMode selectedMode = RestoreMode.merge;

    final confirmed = await showDialog<RestoreMode>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) {
          final pcs = ctx.cs;
          Widget modeOption({
            required RestoreMode mode,
            required String title,
            required String subtitle,
            required IconData icon,
          }) {
            final sel = selectedMode == mode;
            return InkWell(
              onTap: () => setDlgState(() => selectedMode = mode),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: sel ? pcs.primary.withValues(alpha: 0.12) : pcs.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: sel ? pcs.primary : pcs.border,
                    width: sel ? 1.5 : pcs.borderWidth,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      sel
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_off_rounded,
                      size: 19,
                      color: sel ? pcs.primary : pcs.textMuted,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(icon, size: 15, color: sel ? pcs.primary : pcs.textSecondary),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  title,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: sel ? pcs.primary : pcs.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            style: TextStyle(
                              fontSize: 11.8,
                              color: pcs.textSecondary,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return AlertDialog(
            title: const Text('Pulihkan Backup'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'File: ${picked!.fileName}',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                      color: pcs.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  modeOption(
                    mode: RestoreMode.merge,
                    title: 'Gabung Data (Disarankan)',
                    subtitle:
                        'Tambahkan riwayat dari backup tanpa menghapus data saat ini. Catatan identik dilewati otomatis.',
                    icon: Icons.merge_rounded,
                  ),
                  const SizedBox(height: 8),
                  modeOption(
                    mode: RestoreMode.overwrite,
                    title: 'Timpa Semua Data',
                    subtitle:
                        'Ganti seluruh riwayat kesehatan, profil, dan jadwal obat dengan isi file backup.',
                    icon: Icons.sync_problem_rounded,
                  ),
                  if (encrypted) ...[
                    const SizedBox(height: 14),
                    TextField(
                      controller: pwdCtrl,
                      obscureText: obscure,
                      decoration: InputDecoration(
                        labelText: 'Kata Sandi Backup',
                        suffixIcon: IconButton(
                          icon: Icon(obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined),
                          onPressed: () => setDlgState(() => obscure = !obscure),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, selectedMode),
                child: Text(
                  selectedMode == RestoreMode.merge ? 'Gabung Data' : 'Timpa Data',
                ),
              ),
            ],
          );
        },
      ),
    );

    if (confirmed == null || !mounted) return;

    setState(() => _busyAction = true);
    try {
      final result = await BackupService.restoreFromBytes(
        fileBytes,
        password: encrypted ? pwdCtrl.text : null,
        mode: confirmed,
      );
      await widget.onDataRestored();
      if (result.mode == RestoreMode.merge) {
        _snack(
          'Gabung selesai: ${result.addedRecords} catatan ditambahkan'
          '${result.skippedDuplicates > 0 ? ', ${result.skippedDuplicates} duplikat dilewati' : ''}.',
          duration: const Duration(seconds: 4),
        );
      } else {
        _snack(
          'Backup berhasil dipulihkan (${result.addedRecords} catatan kesehatan).',
          duration: const Duration(seconds: 4),
        );
      }
    } on BackupException catch (e) {
      _snack(e.message, duration: const Duration(seconds: 4));
    } catch (e) {
      _snack('Gagal memulihkan backup: $e', duration: const Duration(seconds: 4));
    } finally {
      if (mounted) setState(() => _busyAction = false);
    }
  }

  Future<void> _exportDoctorPdf() async {
    final cs = context.cs;
    final days = await showModalBottomSheet<int?>(
      context: context,
      backgroundColor: cs.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        final pcs = ctx.cs;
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
                  title: Text('30 Hari Terakhir',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: pcs.textPrimary)),
                  onTap: () => Navigator.pop(ctx, 30),
                ),
                ListTile(
                  leading: Icon(Icons.date_range_outlined, color: pcs.primary),
                  title: Text('90 Hari Terakhir (3 Bulan)',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: pcs.textPrimary)),
                  onTap: () => Navigator.pop(ctx, 90),
                ),
                ListTile(
                  leading: Icon(Icons.history_rounded, color: pcs.primary),
                  title: Text('Seluruh Riwayat',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: pcs.textPrimary)),
                  onTap: () => Navigator.pop(ctx, 0),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (days == null) return;
    setState(() => _busyAction = true);
    try {
      final uri = await PdfReportService.exportPdfViaSaf(
        lastDays: days == 0 ? null : days,
      );
      if (uri == null) {
        _snack('Ekspor PDF dibatalkan.');
      } else {
        _snack(
          'Ringkasan PDF berhasil disimpan!',
          duration: const Duration(seconds: 4),
        );
      }
    } catch (e) {
      _snack('Gagal membuat PDF: $e');
    } finally {
      if (mounted) setState(() => _busyAction = false);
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

        // Tampilan & Aksesibilitas (Mode Gelap, Huruf Besar, Kontras Tinggi)
        Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          decoration: cardDeco(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.palette_outlined, size: 19, color: cs.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Tampilan & Aksesibilitas',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: cs.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Tema Aplikasi',
                style: TextStyle(
                  fontSize: 12.2,
                  fontWeight: FontWeight.w600,
                  color: cs.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: cs.segmentTrack,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: AppThemeMode.values.map((m) {
                    final sel = widget.profile.themeMode == m;
                    final icon = switch (m) {
                      AppThemeMode.system => Icons.brightness_auto_rounded,
                      AppThemeMode.light => Icons.light_mode_rounded,
                      AppThemeMode.dark => Icons.dark_mode_rounded,
                    };
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => _updateAppearance(
                          widget.profile.copyWith(themeMode: m),
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: sel ? cs.cardBg : Colors.transparent,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                icon,
                                size: 15,
                                color: sel ? cs.primary : cs.textSecondary,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  m.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12.2,
                                    fontWeight:
                                        sel ? FontWeight.w700 : FontWeight.w500,
                                    color: sel ? cs.primary : cs.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: widget.profile.largeTextEnabled,
                onChanged: (v) => _updateAppearance(
                  widget.profile.copyWith(largeTextEnabled: v),
                ),
                secondary: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.text_fields_rounded, size: 20, color: cs.primary),
                ),
                title: Text(
                  'Mode Huruf Besar',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: cs.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Perbesar ukuran teks agar lebih nyaman dibaca',
                  style: TextStyle(fontSize: 12, color: cs.textSecondary),
                ),
              ),
              Divider(height: 1, color: cs.border),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: widget.profile.highContrastEnabled,
                onChanged: (v) => _updateAppearance(
                  widget.profile.copyWith(highContrastEnabled: v),
                ),
                secondary: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.contrast_rounded, size: 20, color: cs.primary),
                ),
                title: Text(
                  'Mode Kontras Tinggi',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: cs.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Pertegas warna teks, batas kartu, dan badge status',
                  style: TextStyle(fontSize: 12, color: cs.textSecondary),
                ),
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

        // Reference Standards + Security Card
        Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: cardDeco(),
          child: Column(
            children: [
              ListTile(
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
              Divider(height: 1, indent: 16, endIndent: 16, color: cs.border),
              SwitchListTile.adaptive(
                value: widget.profile.appLockEnabled,
                onChanged: _toggleAppLock,
                secondary: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: greenBg,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(Icons.fingerprint_rounded, size: 21, color: greenFg),
                ),
                title: Text(
                  'Kunci Aplikasi (Biometrik / PIN)',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: cs.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Minta sidik jari, wajah, atau PIN saat membuka Catat Sehat',
                  style: TextStyle(fontSize: 12, color: cs.textSecondary),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Backup .catatsehat & Doctor PDF Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: cardDeco(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.cloud_done_outlined, size: 19, color: cs.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Cadangan & Laporan Dokter',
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
                'Format .catatsehat (terkompresi & opsional enkripsi AES-256). Pulihkan dengan Mode Gabung (anti-duplikat) atau Timpa Semua Data.',
                style: TextStyle(
                  fontSize: 12.3,
                  height: 1.42,
                  color: cs.textSecondary,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _busyAction ? null : _exportCatatSehatBackup,
                icon: const Icon(Icons.backup_outlined, size: 18),
                label: const Text('Simpan Backup (.catatsehat)'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _busyAction ? null : _restoreCatatSehatBackup,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.restore_rounded, size: 18),
                label: const Text('Pulihkan Backup (.catatsehat)'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _busyAction ? null : _exportDoctorPdf,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  foregroundColor: AppColors.teal,
                  side: BorderSide(color: AppColors.teal.withValues(alpha: 0.55)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: const Text('Ekspor Ringkasan PDF untuk Dokter'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // App Update & About Card (GitHub Releases)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: cardDeco(),
          child: Column(
            children: [
              ListTile(
                onTap: _checkingUpdate ? null : _checkAppUpdate,
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: _checkingUpdate
                      ? const Padding(
                          padding: EdgeInsets.all(9),
                          child: CircularProgressIndicator(strokeWidth: 2.2),
                        )
                      : Icon(
                          Icons.system_update_rounded,
                          size: 20,
                          color: cs.primary,
                        ),
                ),
                title: Text(
                  'Cek Pembaruan Aplikasi',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: cs.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'GitHub Releases • ${UpdateService.githubRepo}',
                  style: TextStyle(fontSize: 12, color: cs.textSecondary),
                ),
                trailing: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: cs.infoBannerBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'v$_appVersion',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: cs.primary,
                    ),
                  ),
                ),
              ),
              Divider(height: 1, indent: 16, endIndent: 16, color: cs.border),
              ListTile(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChangelogScreen(currentVersion: _appVersion),
                  ),
                ),
                leading: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    Icons.history_edu_rounded,
                    size: 20,
                    color: cs.primary,
                  ),
                ),
                title: Text(
                  'Catatan Rilis (Changelog)',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: cs.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Lihat daftar fitur baru & perbaikan tiap versi (offline)',
                  style: TextStyle(fontSize: 12, color: cs.textSecondary),
                ),
                trailing: Icon(Icons.chevron_right_rounded, color: cs.textMuted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Catat Sehat v$_appVersion • GPLv3 • 100% Offline & Privat',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11.5, color: cs.textMuted),
        ),
      ],
    );
  }
}
