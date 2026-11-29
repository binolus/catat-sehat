import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../data/backup_service.dart';
import '../data/database_helper.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';

class OnboardingScreen extends StatefulWidget {
  final UserProfile initialProfile;
  final void Function(UserProfile savedProfile) onCompleted;
  final Future<void> Function(UserProfile profile)? onSaveProfile;

  const OnboardingScreen({
    super.key,
    required this.initialProfile,
    required this.onCompleted,
    this.onSaveProfile,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late final TextEditingController _nameCtrl;
  late Gender _gender;
  String? _photoPath;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final initialName = widget.initialProfile.name.trim();
    _nameCtrl = TextEditingController(
      text: initialName.toLowerCase() == 'pengguna' ? '' : initialName,
    );
    _gender = widget.initialProfile.gender;
    _photoPath = widget.initialProfile.photoPath;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg)),
    );
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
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

      if (!mounted) return;
      setState(() => _photoPath = targetPath);
    } catch (e) {
      _snack('Gagal mengambil foto: $e');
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
    if (!mounted) return;
    setState(() => _photoPath = null);
  }

  Future<void> _showPhotoPickerSheet() async {
    final cs = context.cs;
    final hasPhoto = _photoPath != null && File(_photoPath!).existsSync();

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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: pcs.dragHandle,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: Icon(Icons.photo_camera_outlined, color: pcs.primary),
                  title: Text(
                    'Ambil dari Kamera',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: pcs.textPrimary,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickPhoto(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: Icon(Icons.photo_library_outlined, color: pcs.primary),
                  title: Text(
                    'Pilih dari Galeri',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: pcs.textPrimary,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickPhoto(ImageSource.gallery);
                  },
                ),
                if (hasPhoto)
                  ListTile(
                    leading: Icon(
                      Icons.delete_outline_rounded,
                      color: pcs.statusFg(AppColors.highRed),
                    ),
                    title: Text(
                      'Hapus Foto',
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

  Future<void> _submit({required bool skipped}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final trimmedName = _nameCtrl.text.trim();
      final nextProfile = skipped
          ? widget.initialProfile.copyWith(onboardingCompleted: true)
          : widget.initialProfile.copyWith(
              name: trimmedName.isEmpty ? 'Pengguna' : trimmedName,
              gender: _gender,
              photoPath: _photoPath,
              clearPhoto: _photoPath == null,
              onboardingCompleted: true,
            );
      final saver = widget.onSaveProfile ?? DatabaseHelper.instance.saveProfile;
      await saver(nextProfile);
      AppSettingsController.instance.applyProfile(nextProfile);
      if (!mounted) return;
      widget.onCompleted(nextProfile);
    } catch (e) {
      if (mounted) {
        _snack('Gagal menyimpan profil: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _restoreFromBackup() async {
    if (_busy) return;
    setState(() => _busy = true);
    ({String fileName, dynamic bytes})? picked;
    try {
      picked = await BackupService.pickBackupFile();
    } catch (e) {
      _snack('Gagal membuka pemilih file: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (picked == null || !mounted) return;

    final fileBytes = picked.bytes;
    final encrypted = CatatSehatBackupCodec.isEncrypted(fileBytes);
    String? password;

    if (encrypted) {
      final pwdCtrl = TextEditingController();
      bool obscure = true;
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setDlgState) {
            final pcs = ctx.cs;
            return AlertDialog(
              backgroundColor: pcs.cardBg,
              title: Text(
                'Kata Sandi Backup',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: pcs.textPrimary,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'File "${picked!.fileName}" terenkripsi. Masukkan kata sandi untuk memulihkan data.',
                    style: TextStyle(fontSize: 13, color: pcs.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: pwdCtrl,
                    obscureText: obscure,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: 'Kata Sandi',
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setDlgState(() => obscure = !obscure),
                        icon: Icon(
                          obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Pulihkan'),
                ),
              ],
            );
          },
        ),
      );
      password = pwdCtrl.text;
      pwdCtrl.dispose();
      if (ok != true || !mounted) return;
    }

    setState(() => _busy = true);
    try {
      await BackupService.restoreFromBytes(
        fileBytes,
        password: password,
        mode: RestoreMode.overwrite,
      );
      final restored = (await DatabaseHelper.instance.getProfile())
          .copyWith(onboardingCompleted: true);
      await DatabaseHelper.instance.saveProfile(restored);
      AppSettingsController.instance.applyProfile(restored);
      if (!mounted) return;
      widget.onCompleted(restored);
    } on BackupException catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        _snack(e.message);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        _snack('Gagal memulihkan backup: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final hasPhoto = _photoPath != null && File(_photoPath!).existsSync();

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [cs.bgTop, cs.bgBottom],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: Image.asset(
                          'assets/icon/app_icon.png',
                          width: 64,
                          height: 64,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: cs.primary,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Icon(
                              Icons.favorite_rounded,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Catat Sehat',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        color: cs.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Data tersimpan lokal di perangkat Anda. Tanpa akun, tanpa server.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.2,
                        height: 1.4,
                        color: cs.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Container(
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                      decoration: BoxDecoration(
                        color: cs.cardBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: cs.border,
                          width: cs.borderWidth,
                        ),
                        boxShadow: cs.cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: InkWell(
                              onTap: _busy ? null : _showPhotoPickerSheet,
                              borderRadius: BorderRadius.circular(52),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  CircleAvatar(
                                    radius: 46,
                                    backgroundColor:
                                        cs.primary.withValues(alpha: 0.14),
                                    backgroundImage: hasPhoto
                                        ? FileImage(File(_photoPath!))
                                        : null,
                                    child: hasPhoto
                                        ? null
                                        : Icon(
                                            Icons.person_outline_rounded,
                                            size: 44,
                                            color: cs.primary,
                                          ),
                                  ),
                                  Positioned(
                                    right: -2,
                                    bottom: -2,
                                    child: Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        color: cs.primary,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: cs.cardBg,
                                          width: 2.5,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.camera_alt_rounded,
                                        size: 16,
                                        color: cs.isDark
                                            ? const Color(0xFF061526)
                                            : Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            hasPhoto
                                ? 'Ketuk foto untuk mengganti atau menghapus'
                                : 'Foto Profil (Opsional)',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: cs.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Nama Panggilan',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: cs.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _nameCtrl,
                            enabled: !_busy,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.done,
                            decoration: const InputDecoration(
                              hintText: 'Contoh: Budi atau Ibu Ani',
                              prefixIcon: Icon(Icons.badge_outlined, size: 20),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Jenis Kelamin',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: cs.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _GenderOptionTile(
                                  label: 'Laki-laki',
                                  icon: Icons.male_rounded,
                                  selected: _gender == Gender.male,
                                  onTap: _busy
                                      ? null
                                      : () => setState(
                                            () => _gender = Gender.male,
                                          ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _GenderOptionTile(
                                  label: 'Perempuan',
                                  icon: Icons.female_rounded,
                                  selected: _gender == Gender.female,
                                  onTap: _busy
                                      ? null
                                      : () => setState(
                                            () => _gender = Gender.female,
                                          ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Dipakai agar batas normal Asam Urat, HDL, SGOT/SGPT, dan Kreatinin akurat.',
                            style: TextStyle(
                              fontSize: 11.8,
                              height: 1.38,
                              color: cs.textMuted,
                            ),
                          ),
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: _busy ? null : () => _submit(skipped: false),
                            child: _busy
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                    ),
                                  )
                                : const Text('Mulai'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _restoreFromBackup,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        foregroundColor: cs.primary,
                        side: BorderSide(
                          color: cs.border,
                          width: cs.borderWidth,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.restore_rounded, size: 19),
                      label: const Text(
                        'Pulihkan Backup (.catatsehat)',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: _busy ? null : () => _submit(skipped: true),
                      child: const Text('Lewati, isi nanti di Profil'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GenderOptionTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  const _GenderOptionTile({
    required this.label,
    required this.icon,
    required this.selected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          decoration: BoxDecoration(
            color: selected
                ? cs.primary.withValues(alpha: 0.14)
                : cs.surfaceAlt,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected ? cs.primary : cs.border,
              width: selected ? 1.6 : cs.borderWidth,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 19,
                color: selected ? cs.primary : cs.textSecondary,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? cs.primary : cs.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
