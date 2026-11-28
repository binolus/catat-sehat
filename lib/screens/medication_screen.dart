import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../data/notification_service.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class MedicationScreen extends StatefulWidget {
  const MedicationScreen({super.key});

  @override
  State<MedicationScreen> createState() => _MedicationScreenState();
}

class _MedicationScreenState extends State<MedicationScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  List<MedicationSchedule> _schedules = [];
  List<MedicationLog> _todayLogs = [];
  List<MedicationLog> _allLogs = [];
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
    final schedules = await DatabaseHelper.instance.getMedicationSchedules();
    final todayLogs =
        await DatabaseHelper.instance.getMedicationLogs(dateKey: _todayKey);
    final allLogs = await DatabaseHelper.instance.getMedicationLogs();
    if (!mounted) return;
    setState(() {
      _schedules = schedules;
      _todayLogs = todayLogs;
      _allLogs = allLogs;
      _loading = false;
    });
  }

  bool _isTaken(int scheduleId, String time) {
    return _todayLogs
        .any((l) => l.scheduleId == scheduleId && l.scheduledTime == time);
  }

  Future<void> _toggleTaken(MedicationSchedule s, String time) async {
    if (s.id == null) return;
    await DatabaseHelper.instance.toggleMedicationTaken(
      schedule: s,
      scheduledTime: time,
      dateKey: _todayKey,
    );
    _load();
  }

  Future<void> _openForm({MedicationSchedule? editing}) async {
    final nameCtrl = TextEditingController(text: editing?.name ?? '');
    final dosageCtrl = TextEditingController(text: editing?.dosage ?? '1 tablet');
    final notesCtrl = TextEditingController(text: editing?.notes ?? '');
    final formKey = GlobalKey<FormState>();

    String formType = editing?.form ?? 'Tablet';
    String rule = editing?.rule ?? 'Sesudah Makan';
    final times = List<String>.from(editing?.times ?? ['07:00', '19:00']);

    const formOptions = ['Tablet', 'Kapsul', 'Sirup', 'Tetes', 'Lainnya'];
    const ruleOptions = ['Sebelum Makan', 'Sesudah Makan', 'Saat Makan', 'Bebas'];

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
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
                        color: const Color(0xFFD6DEE8),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    editing == null ? 'Buat Pengingat Minum Obat' : 'Ubah Pengingat Obat',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Obat',
                      hintText: 'Mis. Amlodipine 5 mg',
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
                            labelText: 'Dosis',
                            hintText: '1 tablet',
                          ),
                          validator: (v) =>
                              (v ?? '').trim().isEmpty ? 'Wajib diisi' : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          initialValue: formType,
                          decoration: const InputDecoration(labelText: 'Bentuk'),
                          items: formOptions
                              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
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
                      const Text(
                        'Jam Pengingat',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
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
                            label: Text(t,
                                style: const TextStyle(fontWeight: FontWeight.w700)),
                            onDeleted: times.length > 1
                                ? () => setModalState(() => times.remove(t))
                                : null,
                          ),
                        )
                        .toList(),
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
                      final schedule = MedicationSchedule(
                        id: editing?.id,
                        name: nameCtrl.text.trim(),
                        dosage: dosageCtrl.text.trim(),
                        form: formType,
                        rule: rule,
                        times: times,
                        active: editing?.active ?? true,
                        notes: notesCtrl.text.trim().isEmpty
                            ? null
                            : notesCtrl.text.trim(),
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
                    child: Text(editing == null ? 'Simpan Pengingat' : 'Simpan Perubahan'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (saved == true) _load();
  }

  Future<void> _toggleActive(MedicationSchedule s, bool val) async {
    await DatabaseHelper.instance.updateMedicationSchedule(
      MedicationSchedule(
        id: s.id,
        name: s.name,
        dosage: s.dosage,
        form: s.form,
        rule: s.rule,
        times: s.times,
        active: val,
        notes: s.notes,
        createdAt: s.createdAt,
      ),
    );
    final refreshed = await DatabaseHelper.instance.getMedicationSchedules();
    await NotificationService.instance.syncMedicationNotifications(refreshed);
    _load();
  }

  Future<void> _deleteSchedule(MedicationSchedule s) async {
    if (s.id == null) return;
    await DatabaseHelper.instance.deleteMedicationSchedule(s.id!);
    final refreshed = await DatabaseHelper.instance.getMedicationSchedules();
    await NotificationService.instance.syncMedicationNotifications(refreshed);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final todayItems = <(MedicationSchedule, String)>[];
    for (final s in _schedules.where((e) => e.active)) {
      for (final t in s.times) {
        todayItems.add((s, t));
      }
    }
    todayItems.sort((a, b) => a.$2.compareTo(b.$2));

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Pengingat Minum Obat'),
        actions: [
          IconButton(
            tooltip: 'Buat Pengingat Minum',
            onPressed: () => _openForm(),
            icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.primary),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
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
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 100),
                        itemCount: todayItems.length,
                        itemBuilder: (ctx, i) {
                          final (s, time) = todayItems[i];
                          final taken = _isTaken(s.id!, time);
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: taken
                                  ? AppColors.normalGreenBg.withValues(alpha: 0.65)
                                  : const Color(0xFFF9FBFD),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: taken
                                    ? AppColors.normalGreen.withValues(alpha: 0.3)
                                    : AppColors.border,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: taken
                                        ? AppColors.normalGreen
                                        : AppColors.primary.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    time,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                      color: taken ? Colors.white : AppColors.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.name,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                          decoration: taken
                                              ? TextDecoration.lineThrough
                                              : null,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${s.dosage} (${s.form}) • ${s.rule}',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                FilledButton.tonal(
                                  onPressed: () => _toggleTaken(s, time),
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(0, 38),
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    backgroundColor: taken
                                        ? AppColors.normalGreen
                                        : AppColors.primary.withValues(alpha: 0.12),
                                    foregroundColor:
                                        taken ? Colors.white : AppColors.primary,
                                  ),
                                  child: Text(taken ? 'Sudah' : 'Minum'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                // Tab 2: Schedules
                _schedules.isEmpty
                    ? _EmptyMedView(onAdd: () => _openForm())
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 100),
                        itemCount: _schedules.length,
                        itemBuilder: (ctx, i) {
                          final s = _schedules[i];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.border),
                              boxShadow: AppTheme.cardShadow,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        s.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15.5,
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
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 6,
                                  children: s.times
                                      .map(
                                        (t) => Chip(
                                          label: Text(t,
                                              style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700)),
                                          visualDensity: VisualDensity.compact,
                                        ),
                                      )
                                      .toList(),
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    TextButton(
                                      onPressed: () => _openForm(editing: s),
                                      child: const Text('Ubah'),
                                    ),
                                    TextButton(
                                      onPressed: () => _deleteSchedule(s),
                                      style: TextButton.styleFrom(
                                          foregroundColor: AppColors.highRed),
                                      child: const Text('Hapus'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                // Tab 3: History
                _allLogs.isEmpty
                    ? const Center(
                        child: Text(
                          'Belum ada riwayat minum obat.',
                          style: TextStyle(color: AppColors.textMuted),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 100),
                        itemCount: _allLogs.length,
                        itemBuilder: (ctx, i) {
                          final l = _allLogs[i];
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 2),
                            leading: const CircleAvatar(
                              backgroundColor: AppColors.normalGreenBg,
                              child: Icon(Icons.check_rounded,
                                  color: AppColors.normalGreen),
                            ),
                            title: Text(
                              l.medicationName,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            subtitle: Text(
                              'Jadwal ${l.scheduledTime} • Diminum ${formatDateTime(l.takenAt)}',
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          );
                        },
                      ),
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
          child: FilledButton.icon(
            onPressed: () => _openForm(),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Buat Pengingat Minum'),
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
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.medication_outlined,
                size: 48, color: AppColors.textMuted),
            const SizedBox(height: 12),
            const Text(
              'Belum ada pengingat minum obat yang aktif',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            const Text(
              'Tambahkan jadwal obat rutin agar tidak terlewat.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Buat Pengingat Minum'),
            ),
          ],
        ),
      ),
    );
  }
}
