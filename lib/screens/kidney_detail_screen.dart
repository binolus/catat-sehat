import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../domain/health_classifier.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/trend_chart.dart';

class KidneyDetailScreen extends StatefulWidget {
  final Gender gender;
  final KidneyStandard initialStandard;

  const KidneyDetailScreen({
    super.key,
    required this.gender,
    this.initialStandard = KidneyStandard.kemenkesRs,
  });

  @override
  State<KidneyDetailScreen> createState() => _KidneyDetailScreenState();
}

class _KidneyDetailScreenState extends State<KidneyDetailScreen> {
  List<KidneyRecord> _records = [];
  late KidneyStandard _standard;
  ChartRange _range = ChartRange.year;
  int _chartTab = 0; // 0 = Ureum, 1 = Kreatinin
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _standard = widget.initialStandard;
    _load();
  }

  Future<void> _load() async {
    final rows = await DatabaseHelper.instance.getKidneyRecords();
    final profile = await DatabaseHelper.instance.getProfile();
    if (!mounted) return;
    setState(() {
      _records = rows;
      _standard = profile.kidneyStandard;
      _loading = false;
    });
  }

  Future<void> _changeStandard(KidneyStandard next) async {
    final profile = await DatabaseHelper.instance.getProfile();
    await DatabaseHelper.instance.saveProfile(
      profile.copyWith(kidneyStandard: next),
    );
    if (!mounted) return;
    setState(() => _standard = next);
  }

  String _fmtBandNum(double v) {
    if (v == v.roundToDouble()) return v.round().toString();
    return v.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');
  }

  Future<void> _openStandardPicker() async {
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
              const Text(
                'Pilih Standar Rujukan Ureum & Kreatinin',
                style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Sesuaikan dengan lembar hasil lab tempat Anda periksa (${widget.gender.label}).',
                style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              ...KidneyStandard.values.map((std) {
                final selected = std == _standard;
                final (uMin, uMax) = HealthClassifier.ureumNormalBand(std);
                final (cMin, cMax) =
                    HealthClassifier.creatinineNormalBand(widget.gender, std);
                final rangeLabel =
                    'Ureum ${_fmtBandNum(uMin)}–${_fmtBandNum(uMax)} • Kreatinin ${_fmtBandNum(cMin)}–${_fmtBandNum(cMax)} mg/dL';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: InkWell(
                    onTap: () async {
                      await _changeStandard(std);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primary.withValues(alpha: 0.08)
                            : const Color(0xFFF8FAFD),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected ? AppColors.primary : AppColors.border,
                          width: selected ? 1.6 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            selected
                                ? Icons.radio_button_checked_rounded
                                : Icons.radio_button_off_rounded,
                            color: selected ? AppColors.primary : AppColors.textMuted,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  std.label,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: selected
                                        ? AppColors.primary
                                        : AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  rangeLabel,
                                  style: const TextStyle(
                                    fontSize: 12.5,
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

  void _showInfo() {
    final (uMin, uMax) = HealthClassifier.ureumNormalBand(_standard);
    final (crMin, crMax) =
        HealthClassifier.creatinineNormalBand(widget.gender, _standard);
    final uRisk = uMax + 20.0;
    final crRisk = crMax + 0.5;
    showThresholdInfoSheet(
      context,
      title: 'Klasifikasi Ureum & Kreatinin (${widget.gender.label})',
      source: _standard.citation,
      rows: [
        (
          'Ureum Normal',
          '${_fmtBandNum(uMin)} – ${_fmtBandNum(uMax)} mg/dL',
          AppColors.normalGreen,
        ),
        (
          'Ureum Meningkat Ringan (visual)',
          '> ${_fmtBandNum(uMax)} – ${_fmtBandNum(uRisk)} mg/dL',
          AppColors.riskOrange,
        ),
        (
          'Ureum Tinggi (visual)',
          '> ${_fmtBandNum(uRisk)} mg/dL',
          AppColors.highRed,
        ),
        (
          'Kreatinin Normal',
          '${_fmtBandNum(crMin)} – ${_fmtBandNum(crMax)} mg/dL',
          AppColors.normalGreen,
        ),
        (
          'Kreatinin Meningkat Ringan (visual)',
          '> ${_fmtBandNum(crMax)} – ${_fmtBandNum(crRisk)} mg/dL',
          AppColors.riskOrange,
        ),
        (
          'Kreatinin Tinggi (visual)',
          '> ${_fmtBandNum(crRisk)} mg/dL',
          AppColors.highRed,
        ),
      ],
      actionLabel: 'Ganti Standar Rujukan Lab',
      onActionTap: _openStandardPicker,
      footerNote:
          'Nilai rujukan tiap lab dapat berbeda sesuai metode (Jaffé vs Enzimatik). Sesuaikan standar di atas dengan lembar hasil lab Anda.',
    );
  }

  Future<void> _openAddForm() async {
    final ureumCtrl = TextEditingController();
    final crCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    DateTime selected = DateTime.now();
    String? pairError;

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
                    'Tambah Ureum & Kreatinin',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: ureumCtrl,
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Ureum',
                            suffixText: 'mg/dL',
                            hintText: '28',
                          ),
                          validator: (v) {
                            final t = (v ?? '').trim();
                            if (t.isEmpty) return null;
                            final d = double.tryParse(t.replaceAll(',', '.'));
                            if (d == null || d < 1 || d > 400) return '1 – 400';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: crCtrl,
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Kreatinin',
                            suffixText: 'mg/dL',
                            hintText: '0.9',
                          ),
                          validator: (v) {
                            final t = (v ?? '').trim();
                            if (t.isEmpty) return null;
                            final d = double.tryParse(t.replaceAll(',', '.'));
                            if (d == null || d < 0.1 || d > 30) return '0,1 – 30';
                            return null;
                          },
                        ),
                      ),
                    ],
                  ),
                  if (pairError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      pairError!,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.highRed,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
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
                      hintText: 'Mis. Hasil lab fungsi ginjal',
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      final uTxt = ureumCtrl.text.trim();
                      final cTxt = crCtrl.text.trim();
                      if (uTxt.isEmpty && cTxt.isEmpty) {
                        setModalState(
                            () => pairError = 'Isi minimal Ureum atau Kreatinin.');
                        return;
                      }
                      await DatabaseHelper.instance.insertKidney(
                        KidneyRecord(
                          ureum: uTxt.isEmpty
                              ? null
                              : double.parse(uTxt.replaceAll(',', '.')),
                          creatinine: cTxt.isEmpty
                              ? null
                              : double.parse(cTxt.replaceAll(',', '.')),
                          recordedAt: selected,
                          notes: notesCtrl.text.trim().isEmpty
                              ? null
                              : notesCtrl.text.trim(),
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

  Future<void> _delete(KidneyRecord rec) async {
    if (rec.id == null) return;
    await DatabaseHelper.instance.deleteKidney(rec.id!);
    _load();
  }

  String _fmtUreum(double? v) {
    if (v == null) return '-';
    return v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);
  }

  String _fmtCreatinine(double? v) {
    if (v == null) return '-';
    return v.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '');
  }

  @override
  Widget build(BuildContext context) {
    final latest = _records.isNotEmpty ? _records.first : null;
    final status = latest != null
        ? HealthClassifier.classifyKidney(
            latest.ureum, latest.creatinine, widget.gender, _standard)
        : null;
    final (uMin, uMax) = HealthClassifier.ureumNormalBand(_standard);
    final (crMin, crMax) =
        HealthClassifier.creatinineNormalBand(widget.gender, _standard);

    final ureumPoints = _records
        .where((r) => r.ureum != null)
        .map(
          (r) => ChartPoint(
            date: r.recordedAt,
            primaryValue: r.ureum!,
            tooltipText: 'Ureum ${_fmtUreum(r.ureum)} mg/dL',
          ),
        )
        .toList();

    final crPoints = _records
        .where((r) => r.creatinine != null)
        .map(
          (r) => ChartPoint(
            date: r.recordedAt,
            primaryValue: r.creatinine!,
            tooltipText: 'Kreatinin ${_fmtCreatinine(r.creatinine)} mg/dL',
          ),
        )
        .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Ureum & Kreatinin'),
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
                // Switchable Lab Standard Bar
                InkWell(
                  onTap: _openStandardPicker,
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
                        const Icon(Icons.tune_rounded,
                            size: 18, color: AppColors.primary),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Standar Rujukan Lab',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                _standard.label,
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
                        Text(
                          formatMonthYear(latest.recordedAt),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: _KidneyValueBox(
                                label: 'Ureum',
                                value: _fmtUreum(latest.ureum),
                                unit: 'mg/dL',
                                status: latest.ureum != null
                                    ? HealthClassifier.classifyUreum(
                                        latest.ureum!, _standard)
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _KidneyValueBox(
                                label: 'Kreatinin',
                                value: _fmtCreatinine(latest.creatinine),
                                unit: 'mg/dL',
                                status: latest.creatinine != null
                                    ? HealthClassifier.classifyCreatinine(
                                        latest.creatinine!,
                                        widget.gender,
                                        _standard)
                                    : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        StatusBanner(
                          prefixLabel: 'Status Fungsi Ginjal Anda',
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
                        const Icon(Icons.health_and_safety_outlined,
                            size: 38, color: AppColors.primary),
                        const SizedBox(height: 10),
                        const Text(
                          'Belum ada catatan Ureum & Kreatinin',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Catat hasil lab fungsi ginjal (Ureum & Kreatinin).',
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
                Row(
                  children: [
                    _SubTab(
                      label: 'Ureum',
                      active: _chartTab == 0,
                      onTap: () => setState(() => _chartTab = 0),
                    ),
                    _SubTab(
                      label: 'Kreatinin',
                      active: _chartTab == 1,
                      onTap: () => setState(() => _chartTab = 1),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_chartTab == 0)
                  HealthTrendChart(
                    allPoints: ureumPoints,
                    range: _range,
                    onRangeChanged: (r) => setState(() => _range = r),
                    normalMin: uMin,
                    normalMax: uMax,
                    minYFloor: 5,
                    maxYCeil: 80,
                    primaryColor: AppColors.primary,
                    primaryLabel: 'Ureum',
                    unit: 'mg/dL',
                  )
                else
                  HealthTrendChart(
                    allPoints: crPoints,
                    range: _range,
                    onRangeChanged: (r) => setState(() => _range = r),
                    normalMin: crMin,
                    normalMax: crMax,
                    minYFloor: 0.2,
                    maxYCeil: 2.5,
                    primaryColor: AppColors.teal,
                    primaryLabel: 'Kreatinin',
                    unit: 'mg/dL',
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
                    final st = HealthClassifier.classifyKidney(
                        r.ureum, r.creatinine, widget.gender, _standard);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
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
                                Text(
                                  'Ureum ${_fmtUreum(r.ureum)}  •  Kreatinin ${_fmtCreatinine(r.creatinine)} mg/dL',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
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

class _KidneyValueBox extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final HealthStatusResult? status;

  const _KidneyValueBox({
    required this.label,
    required this.value,
    required this.unit,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF6F9FD),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: status?.color ?? AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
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
