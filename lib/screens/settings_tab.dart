import 'dart:io';
import 'package:intl/intl.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';
import '../data/backup_service.dart';
import '../data/database_helper.dart';
import '../data/home_widget_service.dart';
import '../data/notification_service.dart';
import '../data/refresh_rate_service.dart';
import '../data/update_service.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import 'changelog_screen.dart';
import 'health_connect_screen.dart';

class SettingsTab extends StatefulWidget {
  final UserProfile profile;
  final UpdateInfo? availableUpdate;
  final Future<void> Function(UserProfile updated) onProfileUpdated;
  final Future<void> Function() onDataRestored;

  const SettingsTab({
    super.key,
    required this.profile,
    this.availableUpdate,
    required this.onProfileUpdated,
    required this.onDataRestored,
  });

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _ScopeChip extends StatelessWidget {
  final bool selected;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  const _ScopeChip({
    required this.selected,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? cs.primary.withValues(alpha: 0.10)
              : cs.surfaceAlt,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? cs.primary : cs.border,
            width: selected ? 1.6 : cs.borderWidth,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? cs.primary : cs.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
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
}

class _SettingsTabState extends State<SettingsTab> with WidgetsBindingObserver {
  bool _busyAction = false;
  bool _checkingUpdate = false;
  String _appVersion = '1.5.1';
  NotificationStatus? _notifStatus;
  BackupReminderConfig _backupConfig = const BackupReminderConfig();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadAppVersion();
    _refreshNotificationStatus();
    _loadBackupConfig();
  }

  Future<void> _loadBackupConfig() async {
    try {
      final cfg = await DatabaseHelper.instance.getBackupReminderConfig();
      if (!mounted) return;
      setState(() => _backupConfig = cfg);
    } catch (_) {}
  }

  Future<void> _updateBackupReminder({
    required bool enabled,
    required int intervalDays,
  }) async {
    if (enabled) {
      await NotificationService.instance.requestNotificationPermission();
    }
    await DatabaseHelper.instance.saveBackupReminderConfig(
      enabled: enabled,
      intervalDays: intervalDays,
    );
    final updated = _backupConfig.copyWith(
      enabled: enabled,
      intervalDays: intervalDays,
    );
    await NotificationService.instance.syncBackupReminder(updated);
    if (!mounted) return;
    setState(() => _backupConfig = updated);
    await _refreshNotificationStatus();
    _snack(
      enabled
          ? 'Pengingat cadangan berkala aktif (tiap $intervalDays hari).'
          : 'Pengingat cadangan berkala dimatikan.',
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshNotificationStatus();
    }
  }

  Future<void> _loadAppVersion() async {
    final v = await UpdateService.getCurrentVersion();
    if (!mounted) return;
    setState(() => _appVersion = v);
  }

  Future<void> _refreshNotificationStatus() async {
    try {
      final status = await NotificationService.instance.getStatus();
      if (!mounted) return;
      setState(() => _notifStatus = status);
    } catch (_) {}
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
    if (next.themeMode != widget.profile.themeMode) {
      await HomeWidgetService.updateThemeMode(next.themeMode);
    }
    if (next.preferredRefreshRate != widget.profile.preferredRefreshRate) {
      await RefreshRateService.applyPreferredRate(next.preferredRefreshRate);
    }
    await widget.onProfileUpdated(next);
  }

  Future<void> _toggleMedReminder(bool enable) async {
    if (enable) {
      await NotificationService.instance.requestNotificationPermission();
    }
    final next = widget.profile.copyWith(medReminderEnabled: enable);
    await DatabaseHelper.instance.saveProfile(next);
    await widget.onProfileUpdated(next);
    final schedules = await DatabaseHelper.instance.getMedicationSchedules();
    await NotificationService.instance.syncMedicationNotifications(
      schedules,
      enabled: enable,
    );
    await _refreshNotificationStatus();
    _snack(
      enable
          ? 'Pengingat minum obat aktif.'
          : 'Pengingat minum obat dimatikan.',
    );
  }

  Future<void> _toggleLowStockAlert(bool enable) async {
    final next = widget.profile.copyWith(lowStockAlertEnabled: enable);
    await DatabaseHelper.instance.saveProfile(next);
    await widget.onProfileUpdated(next);
    _snack(
      enable
          ? 'Peringatan stok obat menipis aktif.'
          : 'Peringatan stok obat dimatikan.',
    );
  }

  Future<void> _requestNotifPerm() async {
    final granted = await NotificationService.instance.requestNotificationPermission();
    if (!granted) {
      await NotificationService.instance.openSystemNotificationSettings();
    }
    await _resyncAndRefresh();
  }

  Future<void> _requestExactAlarmPerm() async {
    await NotificationService.instance.requestExactAlarmPermission();
    await _resyncAndRefresh();
  }

  Future<void> _requestBatteryUnrestricted() async {
    await NotificationService.instance.requestIgnoreBatteryOptimizations();
    await _refreshNotificationStatus();
  }

  Future<void> _resyncAndRefresh() async {
    final schedules = await DatabaseHelper.instance.getMedicationSchedules();
    await NotificationService.instance.syncMedicationNotifications(
      schedules,
      enabled: widget.profile.medReminderEnabled,
    );
    await _refreshNotificationStatus();
  }

  Future<void> _sendTestNotification() async {
    try {
      await NotificationService.instance.sendTestNotification();
      await _refreshNotificationStatus();
      _snack(
        Platform.isAndroid
            ? 'Notifikasi uji dikirim. Periksa bilah notifikasi HP Anda.'
            : 'Tes notifikasi hanya berjalan di perangkat Android.',
      );
    } catch (e) {
      _snack('Gagal mengirim tes notifikasi: $e');
    }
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

  Future<void> _exportCatatSehatBackup() async {
    final pwdCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    bool usePassword = false;
    bool obscure = true;
    String? errText;
    final cs = context.cs;

    bool allProfiles = false;
    final result = await showModalBottomSheet<
        ({bool proceed, String? password, bool allProfiles})>(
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
                Text(
                  'Pilih Profil',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: pcs.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _ScopeChip(
                        selected: !allProfiles,
                        label: 'Profil Aktif',
                        subtitle: 'Data profil yang sedang dipakai',
                        onTap: () =>
                            setModalState(() => allProfiles = false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ScopeChip(
                        selected: allProfiles,
                        label: 'Semua Profil',
                        subtitle: 'Data seluruh anggota keluarga',
                        onTap: () =>
                            setModalState(() => allProfiles = true),
                      ),
                    ),
                  ],
                ),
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
                      Navigator.pop(ctx, (proceed: true, password: p1, allProfiles: allProfiles));
                    } else {
                      Navigator.pop(ctx, (proceed: true, password: null, allProfiles: allProfiles));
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
    allProfiles = result.allProfiles;

    setState(() => _busyAction = true);
    try {
      final savedUri =
          await BackupService.exportBackupViaSaf(
            password: result.password,
            allProfiles: allProfiles,
          );
      if (savedUri == null) {
        _snack('Penyimpanan backup dibatalkan.');
      } else {
        await DatabaseHelper.instance.recordBackupCompleted();
        final cfg = await DatabaseHelper.instance.getBackupReminderConfig();
        await NotificationService.instance.syncBackupReminder(cfg);
        if (mounted) setState(() => _backupConfig = cfg);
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
                              Icon(
                                icon,
                                size: 15,
                                color: sel ? pcs.primary : pcs.textSecondary,
                              ),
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
      await _resyncAndRefresh();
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

  Widget _statusRow({
    required AppPalette cs,
    required String label,
    required bool ok,
    required String okText,
    required String warnText,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    final okColor = cs.statusFg(AppColors.normalGreen);
    final warnColor = cs.statusFg(AppColors.riskOrange);
    final fg = ok ? okColor : warnColor;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            ok ? Icons.check_circle_rounded : Icons.warning_amber_rounded,
            size: 17,
            color: fg,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: cs.textPrimary,
                  ),
                ),
                Text(
                  ok ? okText : warnText,
                  style: TextStyle(fontSize: 11.5, color: cs.textSecondary),
                ),
              ],
            ),
          ),
          if (!ok)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                actionLabel,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final greenFg = cs.statusFg(AppColors.normalGreen);
    final greenBg = cs.statusBg(greenFg, AppColors.normalGreenBg);

    Widget settingsCard({
      required EdgeInsetsGeometry padding,
      required Widget child,
    }) {
      return Container(
        decoration: BoxDecoration(
          color: cs.cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cs.border, width: cs.borderWidth),
          boxShadow: cs.cardShadow,
        ),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: Padding(padding: padding, child: child),
        ),
      );
    }

    final status = _notifStatus;

    Widget sectionLabel(String label) => Padding(
          padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
          child: Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 11.2,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: cs.textMuted,
            ),
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      children: [
        Text(
          'Pengaturan',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            color: cs.textPrimary,
          ),
        ),
        const SizedBox(height: 12),

        sectionLabel('Tampilan & Layar'),
        // 1. Tampilan & Aksesibilitas
        settingsCard(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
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
              Divider(height: 1, color: cs.border),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.speed_rounded, size: 20, color: cs.primary),
                ),
                title: Text(
                  'Refresh Rate Layar',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: cs.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Pilih 60Hz, 90Hz, atau 120Hz sesuai dukungan layar',
                  style: TextStyle(fontSize: 12, color: cs.textSecondary),
                ),
                trailing: DropdownButton<double>(
                  value: widget.profile.preferredRefreshRate,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: 60.0, child: Text('60Hz')),
                    DropdownMenuItem(value: 90.0, child: Text('90Hz')),
                    DropdownMenuItem(value: 120.0, child: Text('120Hz')),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    _updateAppearance(
                      widget.profile.copyWith(preferredRefreshRate: v),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 2. Notifikasi & Pengingat
        settingsCard(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.notifications_active_outlined, size: 19, color: cs.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Notifikasi & Pengingat',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: cs.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: widget.profile.medReminderEnabled,
                onChanged: _toggleMedReminder,
                secondary: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.alarm_rounded, size: 20, color: cs.primary),
                ),
                title: Text(
                  'Pengingat Minum Obat',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: cs.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Bunyikan notifikasi tepat waktu sesuai jadwal obat harian',
                  style: TextStyle(fontSize: 12, color: cs.textSecondary),
                ),
              ),
              Divider(height: 1, color: cs.border),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: widget.profile.lowStockAlertEnabled,
                onChanged: _toggleLowStockAlert,
                secondary: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.teal.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.inventory_2_outlined, size: 19, color: AppColors.teal),
                ),
                title: Text(
                  'Peringatan Stok Obat',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: cs.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Ingatkan saat sisa stok obat mulai menipis atau habis',
                  style: TextStyle(fontSize: 12, color: cs.textSecondary),
                ),
              ),
              if (status != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.surfaceAlt,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: cs.border, width: cs.borderWidth),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Zona waktu: ${status.timeZoneName} • ${status.pendingCount} pengingat terjadwal',
                        style: TextStyle(
                          fontSize: 11.8,
                          fontWeight: FontWeight.w700,
                          color: cs.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _statusRow(
                        cs: cs,
                        label: 'Izin Notifikasi Android',
                        ok: status.notificationsEnabled,
                        okText: 'Diizinkan',
                        warnText: 'Belum diizinkan, notifikasi tidak akan tampil',
                        actionLabel: 'Izinkan',
                        onAction: _requestNotifPerm,
                      ),
                      _statusRow(
                        cs: cs,
                        label: 'Alarm Tepat Waktu (Tahan Doze)',
                        ok: status.exactAlarmsAllowed,
                        okText: 'Aktif, jadwal tepat waktu walau layar terkunci',
                        warnText: 'Belum aktif, jadwal bisa tertunda mode Doze',
                        actionLabel: 'Aktifkan',
                        onAction: _requestExactAlarmPerm,
                      ),
                      _statusRow(
                        cs: cs,
                        label: 'Penghemat Baterai',
                        ok: status.ignoringBatteryOptimizations,
                        okText: 'Bebas pembatasan latar belakang',
                        warnText: 'Disarankan bebas penghemat baterai agar tidak tertahan ROM',
                        actionLabel: 'Bebaskan',
                        onAction: _requestBatteryUnrestricted,
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _sendTestNotification,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(42),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.notifications_none_rounded, size: 18),
                      label: const Text('Tes Notifikasi'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => NotificationService.instance.openSystemNotificationSettings(),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(42),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.tune_rounded, size: 17),
                      label: const Text('Nada & Sistem'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        sectionLabel('Privasi & Perangkat'),
        // 3. Keamanan & Privasi (Kunci Aplikasi)
        settingsCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: SwitchListTile.adaptive(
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
        ),
        const SizedBox(height: 14),

        // 3b. Sinkronisasi Perangkat Lokal (Android Health Connect)
        settingsCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: ListTile(
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const HealthConnectScreen(),
                ),
              );
              await widget.onDataRestored();
            },
            leading: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(Icons.watch_rounded, size: 20, color: cs.primary),
            ),
            title: Text(
              'Android Health Connect (Lokal)',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 14.5,
                color: cs.textPrimary,
              ),
            ),
            subtitle: Text(
              'Sinkronkan Detak Jantung, SpO2 & Tidur dari smartwatch tanpa cloud',
              style: TextStyle(fontSize: 12, color: cs.textSecondary),
            ),
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: cs.textMuted,
            ),
          ),
        ),
        const SizedBox(height: 14),

        sectionLabel('Cadangan Data'),
        // 4. Cadangan Data (.catatsehat)
        settingsCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(Icons.cloud_done_outlined, size: 19, color: cs.primary),
                  const SizedBox(width: 8),
                  Text(
                    'Cadangan Data (.catatsehat)',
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
              const SizedBox(height: 14),
              Divider(height: 1, color: cs.border),
              const SizedBox(height: 8),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _backupConfig.enabled,
                onChanged: (v) => _updateBackupReminder(
                  enabled: v,
                  intervalDays: _backupConfig.intervalDays,
                ),
                title: Text(
                  'Pengingat Cadangan Berkala',
                  style: TextStyle(
                    fontSize: 13.8,
                    fontWeight: FontWeight.w700,
                    color: cs.textPrimary,
                  ),
                ),
                subtitle: Text(
                  _backupConfig.lastBackupAt == null
                      ? 'Belum pernah mencadangkan data.'
                      : 'Cadangan terakhir: ${DateFormat('dd MMM yyyy').format(_backupConfig.lastBackupAt!)}'
                          '${_backupConfig.isOverdue() ? ' (sudah waktunya cadangkan lagi)' : ''}',
                  style: TextStyle(
                    fontSize: 12,
                    color: _backupConfig.isOverdue()
                        ? cs.statusFg(AppColors.riskOrange)
                        : cs.textSecondary,
                    fontWeight: _backupConfig.isOverdue()
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
              ),
              if (_backupConfig.enabled) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: const [7, 14, 30, 60, 90].map((days) {
                    return ChoiceChip(
                      label: Text('$days hari'),
                      selected: _backupConfig.intervalDays == days,
                      onSelected: (sel) {
                        if (sel) {
                          _updateBackupReminder(
                            enabled: true,
                            intervalDays: days,
                          );
                        }
                      },
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        sectionLabel('Aplikasi'),
        // 5. Pembaruan & Catatan Rilis
        settingsCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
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
                  widget.availableUpdate != null
                      ? 'Versi v${widget.availableUpdate!.latestVersion} tersedia'
                      : 'GitHub Releases • ${UpdateService.githubRepo}',
                  style: TextStyle(
                    fontSize: 12,
                    color: widget.availableUpdate != null
                        ? cs.primary
                        : cs.textSecondary,
                    fontWeight: widget.availableUpdate != null
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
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
              Divider(height: 1, indent: 16, endIndent: 16, color: cs.border),
              SwitchListTile.adaptive(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                value: widget.profile.bgUpdateCheckEnabled,
                onChanged: (v) => _updateAppearance(
                  widget.profile.copyWith(bgUpdateCheckEnabled: v),
                ),
                secondary: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    Icons.notifications_active_outlined,
                    size: 20,
                    color: cs.primary,
                  ),
                ),
                title: Text(
                  'Notifikasi Pembaruan Otomatis',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: cs.textPrimary,
                  ),
                ),
                subtitle: Text(
                  'Beri tahu saat ada versi baru, tanpa perlu buka aplikasi',
                  style: TextStyle(fontSize: 12, color: cs.textSecondary),
                ),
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
