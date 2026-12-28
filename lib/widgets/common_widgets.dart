import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import '../domain/health_classifier.dart';
import '../theme/app_theme.dart';

class ProfileAvatar extends StatelessWidget {
  final String name;
  final String? photoPath;
  final double size;

  const ProfileAvatar({
    super.key,
    required this.name,
    this.photoPath,
    this.size = 48,
  });

  String _initials(String raw) {
    final parts = raw.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final file = photoPath != null ? File(photoPath!) : null;
    final hasFile = file != null && file.existsSync();
    final trimmed = name.trim();
    final showInitials = !hasFile &&
        trimmed.isNotEmpty &&
        trimmed.toLowerCase() != 'pengguna';

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: cs.cardBg,
        shape: BoxShape.circle,
        border: Border.all(
          color: cs.border,
          width: size >= 72 ? 2.5 : 1.5,
        ),
        boxShadow: size >= 72 ? cs.cardShadow : null,
      ),
      child: ClipOval(
        child: hasFile
            ? Image.file(
                file,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _fallback(cs, showInitials, trimmed),
              )
            : _fallback(cs, showInitials, trimmed),
      ),
    );
  }

  Widget _fallback(AppPalette cs, bool showInitials, String trimmed) {
    if (showInitials) {
      return Container(
        color: cs.surfaceAlt,
        alignment: Alignment.center,
        child: Text(
          _initials(trimmed),
          style: TextStyle(
            fontSize: size * 0.36,
            fontWeight: FontWeight.w700,
            color: cs.stone,
          ),
        ),
      );
    }
    return Container(
      color: cs.surfaceAlt,
      alignment: Alignment.center,
      child: Icon(
        Icons.person_outline_rounded,
        color: cs.stone,
        size: size * 0.56,
      ),
    );
  }
}

String formatShortDate(DateTime dt) => DateFormat('d MMM yyyy').format(dt);
String formatFullDate(DateTime dt) => DateFormat('EEEE, d MMMM yyyy').format(dt);
String formatTimeOnly(DateTime dt) => DateFormat('HH:mm').format(dt);
String formatMonthYear(DateTime dt) => DateFormat('MMMM yyyy').format(dt);
String formatDateTime(DateTime dt) => DateFormat('d MMM yyyy • HH:mm').format(dt);
String formatDateKey(DateTime dt) => DateFormat('yyyy-MM-dd').format(dt);

class StatusPill extends StatelessWidget {
  final HealthStatusResult status;
  final double fontSize;

  const StatusPill({
    super.key,
    required this.status,
    this.fontSize = 12,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final fg = cs.statusFg(status.color);
    final bg = cs.statusBg(fg, status.bgColor);
    return AnimatedContainer(
      duration: AppMotion.duration(context, AppMotion.standard),
      curve: AppMotion.curve(context),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: fg.withValues(alpha: cs.isHighContrast ? 0.7 : 0.22),
          width: cs.isHighContrast ? 1.2 : 1.0,
        ),
      ),
      child: Text(
        status.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: fg,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class StatusBanner extends StatelessWidget {
  final String prefixLabel;
  final HealthStatusResult status;
  final VoidCallback onDetailTap;

  const StatusBanner({
    super.key,
    required this.prefixLabel,
    required this.status,
    required this.onDetailTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final fg = cs.statusFg(status.color);
    final bg = cs.statusBg(fg, status.bgColor);
    return InkWell(
      onTap: onDetailTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: AppMotion.duration(context, AppMotion.standard),
        curve: AppMotion.curve(context),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: fg.withValues(alpha: cs.isHighContrast ? 0.65 : 0.2),
            width: cs.isHighContrast ? 1.2 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    prefixLabel,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: fg.withValues(alpha: 0.9),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 10,
                    runSpacing: 4,
                    children: [
                      Text(
                        status.label,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: fg,
                        ),
                      ),
                      Text(
                        'Lihat Detail',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: cs.stone,
                          decoration: TextDecoration.underline,
                          decorationColor: cs.stone.withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(
              Icons.info_outline_rounded,
              color: fg.withValues(alpha: 0.6),
              size: 26,
            ),
          ],
        ),
      ),
    );
  }
}

class DateTimePickerRow extends StatelessWidget {
  final DateTime selected;
  final ValueChanged<DateTime> onChanged;

  const DateTimePickerRow({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _PickerTile(
            label: 'Tanggal',
            value: DateFormat('d MMM yyyy').format(selected),
            icon: Icons.calendar_today_rounded,
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: selected,
                firstDate: DateTime(2000),
                lastDate: DateTime.now().add(const Duration(days: 1)),
              );
              if (picked != null) {
                onChanged(DateTime(
                  picked.year,
                  picked.month,
                  picked.day,
                  selected.hour,
                  selected.minute,
                ));
              }
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _PickerTile(
            label: 'Waktu',
            value: DateFormat('HH:mm').format(selected),
            icon: Icons.access_time_rounded,
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: TimeOfDay.fromDateTime(selected),
              );
              if (picked != null) {
                onChanged(DateTime(
                  selected.year,
                  selected.month,
                  selected.day,
                  picked.hour,
                  picked.minute,
                ));
              }
            },
          ),
        ),
      ],
    );
  }
}

class _PickerTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  const _PickerTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: Icon(icon, size: 18, color: cs.stone),
        ),
        child: Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: cs.textPrimary,
          ),
        ),
      ),
    );
  }
}

/// Quick context tags for fast note entry (e.g., Puasa, Habis olahraga, Kurang tidur).
class QuickNoteChips extends StatefulWidget {
  final TextEditingController controller;
  final List<String> tags;

  const QuickNoteChips({
    super.key,
    required this.controller,
    this.tags = defaultTags,
  });

  static const List<String> defaultTags = [
    'Puasa',
    'Setelah makan',
    'Habis olahraga',
    'Kurang tidur',
    'Baru bangun',
    'Setelah minum obat',
    'Stres / lelah',
    'Cek lab',
  ];

  static const List<String> bpTags = [
    'Istirahat 5 menit',
    'Baru bangun',
    'Habis olahraga',
    'Kurang tidur',
    'Setelah minum obat',
    'Stres / lelah',
    'Habis ngopi',
  ];

  static const List<String> bsTags = [
    'Puasa 8+ jam',
    'Setelah makan',
    'Habis olahraga',
    'Kurang tidur',
    'Setelah minum obat',
    'Cek lab',
  ];

  static const List<String> bmiTags = [
    'Pagi sebelum makan',
    'Setelah olahraga',
    'Diet / defisit kalori',
    'Cek rutin',
  ];

  static const List<String> labTags = [
    'Puasa 10-12 jam',
    'Cek lab',
    'Kontrol rutin',
    'Setelah minum obat',
    'Habis makan berlemak',
  ];

  @override
  State<QuickNoteChips> createState() => _QuickNoteChipsState();
}

class _QuickNoteChipsState extends State<QuickNoteChips> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
  }

  @override
  void didUpdateWidget(covariant QuickNoteChips oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTextChanged);
      widget.controller.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    super.dispose();
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  List<String> _tokens() => widget.controller.text
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  bool _hasTag(String tag) {
    final lower = tag.toLowerCase();
    return _tokens().any((t) => t.toLowerCase() == lower);
  }

  void _toggleTag(String tag) {
    final tokens = _tokens();
    final idx = tokens.indexWhere((t) => t.toLowerCase() == tag.toLowerCase());
    if (idx >= 0) {
      tokens.removeAt(idx);
    } else {
      tokens.add(tag);
    }
    final next = tokens.join(', ');
    widget.controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tag Konteks Cepat',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: cs.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: widget.tags.map((tag) {
            final selected = _hasTag(tag);
            return InkWell(
              onTap: () => _toggleTag(tag),
              borderRadius: BorderRadius.circular(999),
              child: AnimatedContainer(
                duration: AppMotion.duration(context, AppMotion.fast),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: selected ? cs.stone : cs.surfaceAlt,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: selected ? cs.stone : cs.border,
                    width: selected ? 1.2 : cs.borderWidth,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      selected ? Icons.check_rounded : Icons.add_rounded,
                      size: 14,
                      color: selected ? cs.cardBg : cs.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      tag,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? cs.cardBg : cs.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

enum HistoryStatusFilter {
  all('Semua'),
  normal('Normal'),
  attention('Perlu Perhatian');

  final String label;
  const HistoryStatusFilter(this.label);
}

bool matchesHistoryFilter({
  required String query,
  required HistoryStatusFilter statusFilter,
  required HealthStatusResult status,
  required DateTime recordedAt,
  String? notes,
  String extraSearchText = '',
}) {
  final isNormal = status.color == AppColors.normalGreen;
  if (statusFilter == HistoryStatusFilter.normal && !isNormal) {
    return false;
  }
  if (statusFilter == HistoryStatusFilter.attention && isNormal) {
    return false;
  }
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return true;
  final haystack = [
    formatShortDate(recordedAt),
    formatMonthYear(recordedAt),
    formatTimeOnly(recordedAt),
    status.label,
    notes ?? '',
    extraSearchText,
  ].join(' ').toLowerCase();
  return haystack.contains(q);
}

class HistorySearchBar extends StatelessWidget {
  final TextEditingController controller;
  final HistoryStatusFilter statusFilter;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<HistoryStatusFilter> onFilterChanged;

  const HistorySearchBar({
    super.key,
    required this.controller,
    required this.statusFilter,
    required this.onQueryChanged,
    required this.onFilterChanged,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: controller,
          onChanged: onQueryChanged,
          decoration: InputDecoration(
            hintText: 'Cari catatan, tanggal, atau status...',
            prefixIcon: Icon(Icons.search_rounded, size: 20, color: cs.textMuted),
            suffixIcon: controller.text.isNotEmpty
                ? IconButton(
                    icon: Icon(Icons.close_rounded, size: 18, color: cs.textMuted),
                    onPressed: () {
                      controller.clear();
                      onQueryChanged('');
                    },
                  )
                : null,
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: HistoryStatusFilter.values.map((f) {
            final sel = f == statusFilter;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: InkWell(
                onTap: () => onFilterChanged(f),
                borderRadius: BorderRadius.circular(999),
                child: AnimatedContainer(
                  duration: AppMotion.duration(context, AppMotion.fast),
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                  decoration: BoxDecoration(
                    color: sel ? cs.stone : cs.surfaceAlt,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: sel ? cs.stone : cs.border,
                      width: cs.borderWidth,
                    ),
                  ),
                  child: Text(
                    f.label,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                      color: sel ? cs.cardBg : cs.textSecondary,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class RecordDetailField {
  final String label;
  final String value;
  final String? unit;
  final Color? valueColor;

  const RecordDetailField({
    required this.label,
    required this.value,
    this.unit,
    this.valueColor,
  });
}

/// Reusable "Detail Riwayat & Edit Catatan" screen for all 7 health metrics.
class RecordDetailScreen extends StatelessWidget {
  final String metricTitle;
  final DateTime recordedAt;
  final List<RecordDetailField> fields;
  final HealthStatusResult status;
  final String standardLabel;
  final String? notes;
  final Future<bool> Function() onEdit;
  final Future<void> Function() onDelete;

  const RecordDetailScreen({
    super.key,
    required this.metricTitle,
    required this.recordedAt,
    required this.fields,
    required this.status,
    required this.standardLabel,
    this.notes,
    required this.onEdit,
    required this.onDelete,
  });

  Future<void> _handleEdit(BuildContext context) async {
    final saved = await onEdit();
    if (saved && context.mounted) {
      Navigator.pop(context, true);
    }
  }

  Future<void> _handleDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Catatan?'),
        content: const Text(
          'Catatan pemeriksaan ini akan dihapus permanen dari riwayat Anda.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.highRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await onDelete();
    if (context.mounted) {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final statusFg = cs.statusFg(status.color);
    final statusBg = cs.statusBg(statusFg, status.bgColor);
    final trimmedNotes = notes?.trim() ?? '';

    return Scaffold(
      backgroundColor: cs.bgBottom,
      appBar: AppBar(
        title: const Text('Detail Riwayat'),
        actions: [
          IconButton(
            tooltip: 'Edit Catatan',
            onPressed: () => _handleEdit(context),
            icon: Icon(Icons.edit_outlined, color: cs.stone),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
        children: [
          // Header Metric + Status card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: cs.cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: cs.border, width: cs.borderWidth),
              boxShadow: cs.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  metricTitle.toUpperCase(),
                  style: AppText.eyebrow(cs),
                ),
                const SizedBox(height: 12),
                _DetailInfoRow(
                  icon: Icons.calendar_today_outlined,
                  label: 'Tanggal Pemeriksaan',
                  value: formatFullDate(recordedAt),
                ),
                Divider(height: 22, color: cs.border),
                _DetailInfoRow(
                  icon: Icons.access_time_rounded,
                  label: 'Waktu Pemeriksaan',
                  value: formatTimeOnly(recordedAt),
                ),
                for (final f in fields) ...[
                  Divider(height: 22, color: cs.border),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        f.label,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: cs.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.end,
                        spacing: 6,
                        runSpacing: 2,
                        children: [
                          Text(
                            f.value,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: f.valueColor != null
                                  ? cs.statusFg(f.valueColor!)
                                  : cs.textPrimary,
                            ),
                          ),
                          if (f.unit != null && f.unit!.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 2),
                              child: Text(
                                f.unit!,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: cs.textSecondary,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Status & Reference Range Explanation Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: statusBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: statusFg.withValues(alpha: cs.isHighContrast ? 0.6 : 0.25),
                width: cs.borderWidth,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Status Kesehatan',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: statusFg.withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    StatusPill(status: status, fontSize: 12.5),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  status.summary,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.45,
                    fontWeight: FontWeight.w600,
                    color: cs.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Acuan: $standardLabel',
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Notes Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: cs.border, width: cs.borderWidth),
              boxShadow: cs.cardShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.notes_rounded, size: 18, color: cs.textSecondary),
                    const SizedBox(width: 8),
                    Text(
                      'Catatan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: cs.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  trimmedNotes.isEmpty ? 'Tidak ada catatan tambahan.' : trimmedNotes,
                  style: TextStyle(
                    fontSize: 14.5,
                    height: 1.45,
                    color: trimmedNotes.isEmpty ? cs.textMuted : cs.textPrimary,
                    fontStyle: trimmedNotes.isEmpty ? FontStyle.italic : FontStyle.normal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: OutlinedButton.icon(
                  onPressed: () => _handleDelete(context),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    foregroundColor: cs.statusFg(AppColors.highRed),
                    backgroundColor: cs.statusBg(
                      cs.statusFg(AppColors.highRed),
                      const Color(0xFFFFF5F5),
                    ),
                    side: BorderSide(
                      color: cs
                          .statusFg(AppColors.highRed)
                          .withValues(alpha: cs.isHighContrast ? 0.9 : 0.45),
                      width: cs.borderWidth,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 19),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Hapus',
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 6,
                child: FilledButton.icon(
                  onPressed: () => _handleEdit(context),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 19),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'Edit Catatan',
                      maxLines: 1,
                      softWrap: false,
                    ),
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

class _DetailInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 18, color: cs.stone),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.2,
                  color: cs.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: cs.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

void showThresholdInfoSheet(
  BuildContext context, {
  required String title,
  required String source,
  required List<(String, String, Color)> rows,
  String? footerNote,
  String? actionLabel,
  VoidCallback? onActionTap,
}) {
  final cs = context.cs;
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: cs.sheetBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) {
      final pcs = ctx.cs;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: pcs.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Referensi: $source',
                style: TextStyle(fontSize: 12.5, color: pcs.textSecondary),
              ),
              const SizedBox(height: 14),
              ...rows.map(
                (r) {
                  final fg = pcs.statusFg(r.$3);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: fg.withValues(alpha: pcs.isDark ? 0.16 : 0.09),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration:
                                BoxDecoration(color: fg, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              r.$1,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                                color: fg,
                              ),
                            ),
                          ),
                          Text(
                            r.$2,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                              color: pcs.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              if (actionLabel != null && onActionTap != null) ...[
                const SizedBox(height: 4),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    onActionTap();
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(42),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.tune_rounded, size: 17),
                  label: Text(actionLabel),
                ),
                const SizedBox(height: 8),
              ] else
                const SizedBox(height: 6),
              Text(
                footerNote ??
                    'Catatan: Catat Sehat ditujukan untuk pencatatan mandiri, bukan pengganti diagnosis dokter.',
                style: TextStyle(fontSize: 11.5, color: pcs.textMuted),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class StandardSelectorBar extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const StandardSelectorBar({
    super.key,
    this.label = 'Standar Rujukan',
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: cs.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cs.border, width: cs.borderWidth),
        ),
        child: Row(
          children: [
            Icon(Icons.tune_rounded, size: 18, color: cs.stone),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: cs.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              'Ganti',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: cs.stone,
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: cs.stone),
          ],
        ),
      ),
    );
  }
}

Future<void> showStandardPickerSheet<T>(
  BuildContext context, {
  required String title,
  required String subtitle,
  required List<T> options,
  required T selected,
  required String Function(T) labelOf,
  required String Function(T) summaryOf,
  required Future<void> Function(T) onSelected,
}) async {
  final cs = context.cs;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: cs.sheetBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) {
      final pcs = ctx.cs;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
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
                title,
                style: TextStyle(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w800,
                  color: pcs.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12.5, color: pcs.textSecondary),
              ),
              const SizedBox(height: 14),
              ...options.map((opt) {
                final isSelected = opt == selected;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    onTap: () async {
                      await onSelected(opt);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: isSelected ? cs.cardBg : pcs.surfaceAlt,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected ? pcs.stone : pcs.border,
                          width: isSelected ? 1.6 : pcs.borderWidth,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isSelected
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            color: isSelected ? pcs.stone : pcs.textMuted,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  labelOf(opt),
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: pcs.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  summaryOf(opt),
                                  style: TextStyle(
                                    fontSize: 12.2,
                                    fontWeight: FontWeight.w600,
                                    color: pcs.statusFg(AppColors.normalGreen),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      );
    },
  );
}


/// Warm-paper skeleton block with gentle breathing pulse (pauses under reduced motion).
/// Adapted from Open UI 1961521810 (Bevel loading-to-content pattern).
class WarmSkeletonBox extends StatefulWidget {
  final double? width;
  final double height;
  final double radius;

  const WarmSkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = 12,
  });

  @override
  State<WarmSkeletonBox> createState() => _WarmSkeletonBoxState();
}

class _WarmSkeletonBoxState extends State<WarmSkeletonBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduce(context)) {
      _ctrl.stop();
      _ctrl.value = 0.5;
    } else if (!_ctrl.isAnimating) {
      _ctrl.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final alpha = 0.55 + (_ctrl.value * 0.45);
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: cs.surfaceAlt.withValues(alpha: alpha),
            borderRadius: BorderRadius.circular(widget.radius),
          ),
        );
      },
    );
  }
}

/// Structured warm-paper skeleton matching the Dashboard layout.
class DashboardSkeleton extends StatelessWidget {
  const DashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Semantics(
      label: 'Memuat ringkasan kesehatan Anda',
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Row(
            children: const [
              WarmSkeletonBox(width: 48, height: 48, radius: 24),
              SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WarmSkeletonBox(width: 140, height: 20, radius: 8),
                  SizedBox(height: 6),
                  WarmSkeletonBox(width: 100, height: 13, radius: 6),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cs.cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cs.border, width: cs.borderWidth),
            ),
            child: const Row(
              children: [
                WarmSkeletonBox(width: 56, height: 32, radius: 10),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      WarmSkeletonBox(width: 130, height: 15, radius: 6),
                      SizedBox(height: 6),
                      WarmSkeletonBox(width: 90, height: 12, radius: 6),
                    ],
                  ),
                ),
                WarmSkeletonBox(width: 72, height: 36, radius: 999),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Row(
            children: [
              Expanded(child: WarmSkeletonBox(height: 62, radius: 16)),
              SizedBox(width: 8),
              Expanded(child: WarmSkeletonBox(height: 62, radius: 16)),
              SizedBox(width: 8),
              Expanded(child: WarmSkeletonBox(height: 62, radius: 16)),
            ],
          ),
          const SizedBox(height: 22),
          const WarmSkeletonBox(width: 180, height: 22, radius: 8),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 4,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.74,
            ),
            itemBuilder: (_, _) => Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cs.cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: cs.border, width: cs.borderWidth),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WarmSkeletonBox(width: 92, height: 15, radius: 6),
                  SizedBox(height: 8),
                  WarmSkeletonBox(width: 64, height: 11, radius: 6),
                  SizedBox(height: 14),
                  WarmSkeletonBox(width: 110, height: 26, radius: 8),
                  Spacer(),
                  WarmSkeletonBox(height: 10, radius: 6),
                  SizedBox(height: 10),
                  WarmSkeletonBox(width: 76, height: 24, radius: 999),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Structured warm-paper skeleton for metric detail screens.
class DetailScreenSkeleton extends StatelessWidget {
  const DetailScreenSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Semantics(
      label: 'Memuat data pemeriksaan',
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          const WarmSkeletonBox(height: 56, radius: 16),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: cs.cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cs.border, width: cs.borderWidth),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WarmSkeletonBox(width: 110, height: 14, radius: 6),
                SizedBox(height: 12),
                WarmSkeletonBox(width: 150, height: 34, radius: 10),
                SizedBox(height: 16),
                WarmSkeletonBox(height: 64, radius: 16),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: cs.border, width: cs.borderWidth),
            ),
            child: const Column(
              children: [
                WarmSkeletonBox(height: 36, radius: 12),
                SizedBox(height: 14),
                WarmSkeletonBox(height: 190, radius: 14),
                SizedBox(height: 14),
                WarmSkeletonBox(height: 44, radius: 999),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Typography-driven empty state guiding directly to the primary action.
/// Adapted from Open UI 1655845202 (Riveo empty state).
class EditorialEmptyState extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;
  final IconData? icon;

  const EditorialEmptyState({
    super.key,
    required this.title,
    required this.subtitle,
    this.actionLabel,
    this.onAction,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
      decoration: BoxDecoration(
        color: cs.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.border, width: cs.borderWidth),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: cs.surfaceAlt,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 22, color: cs.stone),
            ),
            const SizedBox(height: 14),
          ],
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppText.editorialTitle(cs, size: 20),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: cs.textSecondary,
            ),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 18),
            FilledButton(
              onPressed: onAction,
              style: FilledButton.styleFrom(
                minimumSize: const Size(180, 48),
                padding: const EdgeInsets.symmetric(horizontal: 24),
              ),
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}
