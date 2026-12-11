import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../domain/health_classifier.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/status_range_bar.dart';
import '../widgets/trend_chart.dart';

class Hba1cDetailScreen extends StatefulWidget {
  const Hba1cDetailScreen({super.key});

  @override
  State<Hba1cDetailScreen> createState() => _Hba1cDetailScreenState();
}

class _Hba1cDetailScreenState extends State<Hba1cDetailScreen> {
  List<Hba1cRecord> _records = [];
  ChartRange _range = ChartRange.year;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await DatabaseHelper.instance.getHba1cRecords();
    if (!mounted) return;
    setState(() {
      _records = rows;
      _loading = false;
    });
  }

  Future<void> _openForm({Hba1cRecord? editing}) async {
    final valCtrl = TextEditingController(
      text: editing != null ? editing.valuePercent.toStringAsFixed(1) : '',
    );
    final notesCtrl = TextEditingController(text: editing?.notes ?? '');
    DateTime recordedAt = editing?.recordedAt ?? DateTime.now();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cs.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                editing == null ? 'Catat HbA1c' : 'Edit HbA1c',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: ctx.cs.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: valCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Kadar HbA1c (%)',
                  hintText: 'Contoh: 5.6',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(
                  labelText: 'Catatan (Opsional)',
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Waktu: ${formatDateTime(recordedAt)}',
                      style: TextStyle(fontSize: 12.5, color: ctx.cs.textSecondary),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: ctx,
                        initialDate: recordedAt,
                        firstDate: DateTime(2015),
                        lastDate: DateTime.now(),
                      );
                      if (d != null) {
                        setModalState(() {
                          recordedAt = DateTime(
                            d.year,
                            d.month,
                            d.day,
                            recordedAt.hour,
                            recordedAt.minute,
                          );
                        });
                      }
                    },
                    child: const Text('Ubah Tanggal'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () async {
                  final v = double.tryParse(valCtrl.text.trim().replaceAll(',', '.'));
                  if (v == null || v < 2.0 || v > 20.0) return;
                  final rec = Hba1cRecord(
                    id: editing?.id,
                    valuePercent: v,
                    recordedAt: recordedAt,
                    notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
                  );
                  if (editing == null) {
                    await DatabaseHelper.instance.insertHba1c(rec);
                  } else {
                    await DatabaseHelper.instance.updateHba1c(rec);
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                },
                child: const Text('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
    valCtrl.dispose();
    notesCtrl.dispose();
    if (saved == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final latest = _records.isNotEmpty ? _records.first : null;
    final latestStatus =
        latest != null ? HealthClassifier.classifyHba1c(latest.valuePercent) : null;
    final chartPoints = _records
        .map(
          (r) => ChartPoint(
            date: r.recordedAt,
            primaryValue: r.valuePercent,
            tooltipText: '${r.valuePercent.toStringAsFixed(1)}%',
          ),
        )
        .toList();

    return Scaffold(
      backgroundColor: cs.pageBg,
      appBar: AppBar(title: const Text('HbA1c (Rata-Rata Gula 3 Bulan)')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              children: [
                if (latest != null && latestStatus != null) ...[
                  _LatestSummaryCard(
                    title: '${latest.valuePercent.toStringAsFixed(1)} %',
                    subtitle: formatDateTime(latest.recordedAt),
                    status: latestStatus,
                  ),
                  const SizedBox(height: 14),
                ],
                HealthTrendChart(
                  allPoints: chartPoints,
                  range: _range,
                  onRangeChanged: (r) => setState(() => _range = r),
                  minYFloor: 4.0,
                  maxYCeil: 12.0,
                  primaryLabel: 'HbA1c',
                  unit: '%',
                ),
                const SizedBox(height: 16),
                Text(
                  'Riwayat Pencatatan (${_records.length})',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: cs.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                if (_records.isEmpty)
                  Text(
                    'Belum ada catatan HbA1c.',
                    style: TextStyle(color: cs.textMuted),
                  )
                else
                  for (final r in _records)
                    _SimpleHistoryTile(
                      valueText: '${r.valuePercent.toStringAsFixed(1)} %',
                      dateText: formatDateTime(r.recordedAt),
                      notes: r.notes,
                      status: HealthClassifier.classifyHba1c(r.valuePercent),
                      onEdit: () => _openForm(editing: r),
                      onDelete: () async {
                        if (r.id != null) {
                          await DatabaseHelper.instance.deleteHba1c(r.id!);
                          await _load();
                        }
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
            label: const Text('Catat HbA1c'),
          ),
        ),
      ),
    );
  }
}

class Spo2TempDetailScreen extends StatefulWidget {
  const Spo2TempDetailScreen({super.key});

  @override
  State<Spo2TempDetailScreen> createState() => _Spo2TempDetailScreenState();
}

class _Spo2TempDetailScreenState extends State<Spo2TempDetailScreen> {
  List<Spo2TempRecord> _records = [];
  ChartRange _range = ChartRange.month;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await DatabaseHelper.instance.getSpo2TempRecords();
    if (!mounted) return;
    setState(() {
      _records = rows;
      _loading = false;
    });
  }

  Future<void> _openForm({Spo2TempRecord? editing}) async {
    final spo2Ctrl = TextEditingController(
      text: editing?.spo2Percent?.toStringAsFixed(0) ?? '',
    );
    final tempCtrl = TextEditingController(
      text: editing?.tempCelsius?.toStringAsFixed(1) ?? '',
    );
    final notesCtrl = TextEditingController(text: editing?.notes ?? '');
    DateTime recordedAt = editing?.recordedAt ?? DateTime.now();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cs.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              editing == null ? 'Catat SpO2 & Suhu Tubuh' : 'Edit SpO2 & Suhu',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: ctx.cs.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Boleh mengisi salah satu atau keduanya.',
              style: TextStyle(fontSize: 12.5, color: ctx.cs.textSecondary),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: spo2Ctrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'SpO2 (%)',
                      hintText: 'Contoh: 98',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: tempCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Suhu (°C)',
                      hintText: 'Contoh: 36.6',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: notesCtrl,
              decoration: const InputDecoration(labelText: 'Catatan (Opsional)'),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () async {
                final spo2 =
                    double.tryParse(spo2Ctrl.text.trim().replaceAll(',', '.'));
                final temp =
                    double.tryParse(tempCtrl.text.trim().replaceAll(',', '.'));
                if (spo2 == null && temp == null) return;
                final rec = Spo2TempRecord(
                  id: editing?.id,
                  spo2Percent: spo2,
                  tempCelsius: temp,
                  recordedAt: recordedAt,
                  notes: notesCtrl.text.trim().isEmpty
                      ? null
                      : notesCtrl.text.trim(),
                );
                if (editing == null) {
                  await DatabaseHelper.instance.insertSpo2Temp(rec);
                } else {
                  await DatabaseHelper.instance.updateSpo2Temp(rec);
                }
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    spo2Ctrl.dispose();
    tempCtrl.dispose();
    notesCtrl.dispose();
    if (saved == true) await _load();
  }

  String _formatRecord(Spo2TempRecord r) {
    final parts = <String>[];
    if (r.spo2Percent != null) parts.add('SpO2 ${r.spo2Percent!.toStringAsFixed(0)}%');
    if (r.tempCelsius != null) parts.add('${r.tempCelsius!.toStringAsFixed(1)} °C');
    return parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final latest = _records.isNotEmpty ? _records.first : null;
    final latestStatus = latest != null
        ? HealthClassifier.classifySpo2Temp(latest.spo2Percent, latest.tempCelsius)
        : null;
    final spo2Points = _records
        .where((r) => r.spo2Percent != null)
        .map(
          (r) => ChartPoint(
            date: r.recordedAt,
            primaryValue: r.spo2Percent!,
            tooltipText: '${r.spo2Percent!.toStringAsFixed(0)}%',
          ),
        )
        .toList();

    return Scaffold(
      backgroundColor: cs.pageBg,
      appBar: AppBar(title: const Text('SpO2 & Suhu Tubuh')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              children: [
                if (latest != null && latestStatus != null) ...[
                  _LatestSummaryCard(
                    title: _formatRecord(latest),
                    subtitle: formatDateTime(latest.recordedAt),
                    status: latestStatus,
                  ),
                  const SizedBox(height: 14),
                ],
                HealthTrendChart(
                  allPoints: spo2Points,
                  range: _range,
                  onRangeChanged: (r) => setState(() => _range = r),
                  minYFloor: 85,
                  maxYCeil: 100,
                  primaryLabel: 'SpO2',
                  unit: '%',
                ),
                const SizedBox(height: 16),
                Text(
                  'Riwayat Pencatatan (${_records.length})',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: cs.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                if (_records.isEmpty)
                  Text(
                    'Belum ada catatan SpO2 atau suhu tubuh.',
                    style: TextStyle(color: cs.textMuted),
                  )
                else
                  for (final r in _records)
                    _SimpleHistoryTile(
                      valueText: _formatRecord(r),
                      dateText: formatDateTime(r.recordedAt),
                      notes: r.notes,
                      status: HealthClassifier.classifySpo2Temp(
                        r.spo2Percent,
                        r.tempCelsius,
                      ),
                      onEdit: () => _openForm(editing: r),
                      onDelete: () async {
                        if (r.id != null) {
                          await DatabaseHelper.instance.deleteSpo2Temp(r.id!);
                          await _load();
                        }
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
            label: const Text('Catat SpO2 / Suhu'),
          ),
        ),
      ),
    );
  }
}

class SleepDetailScreen extends StatefulWidget {
  const SleepDetailScreen({super.key});

  @override
  State<SleepDetailScreen> createState() => _SleepDetailScreenState();
}

class _SleepDetailScreenState extends State<SleepDetailScreen> {
  List<SleepRecord> _records = [];
  ChartRange _range = ChartRange.month;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await DatabaseHelper.instance.getSleepRecords();
    if (!mounted) return;
    setState(() {
      _records = rows;
      _loading = false;
    });
  }

  Future<void> _openForm({SleepRecord? editing}) async {
    final hoursCtrl = TextEditingController(
      text: editing != null ? (editing.durationMinutes ~/ 60).toString() : '7',
    );
    final minsCtrl = TextEditingController(
      text: editing != null ? (editing.durationMinutes % 60).toString() : '30',
    );
    final notesCtrl = TextEditingController(text: editing?.notes ?? '');
    int quality = editing?.quality ?? 3;
    DateTime recordedAt = editing?.recordedAt ?? DateTime.now();

    const qualityLabels = {
      1: 'Kurang',
      2: 'Cukup',
      3: 'Baik',
      4: 'Sangat Baik',
    };

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cs.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                editing == null ? 'Catat Durasi Tidur' : 'Edit Durasi Tidur',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: ctx.cs.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: hoursCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Jam'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: minsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Menit'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: quality,
                decoration: const InputDecoration(labelText: 'Kualitas Tidur'),
                items: qualityLabels.entries
                    .map(
                      (e) => DropdownMenuItem(value: e.key, child: Text(e.value)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => quality = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Catatan (Opsional)'),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () async {
                  final h = int.tryParse(hoursCtrl.text.trim()) ?? 0;
                  final m = int.tryParse(minsCtrl.text.trim()) ?? 0;
                  final totalMins = h * 60 + m;
                  if (totalMins <= 0 || totalMins > 1440) return;
                  final rec = SleepRecord(
                    id: editing?.id,
                    durationMinutes: totalMins,
                    quality: quality,
                    recordedAt: recordedAt,
                    notes: notesCtrl.text.trim().isEmpty
                        ? null
                        : notesCtrl.text.trim(),
                  );
                  if (editing == null) {
                    await DatabaseHelper.instance.insertSleep(rec);
                  } else {
                    await DatabaseHelper.instance.updateSleep(rec);
                  }
                  if (ctx.mounted) Navigator.pop(ctx, true);
                },
                child: const Text('Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
    hoursCtrl.dispose();
    minsCtrl.dispose();
    notesCtrl.dispose();
    if (saved == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final latest = _records.isNotEmpty ? _records.first : null;
    final latestStatus =
        latest != null ? HealthClassifier.classifySleep(latest.durationMinutes) : null;
    final points = _records
        .map(
          (r) => ChartPoint(
            date: r.recordedAt,
            primaryValue: r.durationHours,
            tooltipText: r.formattedDuration,
          ),
        )
        .toList();

    return Scaffold(
      backgroundColor: cs.pageBg,
      appBar: AppBar(title: const Text('Durasi & Pola Tidur')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              children: [
                if (latest != null && latestStatus != null) ...[
                  _LatestSummaryCard(
                    title: latest.formattedDuration,
                    subtitle: formatDateTime(latest.recordedAt),
                    status: latestStatus,
                  ),
                  const SizedBox(height: 14),
                ],
                HealthTrendChart(
                  allPoints: points,
                  range: _range,
                  onRangeChanged: (r) => setState(() => _range = r),
                  minYFloor: 2,
                  maxYCeil: 12,
                  primaryLabel: 'Tidur',
                  unit: 'jam',
                ),
                const SizedBox(height: 16),
                Text(
                  'Riwayat Pencatatan (${_records.length})',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: cs.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                if (_records.isEmpty)
                  Text(
                    'Belum ada catatan durasi tidur.',
                    style: TextStyle(color: cs.textMuted),
                  )
                else
                  for (final r in _records)
                    _SimpleHistoryTile(
                      valueText: r.formattedDuration,
                      dateText: formatDateTime(r.recordedAt),
                      notes: r.notes,
                      status: HealthClassifier.classifySleep(r.durationMinutes),
                      onEdit: () => _openForm(editing: r),
                      onDelete: () async {
                        if (r.id != null) {
                          await DatabaseHelper.instance.deleteSleep(r.id!);
                          await _load();
                        }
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
            label: const Text('Catat Tidur'),
          ),
        ),
      ),
    );
  }
}

class WaistDetailScreen extends StatefulWidget {
  final Gender gender;

  const WaistDetailScreen({super.key, this.gender = Gender.male});

  @override
  State<WaistDetailScreen> createState() => _WaistDetailScreenState();
}

class _WaistDetailScreenState extends State<WaistDetailScreen> {
  List<WaistRecord> _records = [];
  late Gender _gender;
  ChartRange _range = ChartRange.year;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _gender = widget.gender;
    _load();
  }

  Future<void> _load() async {
    final rows = await DatabaseHelper.instance.getWaistRecords();
    final profile = await DatabaseHelper.instance.getProfile();
    if (!mounted) return;
    setState(() {
      _records = rows;
      _gender = profile.gender;
      _loading = false;
    });
  }

  Future<void> _openForm({WaistRecord? editing}) async {
    final cmCtrl = TextEditingController(
      text: editing != null ? editing.circumferenceCm.toStringAsFixed(1) : '',
    );
    final notesCtrl = TextEditingController(text: editing?.notes ?? '');
    DateTime recordedAt = editing?.recordedAt ?? DateTime.now();

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cs.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              editing == null ? 'Catat Lingkar Perut' : 'Edit Lingkar Perut',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: ctx.cs.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: cmCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Lingkar Perut (cm)',
                hintText: 'Contoh: 84.5',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: notesCtrl,
              decoration: const InputDecoration(labelText: 'Catatan (Opsional)'),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () async {
                final v =
                    double.tryParse(cmCtrl.text.trim().replaceAll(',', '.'));
                if (v == null || v < 30 || v > 220) return;
                final rec = WaistRecord(
                  id: editing?.id,
                  circumferenceCm: v,
                  recordedAt: recordedAt,
                  notes: notesCtrl.text.trim().isEmpty
                      ? null
                      : notesCtrl.text.trim(),
                );
                if (editing == null) {
                  await DatabaseHelper.instance.insertWaist(rec);
                } else {
                  await DatabaseHelper.instance.updateWaist(rec);
                }
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
    cmCtrl.dispose();
    notesCtrl.dispose();
    if (saved == true) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final latest = _records.isNotEmpty ? _records.first : null;
    final latestStatus = latest != null
        ? HealthClassifier.classifyWaist(latest.circumferenceCm, _gender)
        : null;
    final points = _records
        .map(
          (r) => ChartPoint(
            date: r.recordedAt,
            primaryValue: r.circumferenceCm,
            tooltipText: '${r.circumferenceCm.toStringAsFixed(1)} cm',
          ),
        )
        .toList();

    return Scaffold(
      backgroundColor: cs.pageBg,
      appBar: AppBar(title: const Text('Lingkar Perut (Kemenkes RI)')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
              children: [
                if (latest != null && latestStatus != null) ...[
                  _LatestSummaryCard(
                    title: '${latest.circumferenceCm.toStringAsFixed(1)} cm',
                    subtitle: formatDateTime(latest.recordedAt),
                    status: latestStatus,
                  ),
                  const SizedBox(height: 14),
                ],
                HealthTrendChart(
                  allPoints: points,
                  range: _range,
                  onRangeChanged: (r) => setState(() => _range = r),
                  minYFloor: 55,
                  maxYCeil: 130,
                  primaryLabel: 'Lingkar Perut',
                  unit: 'cm',
                ),
                const SizedBox(height: 16),
                Text(
                  'Riwayat Pencatatan (${_records.length})',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: cs.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                if (_records.isEmpty)
                  Text(
                    'Belum ada catatan lingkar perut.',
                    style: TextStyle(color: cs.textMuted),
                  )
                else
                  for (final r in _records)
                    _SimpleHistoryTile(
                      valueText: '${r.circumferenceCm.toStringAsFixed(1)} cm',
                      dateText: formatDateTime(r.recordedAt),
                      notes: r.notes,
                      status: HealthClassifier.classifyWaist(
                        r.circumferenceCm,
                        _gender,
                      ),
                      onEdit: () => _openForm(editing: r),
                      onDelete: () async {
                        if (r.id != null) {
                          await DatabaseHelper.instance.deleteWaist(r.id!);
                          await _load();
                        }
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
            label: const Text('Catat Lingkar Perut'),
          ),
        ),
      ),
    );
  }
}

class _LatestSummaryCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final HealthStatusResult status;

  const _LatestSummaryCard({
    required this.title,
    required this.subtitle,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final fg = cs.statusFg(status.color);
    final bg = cs.statusBg(fg, status.bgColor);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.border, width: cs.borderWidth),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: cs.textPrimary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  status.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(fontSize: 12, color: cs.textMuted),
          ),
          const SizedBox(height: 10),
          StatusRangeBar.fourZones(position: status.position),
          const SizedBox(height: 8),
          Text(
            status.summary,
            style: TextStyle(fontSize: 12.5, color: cs.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _SimpleHistoryTile extends StatelessWidget {
  final String valueText;
  final String dateText;
  final String? notes;
  final HealthStatusResult status;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _SimpleHistoryTile({
    required this.valueText,
    required this.dateText,
    required this.notes,
    required this.status,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final fg = cs.statusFg(status.color);
    final bg = cs.statusBg(fg, status.bgColor);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: cs.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.border, width: cs.borderWidth),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      valueText,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: cs.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        status.label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: fg,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  dateText,
                  style: TextStyle(fontSize: 12, color: cs.textMuted),
                ),
                if (notes != null && notes!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    notes!,
                    style: TextStyle(fontSize: 12, color: cs.textSecondary),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit',
            onPressed: onEdit,
            icon: Icon(Icons.edit_outlined, size: 19, color: cs.primary),
          ),
          IconButton(
            tooltip: 'Hapus',
            onPressed: onDelete,
            icon: Icon(
              Icons.delete_outline_rounded,
              size: 19,
              color: cs.statusFg(AppColors.highRed),
            ),
          ),
        ],
      ),
    );
  }
}
