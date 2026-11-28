import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../domain/health_classifier.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/trend_chart.dart';

class LiverDetailScreen extends StatefulWidget {
  final Gender gender;
  final LiverStandard initialStandard;

  const LiverDetailScreen({
    super.key,
    required this.gender,
    this.initialStandard = LiverStandard.ifccDiasys,
  });

  @override
  State<LiverDetailScreen> createState() => _LiverDetailScreenState();
}

class _LiverDetailScreenState extends State<LiverDetailScreen> {
  List<LiverRecord> _records = [];
  late LiverStandard _standard;
  ChartRange _range = ChartRange.year;
  int _chartTab = 0; // 0 = Gabungan, 1 = SGOT, 2 = SGPT
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _standard = widget.initialStandard;
    _load();
  }

  Future<void> _load() async {
    final rows = await DatabaseHelper.instance.getLiverRecords();
    final profile = await DatabaseHelper.instance.getProfile();
    if (!mounted) return;
    setState(() {
      _records = rows;
      _standard = profile.liverStandard;
      _loading = false;
    });
  }

  Future<void> _changeStandard(LiverStandard next) async {
    final profile = await DatabaseHelper.instance.getProfile();
    await DatabaseHelper.instance.saveProfile(
      profile.copyWith(liverStandard: next),
    );
    if (!mounted) return;
    setState(() => _standard = next);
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
                'Pilih Standar Rujukan SGOT & SGPT',
                style: TextStyle(fontSize: 17.5, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                'Sesuaikan dengan lembar hasil lab tempat Anda periksa (${widget.gender.label}).',
                style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              ...LiverStandard.values.map((std) {
                final selected = std == _standard;
                final sgotM = HealthClassifier.sgotNormalMax(widget.gender, std).round();
                final sgptM = HealthClassifier.sgptNormalMax(widget.gender, std).round();
                final rangeLabel = std == LiverStandard.kemenkes2011
                    ? 'SGOT 5–$sgotM U/L • SGPT 5–$sgptM U/L (umum)'
                    : 'SGOT ≤ $sgotM U/L • SGPT ≤ $sgptM U/L';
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
    final maxSgot = HealthClassifier.sgotNormalMax(widget.gender, _standard).round();
    final maxSgpt = HealthClassifier.sgptNormalMax(widget.gender, _standard).round();
    final normalSgotText = _standard == LiverStandard.kemenkes2011
        ? '5 – $maxSgot U/L'
        : '≤ $maxSgot U/L';
    final normalSgptText = _standard == LiverStandard.kemenkes2011
        ? '5 – $maxSgpt U/L'
        : '≤ $maxSgpt U/L';
    showThresholdInfoSheet(
      context,
      title: 'Klasifikasi SGOT & SGPT (${widget.gender.label})',
      source: _standard.citation,
      rows: [
        ('SGOT (AST) Normal', normalSgotText, AppColors.normalGreen),
        ('SGPT (ALT) Normal', normalSgptText, AppColors.normalGreen),
        ('Meningkat Ringan (penanda visual)', '1 – 2× batas atas normal', AppColors.riskOrange),
        ('Tinggi (penanda visual)', '> 2× batas atas normal', AppColors.highRed),
      ],
      actionLabel: 'Ganti Standar Rujukan Lab',
      onActionTap: _openStandardPicker,
      footerNote:
          'Nilai rujukan tiap lab dapat berbeda sesuai reagen/alat. Sesuaikan standar di atas dengan lembar hasil lab Anda.',
    );
  }

  Future<void> _openAddForm() async {
    final sgotCtrl = TextEditingController();
    final sgptCtrl = TextEditingController();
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
                    'Tambah SGOT & SGPT',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: sgotCtrl,
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'SGOT (AST)',
                            suffixText: 'U/L',
                            hintText: '24',
                          ),
                          validator: (v) {
                            final t = (v ?? '').trim();
                            if (t.isEmpty) return null;
                            final d = double.tryParse(t.replaceAll(',', '.'));
                            if (d == null || d < 1 || d > 5000) return '1 – 5000';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: sgptCtrl,
                          keyboardType:
                              const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'SGPT (ALT)',
                            suffixText: 'U/L',
                            hintText: '28',
                          ),
                          validator: (v) {
                            final t = (v ?? '').trim();
                            if (t.isEmpty) return null;
                            final d = double.tryParse(t.replaceAll(',', '.'));
                            if (d == null || d < 1 || d > 5000) return '1 – 5000';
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
                      hintText: 'Mis. Hasil lab medical check-up',
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      final sgotTxt = sgotCtrl.text.trim();
                      final sgptTxt = sgptCtrl.text.trim();
                      if (sgotTxt.isEmpty && sgptTxt.isEmpty) {
                        setModalState(() => pairError = 'Isi minimal SGOT atau SGPT.');
                        return;
                      }
                      await DatabaseHelper.instance.insertLiver(
                        LiverRecord(
                          sgot: sgotTxt.isEmpty
                              ? null
                              : double.parse(sgotTxt.replaceAll(',', '.')),
                          sgpt: sgptTxt.isEmpty
                              ? null
                              : double.parse(sgptTxt.replaceAll(',', '.')),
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

  Future<void> _delete(LiverRecord rec) async {
    if (rec.id == null) return;
    await DatabaseHelper.instance.deleteLiver(rec.id!);
    _load();
  }

  String _fmtVal(double? v) {
    if (v == null) return '-';
    return v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final latest = _records.isNotEmpty ? _records.first : null;
    final status = latest != null
        ? HealthClassifier.classifyLiver(
            latest.sgot, latest.sgpt, widget.gender, _standard)
        : null;
    final maxSgot = HealthClassifier.sgotNormalMax(widget.gender, _standard);
    final maxSgpt = HealthClassifier.sgptNormalMax(widget.gender, _standard);

    final combinedPoints = _records
        .where((r) => r.sgot != null || r.sgpt != null)
        .map(
          (r) => ChartPoint(
            date: r.recordedAt,
            primaryValue: r.sgot ?? r.sgpt!,
            secondaryValue: r.sgot != null ? r.sgpt : null,
            tooltipText: 'SGOT ${_fmtVal(r.sgot)}  •  SGPT ${_fmtVal(r.sgpt)} U/L',
          ),
        )
        .toList();

    final sgotPoints = _records
        .where((r) => r.sgot != null)
        .map(
          (r) => ChartPoint(
            date: r.recordedAt,
            primaryValue: r.sgot!,
            tooltipText: 'SGOT ${_fmtVal(r.sgot)} U/L',
          ),
        )
        .toList();

    final sgptPoints = _records
        .where((r) => r.sgpt != null)
        .map(
          (r) => ChartPoint(
            date: r.recordedAt,
            primaryValue: r.sgpt!,
            tooltipText: 'SGPT ${_fmtVal(r.sgpt)} U/L',
          ),
        )
        .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('SGOT & SGPT'),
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
                              child: _ValueBox(
                                label: 'SGOT (AST)',
                                value: _fmtVal(latest.sgot),
                                unit: 'U/L',
                                status: latest.sgot != null
                                    ? HealthClassifier.classifySgot(
                                        latest.sgot!, widget.gender, _standard)
                                    : null,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _ValueBox(
                                label: 'SGPT (ALT)',
                                value: _fmtVal(latest.sgpt),
                                unit: 'U/L',
                                status: latest.sgpt != null
                                    ? HealthClassifier.classifySgpt(
                                        latest.sgpt!, widget.gender, _standard)
                                    : null,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        StatusBanner(
                          prefixLabel: 'Status Fungsi Hati Anda',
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
                        const Icon(Icons.medical_information_outlined,
                            size: 38, color: AppColors.primary),
                        const SizedBox(height: 10),
                        const Text(
                          'Belum ada catatan SGOT & SGPT',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Catat hasil lab enzim hati (SGOT/AST & SGPT/ALT).',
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
                      label: 'Gabungan',
                      active: _chartTab == 0,
                      onTap: () => setState(() => _chartTab = 0),
                    ),
                    _SubTab(
                      label: 'SGOT',
                      active: _chartTab == 1,
                      onTap: () => setState(() => _chartTab = 1),
                    ),
                    _SubTab(
                      label: 'SGPT',
                      active: _chartTab == 2,
                      onTap: () => setState(() => _chartTab = 2),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_chartTab == 0)
                  HealthTrendChart(
                    allPoints: combinedPoints,
                    range: _range,
                    onRangeChanged: (r) => setState(() => _range = r),
                    normalMin: 0,
                    normalMax: maxSgpt,
                    minYFloor: 0,
                    maxYCeil: 90,
                    primaryColor: AppColors.primary,
                    secondaryColor: AppColors.teal,
                    primaryLabel: 'SGOT',
                    secondaryLabel: 'SGPT',
                    unit: 'U/L',
                  )
                else if (_chartTab == 1)
                  HealthTrendChart(
                    allPoints: sgotPoints,
                    range: _range,
                    onRangeChanged: (r) => setState(() => _range = r),
                    normalMin: 0,
                    normalMax: maxSgot,
                    minYFloor: 0,
                    maxYCeil: 90,
                    primaryColor: AppColors.primary,
                    primaryLabel: 'SGOT',
                    unit: 'U/L',
                  )
                else
                  HealthTrendChart(
                    allPoints: sgptPoints,
                    range: _range,
                    onRangeChanged: (r) => setState(() => _range = r),
                    normalMin: 0,
                    normalMax: maxSgpt,
                    minYFloor: 0,
                    maxYCeil: 90,
                    primaryColor: AppColors.teal,
                    primaryLabel: 'SGPT',
                    unit: 'U/L',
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
                    final st = HealthClassifier.classifyLiver(
                        r.sgot, r.sgpt, widget.gender, _standard);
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
                                  'SGOT ${_fmtVal(r.sgot)}  •  SGPT ${_fmtVal(r.sgpt)} U/L',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14.5,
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

class _ValueBox extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final HealthStatusResult? status;

  const _ValueBox({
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
