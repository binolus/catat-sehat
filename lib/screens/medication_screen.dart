import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../data/notification_service.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class MedicationScreen extends StatefulWidget {
  final bool embedded;
  final VoidCallback? onDataChanged;

  const MedicationScreen({
    super.key,
    this.embedded = false,
    this.onDataChanged,
  });

  @override
  State<MedicationScreen> createState() => _MedicationScreenState();
}

class _MedicationScreenState extends State<MedicationScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  List<MedicationSchedule> _schedules = [];
  List<MedicationLog> _todayLogs = [];
  List<MedicationLog> _allLogs = [];
  List<PrnMedicationLog> _prnLogs = [];
  bool _loading = true;

  String get _todayKey => formatDateKey(DateTime.now());

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      DatabaseHelper.instance.getMedicationSchedules(),
      DatabaseHelper.instance.getMedicationLogs(dateKey: _todayKey),
      DatabaseHelper.instance.getMedicationLogs(),
      DatabaseHelper.instance.getPrnMedicationLogs(),
    ]);
    if (!mounted) return;
    setState(() {
      _schedules = results[0] as List<MedicationSchedule>;
      _todayLogs = results[1] as List<MedicationLog>;
      _allLogs = results[2] as List<MedicationLog>;
      _prnLogs = results[3] as List<PrnMedicationLog>;
      _loading = false;
    });
  }

  MedicationLog? _findTodayLog(int scheduleId, String time) {
    for (final l in _todayLogs) {
      if (l.scheduleId == scheduleId && l.scheduledTime == time) {
        return l;
      }
    }
    return null;
  }

  Future<void> _editTakenTime(MedicationLog log) async {
    if (log.id == null) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(log.takenAt),
      helpText: 'Ubah Jam Minum ${log.medicationName}',
    );
    if (picked == null || !mounted) return;

    final updated = DateTime(
      log.takenAt.year,
      log.takenAt.month,
      log.takenAt.day,
      picked.hour,
      picked.minute,
    );
    await DatabaseHelper.instance.updateMedicationLogTakenAt(log.id!, updated);
    await _load();
    if (!mounted) return;
    final hh = picked.hour.toString().padLeft(2, '0');
    final mm = picked.minute.toString().padLeft(2, '0');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Jam minum ${log.medicationName} diperbarui ke $hh:$mm.'),
      ),
    );
  }

  Future<void> _toggleTaken(MedicationSchedule s, String time) async {
    if (s.id == null) return;
    final res = await DatabaseHelper.instance.toggleMedicationTaken(
      schedule: s,
      scheduledTime: time,
      dateKey: _todayKey,
    );
    if (res.taken && res.isLowStock && res.remainingStock != null) {
      await NotificationService.instance
          .showLowStockNotification(s, res.remainingStock!);
      if (mounted) {
        final unit = s.form.toLowerCase();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res.remainingStock! <= 0
                  ? 'Stok ${s.name} habis (0 $unit). Segera isi ulang!'
                  : 'Stok ${s.name} menipis: sisa ${res.remainingStock} $unit.',
            ),
            action: SnackBarAction(
              label: 'Isi Ulang',
              onPressed: () => _openRefillDialog(s),
            ),
          ),
        );
      }
    }
    // Resync so taking a dose early skips today's pending alarm, or unticking restores it.
    await NotificationService.instance.syncMedicationNotifications(_schedules);
    widget.onDataChanged?.call();
    _load();
  }

  static String _formatIntakeQuantity(String raw, String form) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '1 ${form.toLowerCase()}';
    if (RegExp(r'^\d+(?:[.,]\d+)?$').hasMatch(trimmed)) {
      return '$trimmed ${form.toLowerCase()}';
    }
    return trimmed;
  }

  Future<void> _openPrnForm() async {
    final nameCtrl = TextEditingController();
    final dosageCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String form = 'Tablet';
    DateTime takenAt = DateTime.now();

    const forms = ['Tablet', 'Kapsul', 'Sirup', 'Tetes', 'Lainnya'];
    const quickReasons = ['Pusing', 'Demam', 'Nyeri Lambung', 'Alergi', 'Batuk / Flu'];

    // Collect remembered medications from previous PRN logs and routine schedules
    final seenKeys = <String>{};
    final remembered = <({String name, String dosage, String form, String? reason})>[];
    for (final l in _prnLogs) {
      final n = l.medicationName.trim();
      final d = l.dosage.trim();
      if (n.isEmpty) continue;
      final key = '${n.toLowerCase()}|${d.toLowerCase()}';
      if (seenKeys.add(key)) {
        remembered.add((
          name: n,
          dosage: d,
          form: forms.contains(l.form) ? l.form : 'Tablet',
          reason: l.reason.trim().isNotEmpty && l.reason.trim() != 'Sesuai kebutuhan'
              ? l.reason.trim()
              : null,
        ));
      }
    }
    for (final s in _schedules) {
      final n = s.name.trim();
      final d = s.dosage.trim();
      if (n.isEmpty) continue;
      final key = '${n.toLowerCase()}|${d.toLowerCase()}';
      if (seenKeys.add(key)) {
        remembered.add((
          name: n,
          dosage: d,
          form: forms.contains(s.form) ? s.form : 'Tablet',
          reason: null,
        ));
      }
    }

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cs.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final cs = ctx.cs;
          final query = nameCtrl.text.trim().toLowerCase();
          final matchedSuggestions = query.isEmpty
              ? const <({String name, String dosage, String form, String? reason})>[]
              : remembered.where((m) {
                  final combined = '${m.name} ${m.dosage}'.toLowerCase();
                  final exactMatch = m.name.toLowerCase() == query &&
                      dosageCtrl.text.trim().toLowerCase() == m.dosage.toLowerCase();
                  return !exactMatch && combined.contains(query);
                }).take(5).toList();

          void applyRemembered(
            ({String name, String dosage, String form, String? reason}) m,
          ) {
            setModalState(() {
              nameCtrl.text = m.name;
              nameCtrl.selection = TextSelection.collapsed(offset: m.name.length);
              dosageCtrl.text = m.dosage;
              form = m.form;
              if (m.reason != null && reasonCtrl.text.trim().isEmpty) {
                reasonCtrl.text = m.reason!;
              }
            });
          }

          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 14,
              bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
            ),
            child: SingleChildScrollView(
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
                  const SizedBox(height: 14),
                  Text(
                    'Catat Obat (Sesuai Kebutuhan)',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: cs.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Catat obat yang diminum mendadak tanpa membuat jadwal pengingat rutin.',
                    style: TextStyle(fontSize: 12.5, color: cs.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) => setModalState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Nama & Kekuatan Obat',
                      hintText: 'Contoh: Kaditic 50 mg, Parasetamol 500 mg',
                    ),
                  ),
                  if (matchedSuggestions.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Material(
                      color: cs.cardBg,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: cs.primary.withValues(alpha: 0.35),
                          width: cs.borderWidth,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: matchedSuggestions.map((m) {
                          return ListTile(
                            dense: true,
                            visualDensity: VisualDensity.compact,
                            leading: Icon(
                              Icons.medication_outlined,
                              size: 18,
                              color: cs.primary,
                            ),
                            title: Text(
                              '${m.name} ${m.dosage}'.trim(),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: cs.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              m.reason != null
                                  ? '${m.form} • ${m.reason}'
                                  : m.form,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: cs.textSecondary,
                              ),
                            ),
                            trailing: Text(
                              'Pilih',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: cs.primary,
                              ),
                            ),
                            onTap: () => applyRemembered(m),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: dosageCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Jumlah Minum',
                            hintText: 'Contoh: 1, 0.5, 5 ml',
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          key: ValueKey('prn_form_$form'),
                          initialValue: form,
                          decoration: const InputDecoration(labelText: 'Bentuk / Satuan'),
                          items: forms
                              .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => form = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: reasonCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Alasan / Keluhan',
                      hintText: 'Contoh: Pusing, demam',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: quickReasons
                        .map(
                          (r) => ActionChip(
                            label: Text(r, style: const TextStyle(fontSize: 12)),
                            onPressed: () {
                              setModalState(() => reasonCtrl.text = r);
                            },
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: cs.cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: cs.border,
                        width: cs.borderWidth,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.schedule_rounded,
                              size: 18,
                              color: cs.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Waktu Minum: ${formatDateTime(takenAt)}',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: cs.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  final now = DateTime.now();
                                  final pickedDate = await showDatePicker(
                                    context: ctx,
                                    initialDate: takenAt,
                                    firstDate: DateTime(now.year - 5),
                                    lastDate: DateTime(now.year + 1),
                                  );
                                  if (pickedDate != null) {
                                    setModalState(() {
                                      takenAt = DateTime(
                                        pickedDate.year,
                                        pickedDate.month,
                                        pickedDate.day,
                                        takenAt.hour,
                                        takenAt.minute,
                                      );
                                    });
                                  }
                                },
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.calendar_today_rounded,
                                  size: 16,
                                ),
                                label: const Text('Ubah Tanggal'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  final pickedTime = await showTimePicker(
                                    context: ctx,
                                    initialTime: TimeOfDay.fromDateTime(takenAt),
                                  );
                                  if (pickedTime != null) {
                                    setModalState(() {
                                      takenAt = DateTime(
                                        takenAt.year,
                                        takenAt.month,
                                        takenAt.day,
                                        pickedTime.hour,
                                        pickedTime.minute,
                                      );
                                    });
                                  }
                                },
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 40),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.access_time_rounded,
                                  size: 16,
                                ),
                                label: const Text('Ubah Jam'),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Catatan Tambahan (Opsional)',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      final medName = nameCtrl.text.trim();
                      if (medName.isEmpty) return;
                      await DatabaseHelper.instance.insertPrnMedicationLog(
                        PrnMedicationLog(
                          medicationName: medName,
                          dosage: _formatIntakeQuantity(dosageCtrl.text, form),
                          form: form,
                          reason: reasonCtrl.text.trim().isEmpty
                              ? 'Sesuai kebutuhan'
                              : reasonCtrl.text.trim(),
                          dateKey: formatDateKey(takenAt),
                          takenAt: takenAt,
                          notes: notesCtrl.text.trim().isEmpty
                              ? null
                              : notesCtrl.text.trim(),
                        ),
                      );
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    },
                    child: const Text('Simpan Catatan Obat'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    nameCtrl.dispose();
    dosageCtrl.dispose();
    reasonCtrl.dispose();
    notesCtrl.dispose();

    if (saved == true) {
      await _load();
      widget.onDataChanged?.call();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Catatan obat insidental tersimpan.')),
        );
      }
    }
  }

  Future<void> _deletePrnLog(PrnMedicationLog log) async {
    if (log.id == null) return;
    await DatabaseHelper.instance.deletePrnMedicationLog(log.id!);
    await _load();
  }

  Widget _buildCombinedHistoryTab(AppPalette cs, Color greenFg, Color greenBg) {
    if (_allLogs.isEmpty && _prnLogs.isEmpty) {
      return Center(
        child: Text(
          'Belum ada riwayat minum obat.',
          style: TextStyle(color: cs.textMuted),
        ),
      );
    }

    final grouped = <String, List<({DateTime takenAt, MedicationLog? routine, PrnMedicationLog? prn})>>{};
    for (final l in _allLogs) {
      grouped.putIfAbsent(l.dateKey, () => []).add((takenAt: l.takenAt, routine: l, prn: null));
    }
    for (final p in _prnLogs) {
      grouped.putIfAbsent(p.dateKey, () => []).add((takenAt: p.takenAt, routine: null, prn: p));
    }
    final sortedDates = grouped.keys.toList()..sort((a, b) => b.compareTo(a));
    final prnFg = cs.statusFg(AppColors.riskOrange);
    final prnBg = cs.statusBg(prnFg, AppColors.riskOrangeBg);

    String formatDayHeader(String dateKey) {
      final parsed = DateTime.tryParse(dateKey);
      if (parsed == null) return dateKey;
      return DateFormat('d MMMM yyyy', 'id_ID').format(parsed);
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 100),
      itemCount: sortedDates.length,
      itemBuilder: (ctx, idx) {
        final dateKey = sortedDates[idx];
        final entries = grouped[dateKey]!
          ..sort((a, b) => b.takenAt.compareTo(a.takenAt));

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: cs.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: cs.border, width: cs.borderWidth),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.calendar_today_rounded, size: 15, color: cs.primary),
                  const SizedBox(width: 6),
                  Text(
                    formatDayHeader(dateKey),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: cs.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${entries.length} obat',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: cs.textMuted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              for (final item in entries)
                if (item.routine != null)
                  ListTile(
                    onTap: () => _editTakenTime(item.routine!),
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: greenBg,
                      child: Icon(Icons.check_rounded, color: greenFg, size: 18),
                    ),
                    title: Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.routine!.medicationName,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: cs.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: greenBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Rutin',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: greenFg,
                            ),
                          ),
                        ),
                      ],
                    ),
                    subtitle: Text(
                      'Jadwal ${item.routine!.scheduledTime} • Diminum ${DateFormat('HH:mm').format(item.routine!.takenAt)}',
                      style: TextStyle(fontSize: 12, color: cs.textSecondary),
                    ),
                    trailing: IconButton(
                      tooltip: 'Ubah jam minum',
                      onPressed: () => _editTakenTime(item.routine!),
                      icon: Icon(Icons.edit_outlined, size: 18, color: cs.primary),
                    ),
                  )
                else if (item.prn != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    leading: CircleAvatar(
                      radius: 18,
                      backgroundColor: prnBg,
                      child: Icon(Icons.medication_liquid_rounded, color: prnFg, size: 18),
                    ),
                    title: Row(
                      children: [
                        Flexible(
                          child: Text(
                            '${item.prn!.medicationName} (${item.prn!.dosage})',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                              color: cs.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: prnBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Insidental',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: prnFg,
                            ),
                          ),
                        ),
                      ],
                    ),
                    subtitle: Text(
                      'Jam ${DateFormat('HH:mm').format(item.prn!.takenAt)} • ${item.prn!.reason}',
                      style: TextStyle(fontSize: 12, color: cs.textSecondary),
                    ),
                    trailing: IconButton(
                      tooltip: 'Hapus catatan obat insidental',
                      onPressed: () => _deletePrnLog(item.prn!),
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: cs.statusFg(AppColors.highRed),
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openRefillDialog(MedicationSchedule s) async {
    if (s.id == null) return;
    final addCtrl = TextEditingController(text: '30');
    final unit = s.form.toLowerCase();
    final amount = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Isi Ulang Stok ${s.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Stok saat ini: ${s.stockCount ?? 0} $unit',
              style: TextStyle(fontSize: 13, color: ctx.cs.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: addCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Tambah jumlah ($unit)',
                hintText: '30',
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [10, 20, 30].map((preset) {
                return ActionChip(
                  label: Text('+$preset'),
                  onPressed: () => addCtrl.text = '$preset',
                );
              }).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              final v = int.tryParse(addCtrl.text.trim());
              if (v != null && v > 0) Navigator.pop(ctx, v);
            },
            child: const Text('Tambah Stok'),
          ),
        ],
      ),
    );
    if (amount != null && amount > 0) {
      await DatabaseHelper.instance.refillMedicationStock(s.id!, amount);
      await _load();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Stok ${s.name} ditambah +$amount $unit.')),
        );
      }
    }
  }

  Future<void> _openForm({MedicationSchedule? editing}) async {
    final nameCtrl = TextEditingController(text: editing?.name ?? '');
    final dosageCtrl = TextEditingController(text: editing?.dosage ?? '1 tablet');
    final notesCtrl = TextEditingController(text: editing?.notes ?? '');
    final stockCtrl = TextEditingController(
      text: editing?.stockCount != null ? '${editing!.stockCount}' : '30',
    );
    final dosePerCtrl = TextEditingController(
      text: '${editing?.dosePerIntake ?? 1}',
    );
    final thresholdCtrl = TextEditingController(
      text: '${editing?.lowStockThreshold ?? 5}',
    );
    final formKey = GlobalKey<FormState>();

    String formType = editing?.form ?? 'Tablet';
    String rule = editing?.rule ?? 'Sesudah Makan';
    bool trackStock = editing?.tracksStock ?? false;
    bool isLimitedDuration = editing?.isLimitedDuration ?? false;
    DateTime startDate = editing?.startDate ?? DateTime.now();
    final durationCtrl = TextEditingController(
      text: '${editing?.durationDays ?? 5}',
    );
    final times = List<String>.from(editing?.times ?? ['07:00', '19:00']);

    const formOptions = ['Tablet', 'Kapsul', 'Sirup', 'Tetes', 'Lainnya'];
    const ruleOptions = ['Sebelum Makan', 'Sesudah Makan', 'Saat Makan', 'Bebas'];
    final cs = context.cs;

    final saved = await showModalBottomSheet<bool>(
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
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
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
                      editing == null
                          ? 'Buat Pengingat Minum Obat'
                          : 'Ubah Pengingat Obat',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: pcs.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Nama & Kekuatan Obat',
                        hintText: 'Contoh: Kaditic 50 mg, Amoxicillin 500 mg',
                      ),
                      validator: (v) =>
                          (v ?? '').trim().isEmpty ? 'Wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: dosageCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Jumlah Minum',
                              hintText: 'Contoh: 1, 0.5, 5 ml',
                            ),
                            validator: (v) =>
                                (v ?? '').trim().isEmpty ? 'Wajib diisi' : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: formType,
                            decoration: const InputDecoration(labelText: 'Bentuk / Satuan'),
                            items: formOptions
                                .map((e) =>
                                    DropdownMenuItem(value: e, child: Text(e)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setModalState(() => formType = v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: rule,
                      decoration: const InputDecoration(labelText: 'Aturan Minum'),
                      items: ruleOptions
                          .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setModalState(() => rule = v);
                      },
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Jam Pengingat',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: pcs.textPrimary,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            final picked = await showTimePicker(
                              context: ctx,
                              initialTime: const TimeOfDay(hour: 8, minute: 0),
                            );
                            if (picked != null) {
                              final formatted =
                                  '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
                              if (!times.contains(formatted)) {
                                setModalState(() {
                                  times.add(formatted);
                                  times.sort();
                                });
                              }
                            }
                          },
                          icon: const Icon(Icons.add_alarm_rounded, size: 18),
                          label: const Text('Tambah Jam'),
                        ),
                      ],
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: times
                          .map(
                            (t) => InputChip(
                              label: Text(
                                t,
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              onDeleted: times.length > 1
                                  ? () => setModalState(() => times.remove(t))
                                  : null,
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 12),

                    // Stock Tracking section
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                      decoration: BoxDecoration(
                        color: pcs.surfaceAlt,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: pcs.border,
                          width: pcs.borderWidth,
                        ),
                      ),
                      child: Column(
                        children: [
                          SwitchListTile.adaptive(
                            contentPadding: EdgeInsets.zero,
                            value: trackStock,
                            onChanged: (v) => setModalState(() => trackStock = v),
                            title: Text(
                              'Pantau Stok Obat',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: pcs.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              'Kurangi stok otomatis tiap minum & ingatkan saat menipis',
                              style: TextStyle(
                                fontSize: 11.8,
                                color: pcs.textSecondary,
                              ),
                            ),
                          ),
                          if (trackStock) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: stockCtrl,
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      labelText: 'Sisa Stok',
                                      suffixText: formType.toLowerCase(),
                                    ),
                                    validator: (v) {
                                      if (!trackStock) return null;
                                      final n = int.tryParse((v ?? '').trim());
                                      if (n == null || n < 0) return 'Angka ≥ 0';
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextFormField(
                                    controller: dosePerCtrl,
                                    keyboardType: TextInputType.number,
                                    decoration: const InputDecoration(
                                      labelText: 'Per Minum',
                                    ),
                                    validator: (v) {
                                      if (!trackStock) return null;
                                      final n = int.tryParse((v ?? '').trim());
                                      if (n == null || n < 1) return 'Min 1';
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            TextFormField(
                              controller: thresholdCtrl,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: 'Ingatkan jika stok ≤',
                                suffixText: formType.toLowerCase(),
                              ),
                              validator: (v) {
                                if (!trackStock) return null;
                                final n = int.tryParse((v ?? '').trim());
                                if (n == null || n < 0) return 'Angka ≥ 0';
                                return null;
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: pcs.cardBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: pcs.border,
                          width: pcs.borderWidth,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Durasi Jadwal Obat',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: pcs.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              ChoiceChip(
                                label: const Text('Rutin Terus-Menerus'),
                                selected: !isLimitedDuration,
                                onSelected: (sel) {
                                  if (sel) {
                                    setModalState(() => isLimitedDuration = false);
                                  }
                                },
                              ),
                              ChoiceChip(
                                label: const Text('Durasi Terbatas'),
                                selected: isLimitedDuration,
                                onSelected: (sel) {
                                  if (sel) {
                                    setModalState(() => isLimitedDuration = true);
                                  }
                                },
                              ),
                            ],
                          ),
                          if (isLimitedDuration) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Mulai: ${DateFormat('dd MMM yyyy').format(startDate)}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: pcs.textPrimary,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: () async {
                                    final now = DateTime.now();
                                    final picked = await showDatePicker(
                                      context: ctx,
                                      initialDate: startDate,
                                      firstDate: DateTime(now.year - 1),
                                      lastDate: DateTime(now.year + 2),
                                    );
                                    if (picked != null) {
                                      setModalState(() => startDate = picked);
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.calendar_today_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('Ubah Tanggal'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: const [3, 5, 7, 10, 14].map((d) {
                                final sel =
                                    (int.tryParse(durationCtrl.text.trim()) ?? 0) == d;
                                return ChoiceChip(
                                  label: Text('$d hari'),
                                  selected: sel,
                                  onSelected: (_) => setModalState(() {
                                    durationCtrl.text = '$d';
                                  }),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              controller: durationCtrl,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setModalState(() {}),
                              decoration: const InputDecoration(
                                labelText: 'Lama Minum (hari)',
                                hintText: 'Contoh: 5',
                                suffixText: 'hari',
                              ),
                              validator: (v) {
                                if (!isLimitedDuration) return null;
                                final n = int.tryParse((v ?? '').trim());
                                if (n == null || n < 1 || n > 365) {
                                  return 'Isi 1 sampai 365 hari';
                                }
                                return null;
                              },
                            ),
                            Builder(
                              builder: (_) {
                                final d = int.tryParse(durationCtrl.text.trim());
                                if (d == null || d < 1) return const SizedBox.shrink();
                                final end = DateTime(
                                  startDate.year,
                                  startDate.month,
                                  startDate.day,
                                ).add(Duration(days: d - 1));
                                return Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    'Aktif ${DateFormat('dd MMM').format(startDate)} - ${DateFormat('dd MMM yyyy').format(end)} ($d hari)',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: pcs.primary,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: notesCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Catatan (opsional)',
                        hintText: 'Mis. Minum dengan air putih hangat',
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        if (times.isEmpty) return;
                        final parsedDuration = isLimitedDuration
                            ? (int.tryParse(durationCtrl.text.trim()) ?? 5)
                            : null;
                        final schedule = MedicationSchedule(
                          id: editing?.id,
                          name: nameCtrl.text.trim(),
                          dosage: _formatIntakeQuantity(dosageCtrl.text, formType),
                          form: formType,
                          rule: rule,
                          times: times,
                          active: editing?.active ?? true,
                          notes: notesCtrl.text.trim().isEmpty
                              ? null
                              : notesCtrl.text.trim(),
                          stockCount: trackStock
                              ? int.tryParse(stockCtrl.text.trim()) ?? 0
                              : null,
                          dosePerIntake: trackStock
                              ? (int.tryParse(dosePerCtrl.text.trim()) ?? 1)
                              : 1,
                          lowStockThreshold: trackStock
                              ? (int.tryParse(thresholdCtrl.text.trim()) ?? 5)
                              : 5,
                          startDate: isLimitedDuration
                              ? DateTime(startDate.year, startDate.month, startDate.day)
                              : null,
                          durationDays: parsedDuration,
                          createdAt: editing?.createdAt ?? DateTime.now(),
                        );
                        if (editing == null) {
                          await DatabaseHelper.instance
                              .insertMedicationSchedule(schedule);
                        } else {
                          await DatabaseHelper.instance
                              .updateMedicationSchedule(schedule);
                        }
                        final refreshed =
                            await DatabaseHelper.instance.getMedicationSchedules();
                        await NotificationService.instance
                            .syncMedicationNotifications(refreshed);
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      },
                      child: Text(
                        editing == null ? 'Simpan Pengingat' : 'Simpan Perubahan',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );

    if (saved == true) _load();
  }

  Future<void> _toggleActive(MedicationSchedule s, bool val) async {
    await DatabaseHelper.instance.updateMedicationSchedule(
      s.copyWith(active: val),
    );
    final refreshed = await DatabaseHelper.instance.getMedicationSchedules();
    await NotificationService.instance.syncMedicationNotifications(refreshed);
    widget.onDataChanged?.call();
    _load();
  }

  Future<void> _completeSchedule(MedicationSchedule s) async {
    await DatabaseHelper.instance.updateMedicationSchedule(
      s.copyWith(active: false),
    );
    final refreshed = await DatabaseHelper.instance.getMedicationSchedules();
    await NotificationService.instance.syncMedicationNotifications(refreshed);
    widget.onDataChanged?.call();
    await _load();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Jadwal ${s.name} ditandai selesai. Riwayat minum tetap tersimpan.',
          ),
        ),
      );
    }
  }

  Future<void> _deleteSchedule(MedicationSchedule s) async {
    if (s.id == null) return;
    bool alsoDeleteLogs = false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text('Hapus Jadwal ${s.name}?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Jadwal pengingat akan dihapus. Secara bawaan, riwayat minum obat sebelumnya tetap disimpan agar catatan harian tidak hilang.',
                style: TextStyle(fontSize: 13, color: ctx.cs.textSecondary),
              ),
              const SizedBox(height: 10),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: alsoDeleteLogs,
                onChanged: (v) => setDlgState(() => alsoDeleteLogs = v ?? false),
                title: const Text(
                  'Ikut hapus riwayat minum obat ini',
                  style: TextStyle(fontSize: 13),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: TextButton.styleFrom(
                foregroundColor: ctx.cs.statusFg(AppColors.highRed),
              ),
              child: const Text('Hapus'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true) return;
    await DatabaseHelper.instance.deleteMedicationSchedule(
      s.id!,
      deleteLogs: alsoDeleteLogs,
    );
    final refreshed = await DatabaseHelper.instance.getMedicationSchedules();
    await NotificationService.instance.syncMedicationNotifications(refreshed);
    widget.onDataChanged?.call();
    _load();
  }

  Widget _buildLowStockBanner(AppPalette cs, List<MedicationSchedule> lowStockMeds) {
    if (lowStockMeds.isEmpty) return const SizedBox.shrink();
    final hasEmpty = lowStockMeds.any((m) => m.isOutOfStock);
    final baseColor = hasEmpty ? AppColors.highRed : AppColors.riskOrange;
    final fg = cs.statusFg(baseColor);
    final bg = cs.statusBg(
      fg,
      hasEmpty ? AppColors.highRedBg : AppColors.riskOrangeBg,
    );
    final summary = lowStockMeds
        .map((m) => '${m.name} (${m.stockCount} ${m.form.toLowerCase()})')
        .join(', ');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: fg.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.inventory_2_outlined, color: fg, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasEmpty ? 'Peringatan: Stok Obat Habis' : 'Stok Obat Mulai Menipis',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  summary,
                  style: TextStyle(
                    fontSize: 12,
                    color: cs.textPrimary,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _stockChip(AppPalette cs, MedicationSchedule s) {
    if (!s.tracksStock) return const SizedBox.shrink();
    final unit = s.form.toLowerCase();
    final baseColor = s.isOutOfStock
        ? AppColors.highRed
        : (s.isLowStock ? AppColors.riskOrange : AppColors.normalGreen);
    final fg = cs.statusFg(baseColor);
    final bg = cs.statusBg(
      fg,
      s.isOutOfStock
          ? AppColors.highRedBg
          : (s.isLowStock ? AppColors.riskOrangeBg : AppColors.normalGreenBg),
    );
    final label = s.isOutOfStock
        ? 'Stok habis (0 $unit)'
        : 'Sisa ${s.stockCount} $unit${s.isLowStock ? ' • Menipis' : ''}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            s.isLowStock ? Icons.warning_amber_rounded : Icons.inventory_2_outlined,
            size: 13,
            color: fg,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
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
    final now = DateTime.now();
    final lowStockMeds =
        _schedules.where((s) => s.isActiveOnDate(now) && s.isLowStock).toList();

    final todayItems = <(MedicationSchedule, String)>[];
    for (final s in _schedules.where((e) => e.isActiveOnDate(now))) {
      for (final t in s.times) {
        todayItems.add((s, t));
      }
    }
    todayItems.sort((a, b) => a.$2.compareTo(b.$2));

    return Scaffold(
      backgroundColor: cs.pageBg,
      appBar: AppBar(
        automaticallyImplyLeading: !widget.embedded,
        title: Text(widget.embedded ? 'Minum Obat' : 'Pengingat Minum Obat'),
        actions: [
          IconButton(
            tooltip: 'Buat Pengingat Minum Obat',
            onPressed: () => _openForm(),
            icon: Icon(Icons.add_circle_outline_rounded, color: cs.primary),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: cs.primary,
          unselectedLabelColor: cs.textSecondary,
          indicatorColor: cs.primary,
          tabs: const [
            Tab(text: 'Hari Ini'),
            Tab(text: 'Jadwal'),
            Tab(text: 'Riwayat'),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                // Tab 1: Today's Checklist
                todayItems.isEmpty
                    ? _EmptyMedView(onAdd: () => _openForm())
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 100),
                        children: [
                          Builder(
                            builder: (_) {
                              final totalCount = todayItems.length;
                              final takenCount = todayItems
                                  .where((pair) => _findTodayLog(pair.$1.id!, pair.$2) != null)
                                  .length;
                              final pct = totalCount == 0
                                  ? 0
                                  : ((takenCount / totalCount) * 100).round();
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: cs.cardBg,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: cs.border,
                                    width: cs.borderWidth,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Progres Obat Rutin Hari Ini',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: cs.textSecondary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '$takenCount dari $totalCount dosis diminum',
                                            style: TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w800,
                                              color: cs.textPrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: greenBg,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '$pct%',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w800,
                                          color: greenFg,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          _buildLowStockBanner(cs, lowStockMeds),
                          ...todayItems.map((pair) {
                            final (s, time) = pair;
                            final takenLog = _findTodayLog(s.id!, time);
                            final taken = takenLog != null;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: taken ? greenBg : cs.surfaceAlt,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: taken
                                      ? greenFg.withValues(alpha: 0.4)
                                      : cs.border,
                                  width: cs.borderWidth,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: taken
                                          ? greenFg
                                          : cs.primary.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      time,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                        color: taken
                                            ? (cs.isDark
                                                ? const Color(0xFF061526)
                                                : Colors.white)
                                            : cs.primary,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.name,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                            color: cs.textPrimary,
                                            decoration: taken
                                                ? TextDecoration.lineThrough
                                                : null,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${s.dosage} (${s.form}) • ${s.rule}',
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: cs.textSecondary,
                                          ),
                                        ),
                                        if (s.dayProgressLabel(now) != null) ...[
                                          const SizedBox(height: 5),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2.5,
                                            ),
                                            decoration: BoxDecoration(
                                              color: cs.primary.withValues(alpha: 0.12),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              s.dayProgressLabel(now)!,
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: cs.primary,
                                              ),
                                            ),
                                          ),
                                        ],
                                        if (takenLog != null) ...[
                                          const SizedBox(height: 5),
                                          InkWell(
                                            onTap: () => _editTakenTime(takenLog),
                                            borderRadius: BorderRadius.circular(8),
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(
                                                vertical: 2,
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.edit_outlined,
                                                    size: 13.5,
                                                    color: greenFg,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Flexible(
                                                    child: Text(
                                                      'Diminum ${takenLog.takenAt.hour.toString().padLeft(2, '0')}:${takenLog.takenAt.minute.toString().padLeft(2, '0')} • Ubah jam',
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight: FontWeight.w700,
                                                        color: greenFg,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                        if (s.tracksStock) ...[
                                          const SizedBox(height: 6),
                                          _stockChip(cs, s),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton.tonal(
                                    onPressed: () => _toggleTaken(s, time),
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(0, 38),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 12),
                                      backgroundColor: taken
                                          ? greenFg
                                          : cs.primary.withValues(alpha: 0.16),
                                      foregroundColor: taken
                                          ? (cs.isDark
                                              ? const Color(0xFF061526)
                                              : Colors.white)
                                          : cs.primary,
                                    ),
                                    child: Text(taken ? 'Sudah' : 'Minum'),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),

                // Tab 2: Schedules
                _schedules.isEmpty
                    ? _EmptyMedView(onAdd: () => _openForm())
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 100),
                        children: [
                          _buildLowStockBanner(cs, lowStockMeds),
                          ..._schedules.map((s) {
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: cs.cardBg,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: cs.border,
                                  width: cs.borderWidth,
                                ),
                                boxShadow: cs.cardShadow,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          s.name,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15.5,
                                            color: cs.textPrimary,
                                          ),
                                        ),
                                      ),
                                      Switch(
                                        value: s.active,
                                        onChanged: (v) => _toggleActive(s, v),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    '${s.dosage} (${s.form}) • ${s.rule}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: cs.textSecondary,
                                    ),
                                  ),
                                  if (s.dayProgressLabel(now) != null) ...[
                                    const SizedBox(height: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: s.isExpiredOn(now)
                                            ? greenBg
                                            : cs.primary.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        s.dayProgressLabel(now)!,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: s.isExpiredOn(now)
                                              ? greenFg
                                              : cs.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                  if (s.tracksStock) ...[
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        _stockChip(cs, s),
                                        const SizedBox(width: 8),
                                        Text(
                                          '(-${s.dosePerIntake}/minum)',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: cs.textMuted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    children: s.times
                                        .map(
                                          (t) => Chip(
                                            label: Text(
                                              t,
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            visualDensity: VisualDensity.compact,
                                          ),
                                        )
                                        .toList(),
                                  ),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: Wrap(
                                      alignment: WrapAlignment.end,
                                      spacing: 4,
                                      children: [
                                        if (s.active)
                                          TextButton.icon(
                                            onPressed: () => _completeSchedule(s),
                                            style: TextButton.styleFrom(
                                              foregroundColor: greenFg,
                                            ),
                                            icon: const Icon(
                                              Icons.check_circle_outline_rounded,
                                              size: 16,
                                            ),
                                            label: const Text('Selesai'),
                                          ),
                                        if (s.tracksStock)
                                          TextButton.icon(
                                            onPressed: () => _openRefillDialog(s),
                                            icon: const Icon(
                                              Icons.add_box_outlined,
                                              size: 16,
                                            ),
                                            label: const Text('Isi Ulang'),
                                          ),
                                        TextButton(
                                          onPressed: () => _openForm(editing: s),
                                          child: const Text('Ubah'),
                                        ),
                                        TextButton(
                                          onPressed: () => _deleteSchedule(s),
                                          style: TextButton.styleFrom(
                                            foregroundColor:
                                                cs.statusFg(AppColors.highRed),
                                          ),
                                          child: const Text('Hapus'),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),

                // Tab 3: Combined Daily History (Rutin + Insidental)
                _buildCombinedHistoryTab(cs, greenFg, greenBg),
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 12),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _openPrnForm,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.edit_note_rounded, size: 18),
                  label: const Text(
                    'Catat Obat',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _openForm(),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text(
                    'Jadwal Rutin',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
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

class _EmptyMedView extends StatelessWidget {
  final VoidCallback onAdd;
  const _EmptyMedView({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.medication_outlined, size: 48, color: cs.textMuted),
            const SizedBox(height: 12),
            Text(
              'Belum ada pengingat minum obat yang aktif',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: cs.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Tambahkan jadwal obat rutin agar tidak terlewat.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: cs.textSecondary),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Buat Pengingat Minum Obat'),
            ),
          ],
        ),
      ),
    );
  }
}
