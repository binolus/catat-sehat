import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../domain/health_classifier.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/trend_chart.dart';

class BpDetailScreen extends StatefulWidget {
  final BpStandard initialStandard;

  const BpDetailScreen({
    super.key,
    this.initialStandard = BpStandard.kemenkesEsc,
  });

  @override
  State<BpDetailScreen> createState() => _BpDetailScreenState();
}

class _BpDetailScreenState extends State<BpDetailScreen> {
  List<BloodPressureRecord> _records = [];
  late BpStandard _standard;
  ChartRange _range = ChartRange.year;
  int _chartTab = 0; // 0 = Tekanan Darah, 1 = Detak Jantung
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _standard = widget.initialStandard;
    _load();
  }

  Future<void> _load() async {
    final rows = await DatabaseHelper.instance.getBloodPressureRecords();
    final profile = await DatabaseHelper.instance.getProfile();
    if (!mounted) return;
    setState(() {
      _records = rows;
      _standard = profile.bpStandard;
      _loading = false;
    });
  }

  Future<void> _changeStandard(BpStandard next) async {
    final profile = await DatabaseHelper.instance.getProfile();
    await DatabaseHelper.instance.saveProfile(profile.copyWith(bpStandard: next));
    if (!mounted) return;
    setState(() => _standard = next);
  }

  String _summaryFor(BpStandard std) {
    return switch (std) {
      BpStandard.kemenkesEsc => 'Optimal <120/80 • Normal 120–129/80–84 • HT ≥140/90',
      BpStandard.accAha => 'Normal <120/80 • Meningkat 120–129/<80 • HT1 ≥130/80',
      BpStandard.jnc7 => 'Normal <120/80 • Prehipertensi 120–139/80–89 • HT ≥140/90',
    };
  }

  Future<void> _openStandardPicker() async {
    await showStandardPickerSheet<BpStandard>(
      context,
      title: 'Pilih Pedoman Tekanan Darah',
      subtitle: 'ACC/AHA 2017 memakai ambang hipertensi lebih ketat (≥ 130/80 mmHg).',
      options: BpStandard.values,
      selected: _standard,
      labelOf: (s) => s.label,
      summaryOf: _summaryFor,
      onSelected: _changeStandard,
    );
  }

  void _showInfo() {
    final rows = switch (_standard) {
      BpStandard.kemenkesEsc => const [
          ('Rendah (Hipotensi)', '< 90 / < 60 mmHg', AppColors.lowYellow),
          ('Optimal', '< 120 / < 80 mmHg', AppColors.normalGreen),
          ('Normal', '120–129 / 80–84 mmHg', AppColors.normalGreen),
          ('Normal Berisiko', '130–139 / 85–89 mmHg', AppColors.riskOrange),
          ('Hipertensi', '≥ 140 / ≥ 90 mmHg', AppColors.highRed),
          ('Detak Jantung Normal', '60 – 100 bpm', AppColors.heartRed),
        ],
      BpStandard.accAha => const [
          ('Rendah (Hipotensi)', '< 90 / < 60 mmHg', AppColors.lowYellow),
          ('Normal', '< 120 & < 80 mmHg', AppColors.normalGreen),
          ('Meningkat (Elevated)', '120–129 & < 80 mmHg', AppColors.riskOrange),
          ('Hipertensi Tahap 1', '130–139 atau 80–89 mmHg', AppColors.highRed),
          ('Hipertensi Tahap 2', '≥ 140 atau ≥ 90 mmHg', AppColors.highRed),
          ('Detak Jantung Normal', '60 – 100 bpm', AppColors.heartRed),
        ],
      BpStandard.jnc7 => const [
          ('Rendah (Hipotensi)', '< 90 / < 60 mmHg', AppColors.lowYellow),
          ('Normal', '< 120 & < 80 mmHg', AppColors.normalGreen),
          ('Prehipertensi', '120–139 atau 80–89 mmHg', AppColors.riskOrange),
          ('Hipertensi', '≥ 140 atau ≥ 90 mmHg', AppColors.highRed),
          ('Detak Jantung Normal', '60 – 100 bpm', AppColors.heartRed),
        ],
    };
    showThresholdInfoSheet(
      context,
      title: 'Klasifikasi Tekanan Darah & Nadi',
      source: _standard.citation,
      rows: rows,
      actionLabel: 'Ganti Pedoman Tekanan Darah',
      onActionTap: _openStandardPicker,
    );
  }

  Future<void> _openAddForm() async {
    final sysCtrl = TextEditingController();
    final diaCtrl = TextEditingController();
    final hrCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    DateTime selected = DateTime.now();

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
                  const Text(
                    'Tambah Tekanan Darah & Detak Jantung',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: sysCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Sistolik (Atas)',
                            suffixText: 'mmHg',
                            hintText: '120',
                          ),
                          validator: (v) {
                            final n = int.tryParse((v ?? '').trim());
                            if (n == null || n < 50 || n > 280) return '50 – 280';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: diaCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Diastolik (Bawah)',
                            suffixText: 'mmHg',
                            hintText: '80',
                          ),
                          validator: (v) {
                            final n = int.tryParse((v ?? '').trim());
                            if (n == null || n < 30 || n > 180) return '30 – 180';
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: hrCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Detak Jantung / Nadi',
                      suffixText: 'bpm',
                      hintText: '72',
                      prefixIcon: Icon(
                        Icons.favorite_rounded,
                        color: AppColors.heartRed,
                        size: 20,
                      ),
                    ),
                    validator: (v) {
                      final trimmed = (v ?? '').trim();
                      if (trimmed.isEmpty) return null; // boleh dikosongkan
                      final n = int.tryParse(trimmed);
                      if (n == null || n < 30 || n > 230) return '30 – 230 bpm';
                      return null;
                    },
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
                      hintText: 'Mis. Lengan kiri, duduk tenang 5 menit',
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      final hrText = hrCtrl.text.trim();
                      await DatabaseHelper.instance.insertBloodPressure(
                        BloodPressureRecord(
                          systolic: int.parse(sysCtrl.text.trim()),
                          diastolic: int.parse(diaCtrl.text.trim()),
                          heartRate: hrText.isEmpty ? null : int.parse(hrText),
                          recordedAt: selected,
                          notes: notesCtrl.text.trim().isEmpty ? null : notesCtrl.text.trim(),
                        ),
                      );
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    },
                    child: const Text('Simpan Data'),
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

  Future<void> _delete(BloodPressureRecord rec) async {
    if (rec.id == null) return;
    await DatabaseHelper.instance.deleteBloodPressure(rec.id!);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final latest = _records.isNotEmpty ? _records.first : null;
    final status = latest != null
        ? HealthClassifier.classifyBloodPressure(
            latest.systolic, latest.diastolic, _standard)
        : null;
    final hrStatus = latest?.heartRate != null
        ? HealthClassifier.classifyHeartRate(latest!.heartRate!)
        : null;
    final bpNormMax = HealthClassifier.bpNormalMaxSystolic(_standard);

    final bpPoints = _records
        .map(
          (r) => ChartPoint(
            date: r.recordedAt,
            primaryValue: r.systolic.toDouble(),
            secondaryValue: r.diastolic.toDouble(),
            tooltipText: r.heartRate != null
                ? '${r.systolic}/${r.diastolic} mmHg  •  ♥ ${r.heartRate} bpm'
                : '${r.systolic}/${r.diastolic} mmHg',
          ),
        )
        .toList();

    final hrPoints = _records
        .where((r) => r.heartRate != null)
        .map(
          (r) => ChartPoint(
            date: r.recordedAt,
            primaryValue: r.heartRate!.toDouble(),
            tooltipText: '♥ ${r.heartRate} bpm  (${r.systolic}/${r.diastolic} mmHg)',
          ),
        )
        .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Tekanan Darah'),
        actions: [
          IconButton(
            tooltip: 'Tambah Pencatatan',
            onPressed: _openAddForm,
            icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.primary),
          ),
          IconButton(
            tooltip: 'Info Ambang Nilai',
            onPressed: _showInfo,
            icon: const Icon(Icons.info_outline_rounded, color: AppColors.primary),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
              children: [
                StandardSelectorBar(
                  label: 'Pedoman Tekanan Darah',
                  value: _standard.label,
                  onTap: _openStandardPicker,
                ),
                const SizedBox(height: 12),
                if (latest != null && status != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              formatMonthYear(latest.recordedAt),
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            if (latest.heartRate != null && hrStatus != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF1F2),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.favorite_rounded,
                                      size: 14,
                                      color: AppColors.heartRed,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      '${latest.heartRate} bpm',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.heartRed,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '${latest.systolic} / ${latest.diastolic}',
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'mmHg',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        if (hrStatus != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Detak Jantung: ${latest.heartRate} bpm (${hrStatus.label})',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: hrStatus.color,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        StatusBanner(
                          prefixLabel: 'Status Tekanan Darah Anda',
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
                      color: const Color(0xFFF6F9FD),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.favorite_border_rounded,
                            size: 40, color: AppColors.primary),
                        const SizedBox(height: 10),
                        const Text(
                          'Belum ada catatan tekanan darah',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Catat sistolik, diastolik, dan detak jantung (bpm).',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: _openAddForm,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Tambah Pencatatan'),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 18),
                // Sub-tabs: Tekanan Darah | Detak Jantung
                Row(
                  children: [
                    _SubTab(
                      label: 'Tekanan Darah',
                      active: _chartTab == 0,
                      onTap: () => setState(() => _chartTab = 0),
                    ),
                    _SubTab(
                      label: 'Detak Jantung',
                      active: _chartTab == 1,
                      onTap: () => setState(() => _chartTab = 1),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_chartTab == 0)
                  HealthTrendChart(
                    allPoints: bpPoints,
                    range: _range,
                    onRangeChanged: (r) => setState(() => _range = r),
                    normalMin: 60,
                    normalMax: bpNormMax,
                    minYFloor: 50,
                    maxYCeil: 170,
                    primaryColor: AppColors.primary,
                    secondaryColor: AppColors.teal,
                    primaryLabel: 'Sistolik',
                    secondaryLabel: 'Diastolik',
                    unit: 'mmHg',
                  )
                else
                  HealthTrendChart(
                    allPoints: hrPoints,
                    range: _range,
                    onRangeChanged: (r) => setState(() => _range = r),
                    normalMin: 60,
                    normalMax: 100,
                    minYFloor: 45,
                    maxYCeil: 125,
                    primaryColor: AppColors.heartRed,
                    primaryLabel: 'Detak Jantung',
                    unit: 'bpm',
                  ),
                const SizedBox(height: 24),
                const Text(
                  'Riwayat Pencatatan',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                if (_records.isEmpty)
                  const Text(
                    'Belum ada riwayat.',
                    style: TextStyle(color: AppColors.textMuted),
                  )
                else
                  ..._records.map((r) {
                    final st = HealthClassifier.classifyBloodPressure(
                        r.systolic, r.diastolic, _standard);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9FBFD),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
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
                                      '${r.systolic}/${r.diastolic} mmHg',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                    if (r.heartRate != null) ...[
                                      const SizedBox(width: 10),
                                      const Icon(
                                        Icons.favorite_rounded,
                                        size: 13,
                                        color: AppColors.heartRed,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        '${r.heartRate} bpm',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                          color: AppColors.heartRed,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  formatDateTime(r.recordedAt),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                if (r.notes != null && r.notes!.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    r.notes!,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          StatusPill(status: st, fontSize: 11.5),
                          IconButton(
                            onPressed: () => _delete(r),
                            icon: const Icon(Icons.delete_outline_rounded,
                                size: 20, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
          child: FilledButton(
            onPressed: _openAddForm,
            child: const Text('Tambah Data Baru'),
          ),
        ),
      ),
    );
  }
}

class _SubTab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SubTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? AppColors.primary : AppColors.border,
                width: active ? 2.5 : 1,
              ),
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              color: active ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
