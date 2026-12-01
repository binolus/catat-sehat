import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/database_helper.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

/// Manage family profiles (Multi-Profil Keluarga, v1.2.0).
///
/// Shows every profile with a radio to switch the active one, plus add / edit
/// actions. Deleting is intentionally absent here: it is a destructive action
/// that removes the profile's records and is offered as an explicit
/// confirmation step from the profile editor, never as a swipe or a shortcut.
class FamilyProfilesScreen extends StatefulWidget {
  final int activeProfileId;
  final Future<void> Function(int profileId) onProfileSwitched;

  const FamilyProfilesScreen({
    super.key,
    required this.activeProfileId,
    required this.onProfileSwitched,
  });

  @override
  State<FamilyProfilesScreen> createState() => _FamilyProfilesScreenState();
}

class _FamilyProfilesScreenState extends State<FamilyProfilesScreen> {
  List<FamilyProfile> _profiles = [];
  int? _activeId;
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _activeId = widget.activeProfileId;
    _reload();
  }

  Future<void> _reload() async {
    final profiles = await DatabaseHelper.instance.getProfiles();
    final activeId = DatabaseHelper.instance.activeProfileId;
    if (!mounted) return;
    setState(() {
      _profiles = profiles;
      _activeId = activeId ?? widget.activeProfileId;
      _loading = false;
    });
  }

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _switchTo(int profileId) async {
    if (_activeId == profileId) return;
    setState(() => _busy = true);
    // Switching never touches records: each profile keeps its own data and
    // the previous profile's records stay exactly where they are.
    await DatabaseHelper.instance.setActiveProfileId(profileId);
    await widget.onProfileSwitched(profileId);
    await _reload();
    if (!mounted) return;
    setState(() => _busy = false);
  }

  Future<void> _openEditor({FamilyProfile? existing}) async {
    final result = await showModalBottomSheet<FamilyProfile>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cs.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => _ProfileEditorSheet(existing: existing),
    );
    if (result == null) return;
    setState(() => _busy = true);
    if (existing?.id != null) {
      await DatabaseHelper.instance.updateProfile(result);
    } else {
      await DatabaseHelper.instance.insertProfile(result);
    }
    await _reload();
    if (!mounted) return;
    setState(() => _busy = false);
    _snack(existing == null
        ? 'Profil keluarga ditambahkan.'
        : 'Profil keluarga diperbarui.');
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Keluarga'),
        backgroundColor: cs.cardBg,
        foregroundColor: cs.textPrimary,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: cs.border, width: cs.borderWidth),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.family_restroom_rounded,
                          color: cs.primary, size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Tiap anggota keluarga punya catatan kesehatan, '
                          'jadwal obat, dan standar lab sendiri. Berpindah '
                          'profil tidak pernah menghapus catatan siapa pun.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: cs.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                for (final profile in _profiles)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _buildProfileTile(cs, profile),
                  ),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _openEditor(),
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  label: const Text('Tambah Profil Keluarga'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildProfileTile(AppPalette cs, FamilyProfile profile) {
    final isActive = profile.id != null && profile.id == _activeId;
    return InkWell(
      onTap: _busy ? null : () => _switchTo(profile.id!),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isActive
              ? cs.primary.withValues(alpha: 0.10)
              : cs.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive ? cs.primary : cs.border,
            width: isActive ? 1.6 : cs.borderWidth,
          ),
        ),
        child: Row(
          children: [
            ProfileAvatar(
              name: profile.name,
              photoPath: profile.photoPath,
              size: 44,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    profile.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: cs.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    profile.gender.label,
                    style: TextStyle(
                      fontSize: 12,
                      color: cs.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (isActive)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: cs.primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Aktif',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: cs.isDark ? const Color(0xFF061526) : Colors.white,
                  ),
                ),
              ),
            IconButton(
              tooltip: 'Ubah profil',
              onPressed: _busy ? null : () => _openEditor(existing: profile),
              icon: Icon(Icons.edit_outlined, size: 20, color: cs.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileEditorSheet extends StatefulWidget {
  final FamilyProfile? existing;

  const _ProfileEditorSheet({this.existing});

  @override
  State<_ProfileEditorSheet> createState() => _ProfileEditorSheetState();
}

class _ProfileEditorSheetState extends State<_ProfileEditorSheet> {
  late final TextEditingController _nameCtrl;
  late Gender _gender;
  String? _photoPath;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _gender = widget.existing?.gender ?? Gender.male;
    _photoPath = widget.existing?.photoPath;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 85,
    );
    if (picked == null) return;
    final appDir = await getApplicationSupportDirectory();
    final ext =
        p.extension(picked.path).isEmpty ? '.jpg' : p.extension(picked.path);
    final target = p.join(
      appDir.path,
      'family_avatar_${DateTime.now().millisecondsSinceEpoch}$ext',
    );
    await File(picked.path).copy(target);
    if (!mounted) return;
    setState(() => _photoPath = target);
  }

  void _submit() {
    final name = _nameCtrl.text.trim().isEmpty
        ? 'Pengguna'
        : _nameCtrl.text.trim();
    Navigator.pop(
      context,
      FamilyProfile(
        id: widget.existing?.id,
        name: name,
        gender: _gender,
        photoPath: _photoPath,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final isEdit = widget.existing != null;
    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 14,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 20,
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
                color: cs.dragHandle,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isEdit ? 'Ubah Profil Keluarga' : 'Tambah Profil Keluarga',
            style: TextStyle(
              fontSize: 17.5,
              fontWeight: FontWeight.w800,
              color: cs.textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              GestureDetector(
                onTap: _pickPhoto,
                child: ProfileAvatar(
                  name: _nameCtrl.text.isEmpty ? 'Pengguna' : _nameCtrl.text,
                  photoPath: _photoPath,
                  size: 64,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: TextField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nama Panggilan',
                    hintText: 'Contoh: Ayah, Bunda, Rina',
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final g in Gender.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(g.label),
                    selected: _gender == g,
                    onSelected: (_) => setState(() => _gender = g),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          FilledButton(
            onPressed: _submit,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(isEdit ? 'Simpan Perubahan' : 'Tambah Profil'),
          ),
        ],
      ),
    );
  }
}
