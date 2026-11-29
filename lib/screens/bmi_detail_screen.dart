import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../domain/health_classifier.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import '../widgets/bmi_gauge.dart';
import '../widgets/common_widgets.dart';
import '../widgets/trend_chart.dart';

class BmiDetailScreen extends StatefulWidget {
  final BmiStandard initialStandard;

  const BmiDetailScreen({
    super.key,
    this.initialStandard = BmiStandard.kemenkes,
  });

  @override
  State<BmiDetailScreen> createState() => _BmiDetailScreenState();
}

class _BmiDetailScreenState extends State<BmiDetailScreen> {
  List<BmiRecord> _records = [];
  late BmiStandard _standard;
  ChartRange _range = ChartRange.year;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  HistoryStatusFilter _statusFilter = HistoryStatusFilter.all;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _standard = widget.initialStandard;
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final rows = await DatabaseHelper.instance.getBmiRecords();
    final profile = await DatabaseHelper.instance.getProfile();
    if (!mounted) return;
    setState(() {
      _records = rows;
      _standard = profile.bmiStandard;
      _loading = false;
    });
  }

  Future<void> _changeStandard(BmiStandard next) async {
    final profile = await DatabaseHelper.instance.getProfile();
    await DatabaseHelper.instance.saveProfile(profile.copyWith(bmiStandard: next));
    if (!mounted) return;
    setState(() => _standard = next);
  }

  String _summaryFor(BmiStandard std) {
    return switch (std) {
      BmiStandard.kemenkes => 'Normal 18,5–25,0 • Gemuk 25,1–27,0 • Obesitas > 27,0',
      BmiStandard.whoAsia => 'Normal 18,5–22,9 • Gemuk 23,0–24,9 • Obesitas ≥ 25,0',
      BmiStandard.whoGlobal => 'Normal 18,5–24,9 • Gemuk 25,0–29,9 • Obesitas ≥ 30,0',
    };
  }

  Future<void> _openStandardPicker() async {
    await showStandardPickerSheet<BmiStandard>(
      context,
      title: 'Pilih Standar Rujukan IMT',
      subtitle: 'Pilih klasifikasi IMT sesuai acuan yang ingin Anda gunakan.',
      options: BmiStandard.values,
      selected: _standard,
      labelOf: (s) => s.label,
      summaryOf: _summaryFor,
      onSelected: _changeStandard,
    );
  }

  void _showInfo() {
    final rows = switch (_standard) {
      BmiStandard.kemenkes => const [
          ('Kurus', '< 18,5 kg/m²', AppColors.lowYellow),
          ('Normal', '18,5 – 25,0 kg/m²', AppColors.normalGreen),
          ('Gemuk', '25,1 – 27,0 kg/m²', AppColors.riskOrange),
          ('Obesitas', '> 27,0 kg/m²', AppColors.highRed),
        ],
      BmiStandard.whoAsia => const [
          ('Kurus', '< 18,5 kg/m²', AppColors.lowYellow),
          ('Normal', '18,5 – 22,9 kg/m²', AppColors.normalGreen),
          ('Gemuk (Berisiko)', '23,0 – 24,9 kg/m²', AppColors.riskOrange),
          ('Obesitas', '≥ 25,0 kg/m²', AppColors.highRed),
        ],
      BmiStandard.whoGlobal => const [
          ('Kurus', '< 18,5 kg/m²', AppColors.lowYellow),
          ('Normal', '18,5 – 24,9 kg/m²', AppColors.normalGreen),
          ('Gemuk', '25,0 – 29,9 kg/m²', AppColors.riskOrange),
          ('Obesitas', '≥ 30,0 kg/m²', AppColors.highRed),
        ],
    };
    showThresholdInfoSheet(
      context,
      title: 'Klasifikasi Indeks Massa Tubuh (IMT)',
      source: _standard.citation,
      rows: rows,
      actionLabel: 'Ganti Standar Rujukan',
      onActionTap: _openStandardPicker,
    );
  }

  Future<bool> _openForm({BmiRecord? editing}) async {
    final weightCtrl = TextEditingController(
      text: editing != null
          ? editing.weightKg.toString()
          : (_records.isNotEmpty ? _records.first.weightKg.toString() : ''),
    );
    final heightCtrl = TextEditingController(
      text: editing != null
          ? editing.heightCm.toString()
          : (_records.isNotEmpty ? _records.first.heightCm.toString() : ''),
    );
    final notesCtrl = TextEditingController(text: editing?.notes ?? '');
    final formKey = GlobalKey<FormState>();
    DateTime selected = editing?.recordedAt ?? DateTime.now();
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
                          ? 'Tambah Tinggi & Berat Badan'
                          : 'Edit Tinggi & Berat Badan',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: pcs.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: weightCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Berat Badan',
                              suffixText: 'kg',
                              hintText: '65.0',
                            ),
                            validator: (v) {
                              final d =
                                  double.tryParse((v ?? '').replaceAll(',', '.'));
                              if (d == null || d < 10 || d > 350) {
                                return '10 – 350 kg';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: heightCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Tinggi Badan',
                              suffixText: 'cm',
                              hintText: '165.0',
                            ),
                            validator: (v) {
                              final d =
                                  double.tryParse((v ?? '').replaceAll(',', '.'));
                              if (d == null || d < 50 || d > 250) {
                                return '50 – 250 cm';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    DateTimePickerRow(
                      selected: selected,
                      onChanged: (dt) => setModalState(() => selected = dt),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: notesCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Catatan (opsional)',
                        hintText: 'Mis. Timbang pagi sebelum sarapan',
                      ),
                    ),
                    const SizedBox(height: 10),
                    QuickNoteChips(
                      controller: notesCtrl,
                      tags: QuickNoteChips.bmiTags,
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        final w = double.parse(weightCtrl.text.replaceAll(',', '.'));
                        final h = double.parse(heightCtrl.text.replaceAll(',', '.'));
                        final rec = BmiRecord(
                          id: editing?.id,
                          weightKg: w,
                          heightCm: h,
                          recordedAt: selected,
                          notes: notesCtrl.text.trim().isEmpty
                              ? null
                              : notesCtrl.text.trim(),
                        );
                        if (editing == null) {
                          await DatabaseHelper.instance.insertBmi(rec);
                        } else {
                          await DatabaseHelper.instance.updateBmi(rec);
                        }
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      },
                      child: Text(
                        editing == null ? 'Simpan Data' : 'Simpan Perubahan',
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

    if (saved == true) {
      await _load();
      return true;
    }
    return false;
  }

  Future<void> _openDetail(BmiRecord r) async {
    final st = HealthClassifier.classifyBmi(r.bmi, _standard);
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RecordDetailScreen(
          metricTitle: 'Tinggi dan Berat Badan (IMT)',
          recordedAt: r.recordedAt,
          fields: [
            RecordDetailField(
              label: 'Berat Badan',
              value: r.weightKg.toStringAsFixed(1),
              unit: 'kg',
            ),
            RecordDetailField(
              label: 'Tinggi Badan',
              value: r.heightCm.toStringAsFixed(1),
              unit: 'cm',
            ),
            RecordDetailField(
              label: 'Indeks Massa Tubuh (IMT)',
              value: r.bmi.toStringAsFixed(1),
              unit: 'kg/m²',
              valueColor: st.color,
            ),
          ],
          status: st,
          standardLabel: _standard.label,
          notes: r.notes,
          onEdit: () => _openForm(editing: r),
          onDelete: () => _delete(r),
        ),
      ),
    );
    if (changed == true) _load();
  }

  Future<void> _delete(BmiRecord rec) async {
    if (rec.id == null) return;
    await DatabaseHelper.instance.deleteBmi(rec.id!);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final latest = _records.isNotEmpty ? _records.first : null;
    final status =
        latest != null ? HealthClassifier.classifyBmi(latest.bmi, _standard) : null;
    final (normMin, normMax) = HealthClassifier.bmiNormalBand(_standard);

    final chartPoints = _records
        .map(
          (r) => ChartPoint(
            date: r.recordedAt,
            primaryValue: double.parse(r.bmi.toStringAsFixed(1)),
            tooltipText:
                'IMT ${r.bmi.toStringAsFixed(1)} (${r.weightKg.toStringAsFixed(1)} kg / ${r.heightCm.toStringAsFixed(1)} cm)',
          ),
        )
        .toList();

    final filteredRecords = _records.where((r) {
      final st = HealthClassifier.classifyBmi(r.bmi, _standard);
      return matchesHistoryFilter(
        query: _searchQuery,
        statusFilter: _statusFilter,
        status: st,
        recordedAt: r.recordedAt,
        notes: r.notes,
        extraSearchText:
            '${r.weightKg.toStringAsFixed(1)} ${r.heightCm.toStringAsFixed(1)} ${r.bmi.toStringAsFixed(1)}',
      );
    }).toList();

    return Scaffold(
      backgroundColor: cs.pageBg,
      appBar: AppBar(
        title: const Text('Tinggi dan Berat Badan'),
        actions: [
          IconButton(
            tooltip: 'Tambah Pencatatan',
            onPressed: () => _openForm(),
            icon: Icon(Icons.add_circle_outline_rounded, color: cs.primary),
          ),
          IconButton(
            tooltip: 'Info Ambang Nilai',
            onPressed: _showInfo,
            icon: Icon(Icons.info_outline_rounded, color: cs.primary),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
              children: [
                StandardSelectorBar(
                  label: 'Standar Rujukan IMT',
                  value: _standard.label,
                  onTap: _openStandardPicker,
                ),
                const SizedBox(height: 12),
                if (latest != null && status != null)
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
                        Text(
                          formatMonthYear(latest.recordedAt),
                          style: TextStyle(
                            fontSize: 13,
                            color: cs.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerLeft,
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.baseline,
                                      textBaseline: TextBaseline.alphabetic,
                                      children: [
                                        Text(
                                          latest.weightKg.toStringAsFixed(1),
                                          style: TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.w800,
                                            color: cs.statusFg(status.color),
                                          ),
                                        ),
                                        Text(' kg   ',
                                            style: TextStyle(
                                                fontSize: 13,
                                                color: cs.textSecondary)),
                                        Text(
                                          latest.heightCm.toStringAsFixed(1),
                                          style: TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.w800,
                                            color: cs.statusFg(status.color),
                                          ),
                                        ),
                                        Text(' cm',
                                            style: TextStyle(
                                                fontSize: 13,
                                                color: cs.textSecondary)),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'IMT ${latest.bmi.toStringAsFixed(1)} kg/m²',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: cs.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            BmiGauge(position: status.position, size: 112),
                          ],
                        ),
                        const SizedBox(height: 14),
                        StatusBanner(
                          prefixLabel: 'Status IMT Anda',
                          status: status,
                          onDetailTap: _showInfo,
                        ),
                      ],
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: cs.surfaceAlt,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: cs.border, width: cs.borderWidth),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.monitor_weight_outlined,
                            size: 40, color: cs.primary),
                        const SizedBox(height: 10),
                        Text(
                          'Belum ada catatan tinggi & berat badan',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: cs.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Catat berat dan tinggi badan untuk memantau IMT.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: cs.textSecondary),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: () => _openForm(),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Tambah Pencatatan'),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 22),
                Text(
                  'Tren IMT',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: cs.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                HealthTrendChart(
                  allPoints: chartPoints,
                  range: _range,
                  onRangeChanged: (r) => setState(() => _range = r),
                  normalMin: normMin,
                  normalMax: normMax,
                  minYFloor: 14,
                  maxYCeil: 35,
                  primaryLabel: 'IMT',
                  unit: 'kg/m²',
                  valueDecimals: 1,
                ),
                const SizedBox(height: 24),
                Text(
                  'Riwayat Pencatatan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: cs.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                if (_records.isEmpty)
                  Text(
                    'Belum ada riwayat.',
                    style: TextStyle(color: cs.textMuted),
                  )
                else ...[
                  HistorySearchBar(
                    controller: _searchCtrl,
                    statusFilter: _statusFilter,
                    onQueryChanged: (q) => setState(() => _searchQuery = q),
                    onFilterChanged: (f) => setState(() => _statusFilter = f),
                  ),
                  const SizedBox(height: 10),
                  if (filteredRecords.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Text(
                        'Tidak ada catatan yang cocok dengan pencarian/filter.',
                        style: TextStyle(color: cs.textMuted, fontSize: 13),
                      ),
                    )
                  else
                    ...filteredRecords.map((r) {
                      final st = HealthClassifier.classifyBmi(r.bmi, _standard);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: InkWell(
                          onTap: () => _openDetail(r),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: cs.surfaceAlt,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: cs.border,
                                width: cs.borderWidth,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${r.weightKg.toStringAsFixed(1)} kg • ${r.heightCm.toStringAsFixed(1)} cm  (IMT ${r.bmi.toStringAsFixed(1)})',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: cs.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        formatDateTime(r.recordedAt),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: cs.textSecondary,
                                        ),
                                      ),
                                      if (r.notes != null &&
                                          r.notes!.isNotEmpty) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          r.notes!,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: cs.textMuted,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StatusPill(status: st, fontSize: 11.5),
                                const SizedBox(width: 4),
                                Icon(Icons.chevron_right_rounded,
                                    size: 20, color: cs.textMuted),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                ],
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
          child: FilledButton(
            onPressed: () => _openForm(),
            child: const Text('Tambah Data Baru'),
          ),
        ),
      ),
    );
  }
}
