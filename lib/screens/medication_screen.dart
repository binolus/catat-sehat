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
    _load();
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
                          stockCount: trackStock
                              ? int.tryParse(stockCtrl.text.trim()) ?? 0
                              : null,
                          dosePerIntake: trackStock
                              ? (int.tryParse(dosePerCtrl.text.trim()) ?? 1)
                              : 1,
                          lowStockThreshold: trackStock
                              ? (int.tryParse(thresholdCtrl.text.trim()) ?? 5)
                              : 5,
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
    _load();
  }

  Future<void> _deleteSchedule(MedicationSchedule s) async {
    if (s.id == null) return;
    await DatabaseHelper.instance.deleteMedicationSchedule(s.id!);
    final refreshed = await DatabaseHelper.instance.getMedicationSchedules();
    await NotificationService.instance.syncMedicationNotifications(refreshed);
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
    final lowStockMeds =
        _schedules.where((s) => s.active && s.isLowStock).toList();

    final todayItems = <(MedicationSchedule, String)>[];
    for (final s in _schedules.where((e) => e.active)) {
      for (final t in s.times) {
        todayItems.add((s, t));
      }
    }
    todayItems.sort((a, b) => a.$2.compareTo(b.$2));

    return Scaffold(
      backgroundColor: cs.pageBg,
      appBar: AppBar(
        title: const Text('Pengingat Minum Obat'),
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
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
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
                                ],
                              ),
                            );
                          }),
                        ],
                      ),

                // Tab 3: History
                _allLogs.isEmpty
                    ? Center(
                        child: Text(
                          'Belum ada riwayat minum obat.',
                          style: TextStyle(color: cs.textMuted),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 100),
                        itemCount: _allLogs.length,
                        itemBuilder: (ctx, i) {
                          final l = _allLogs[i];
                          return ListTile(
                            onTap: () => _editTakenTime(l),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 2),
                            leading: CircleAvatar(
                              backgroundColor: greenBg,
                              child: Icon(Icons.check_rounded, color: greenFg),
                            ),
                            title: Text(
                              l.medicationName,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: cs.textPrimary,
                              ),
                            ),
                            subtitle: Text(
                              'Jadwal ${l.scheduledTime} • Diminum ${formatDateTime(l.takenAt)}',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: cs.textSecondary,
                              ),
                            ),
                            trailing: IconButton(
                              tooltip: 'Ubah jam minum',
                              onPressed: () => _editTakenTime(l),
                              icon: Icon(
                                Icons.edit_outlined,
                                size: 19,
                                color: cs.primary,
                              ),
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
            label: const Text('Buat Pengingat Minum Obat'),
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
