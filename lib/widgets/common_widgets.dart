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
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.22),
          width: size >= 72 ? 3 : 2,
        ),
        boxShadow: size >= 72 ? AppTheme.cardShadow : null,
      ),
      child: ClipOval(
        child: hasFile
            ? Image.file(
                file,
                width: size,
                height: size,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _fallback(showInitials, trimmed),
              )
            : _fallback(showInitials, trimmed),
      ),
    );
  }

  Widget _fallback(bool showInitials, String trimmed) {
    if (showInitials) {
      return Container(
        color: AppColors.primary.withValues(alpha: 0.1),
        alignment: Alignment.center,
        child: Text(
          _initials(trimmed),
          style: TextStyle(
            fontSize: size * 0.36,
            fontWeight: FontWeight.w800,
            color: AppColors.primary,
          ),
        ),
      );
    }
    return Container(
      color: const Color(0xFFF3F8FE),
      alignment: Alignment.center,
      child: Icon(
        Icons.person_outline_rounded,
        color: AppColors.primary,
        size: size * 0.56,
      ),
    );
  }
}

String formatShortDate(DateTime dt) => DateFormat('d MMM yyyy').format(dt);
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
      decoration: BoxDecoration(
        color: status.bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        status.label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: status.color,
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
    return InkWell(
      onTap: onDetailTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: status.bgColor,
          borderRadius: BorderRadius.circular(14),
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
                      color: status.color.withValues(alpha: 0.85),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          status.label,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: status.color,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Lihat Detail →',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Icon(
              Icons.info_outline_rounded,
              color: status.color.withValues(alpha: 0.35),
              size: 32,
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: Icon(icon, size: 18, color: AppColors.primary),
        ),
        child: Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ),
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
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => SafeArea(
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
                  color: const Color(0xFFD6DEE8),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Referensi: $source',
              style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            ...rows.map(
              (r) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: r.$3.withValues(alpha: 0.09),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(color: r.$3, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          r.$1,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                            color: r.$3,
                          ),
                        ),
                      ),
                      Text(
                        r.$2,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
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
              style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
            ),
          ],
        ),
      ),
    ),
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
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFF2F7FD),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.tune_rounded, size: 18, color: AppColors.primary),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            const Text(
              'Ganti',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 2),
            const Icon(Icons.keyboard_arrow_down_rounded,
                size: 18, color: AppColors.primary),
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
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => SafeArea(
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
                  color: const Color(0xFFD6DEE8),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(fontSize: 17.5, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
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
                      color: isSelected
                          ? AppColors.primary.withValues(alpha: 0.08)
                          : const Color(0xFFF8FAFD),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : AppColors.border,
                        width: isSelected ? 1.6 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isSelected
                              ? Icons.radio_button_checked_rounded
                              : Icons.radio_button_off_rounded,
                          color: isSelected ? AppColors.primary : AppColors.textMuted,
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
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                summaryOf(opt),
                                style: const TextStyle(
                                  fontSize: 12.2,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.normalGreen,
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
    ),
  );
}
