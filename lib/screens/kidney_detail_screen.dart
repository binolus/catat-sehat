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
  late Gender _gender;
  late KidneyStandard _standard;
  ChartRange _range = ChartRange.year;
  int _chartTab = 0; // 0 = Ureum, 1 = Kreatinin
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  HistoryStatusFilter _statusFilter = HistoryStatusFilter.all;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _gender = widget.gender;
    _standard = widget.initialStandard;
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final rows = await DatabaseHelper.instance.getKidneyRecords();
    final profile = await DatabaseHelper.instance.getProfile();
    if (!mounted) return;
    setState(() {
      _records = rows;
      _gender = profile.gender;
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

  String _summaryFor(KidneyStandard std) {
    final (uMin, uMax) = HealthClassifier.ureumNormalBand(std);
    final (cMin, cMax) = HealthClassifier.creatinineNormalBand(_gender, std);
    return 'Ureum ${_fmtBandNum(uMin)}–${_fmtBandNum(uMax)} • Kreatinin ${_fmtBandNum(cMin)}–${_fmtBandNum(cMax)} mg/dL';
  }

  Future<void> _openStandardPicker() async {
    await showStandardPickerSheet<KidneyStandard>(
      context,
      title: 'Pilih Standar Rujukan Ureum & Kreatinin',
      subtitle:
          'Sesuaikan dengan lembar hasil lab tempat Anda periksa (${_gender.label}).',
      options: KidneyStandard.values,
      selected: _standard,
      labelOf: (s) => s.label,
      summaryOf: _summaryFor,
      onSelected: _changeStandard,
    );
  }

  void _showInfo() {
    final (uMin, uMax) = HealthClassifier.ureumNormalBand(_standard);
    final (crMin, crMax) =
        HealthClassifier.creatinineNormalBand(_gender, _standard);
    final uRisk = uMax + 20.0;
    final crRisk = crMax + 0.5;
    showThresholdInfoSheet(
      context,
      title: 'Klasifikasi Ureum & Kreatinin (${_gender.label})',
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

  Future<bool> _openForm({KidneyRecord? editing}) async {
    final ureumCtrl = TextEditingController(
      text: editing?.ureum != null ? _fmtUreum(editing!.ureum) : '',
    );
    final crCtrl = TextEditingController(
      text: editing?.creatinine != null ? _fmtCreatinine(editing!.creatinine) : '',
    );
    final notesCtrl = TextEditingController(text: editing?.notes ?? '');
    final formKey = GlobalKey<FormState>();
    DateTime selected = editing?.recordedAt ?? DateTime.now();
    String? pairError;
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
                          ? 'Tambah Ureum & Kreatinin'
                          : 'Edit Ureum & Kreatinin',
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
                            controller: ureumCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Ureum',
                              suffixText: 'mg/dL',
                              hintText: '28',
                            ),
                            validator: (v) {
                              final t = (v ?? '').trim();
                              if (t.isEmpty) return null;
                              final d = double.tryParse(t.replaceAll(',', '.'));
                              if (d == null || d < 1 || d > 400) {
                                return '1 – 400';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: crCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'Kreatinin',
                              suffixText: 'mg/dL',
                              hintText: '0.9',
                            ),
                            validator: (v) {
                              final t = (v ?? '').trim();
                              if (t.isEmpty) return null;
                              final d = double.tryParse(t.replaceAll(',', '.'));
                              if (d == null || d < 0.1 || d > 30) {
                                return '0,1 – 30';
                              }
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
                        style: TextStyle(
                          fontSize: 12.5,
                          color: pcs.statusFg(AppColors.highRed),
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
                    const SizedBox(height: 10),
                    QuickNoteChips(
                      controller: notesCtrl,
                      tags: QuickNoteChips.labTags,
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        final uTxt = ureumCtrl.text.trim();
                        final cTxt = crCtrl.text.trim();
                        if (uTxt.isEmpty && cTxt.isEmpty) {
                          setModalState(() =>
                              pairError = 'Isi minimal Ureum atau Kreatinin.');
                          return;
                        }
                        final rec = KidneyRecord(
                          id: editing?.id,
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
                        );
                        if (editing == null) {
                          await DatabaseHelper.instance.insertKidney(rec);
                        } else {
                          await DatabaseHelper.instance.updateKidney(rec);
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

  Future<void> _openDetail(KidneyRecord r) async {
    final st = HealthClassifier.classifyKidney(
        r.ureum, r.creatinine, _gender, _standard);
    final uSt = r.ureum != null
        ? HealthClassifier.classifyUreum(r.ureum!, _standard)
        : null;
    final crSt = r.creatinine != null
        ? HealthClassifier.classifyCreatinine(r.creatinine!, _gender, _standard)
        : null;

    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RecordDetailScreen(
          metricTitle: 'Fungsi Ginjal (Ureum & Kreatinin)',
          recordedAt: r.recordedAt,
          fields: [
            if (r.ureum != null)
              RecordDetailField(
                label: 'Ureum (${uSt?.label ?? ''})',
                value: _fmtUreum(r.ureum),
                unit: 'mg/dL',
                valueColor: uSt?.color,
              ),
            if (r.creatinine != null)
              RecordDetailField(
                label: 'Kreatinin (${crSt?.label ?? ''})',
                value: _fmtCreatinine(r.creatinine),
                unit: 'mg/dL',
                valueColor: crSt?.color,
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

  Future<void> _delete(KidneyRecord rec) async {
    if (rec.id == null) return;
    await DatabaseHelper.instance.deleteKidney(rec.id!);
    await _load();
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
    final cs = context.cs;
    final latest = _records.isNotEmpty ? _records.first : null;
    final status = latest != null
        ? HealthClassifier.classifyKidney(
            latest.ureum, latest.creatinine, _gender, _standard)
        : null;
    final (uMin, uMax) = HealthClassifier.ureumNormalBand(_standard);
    final (crMin, crMax) =
        HealthClassifier.creatinineNormalBand(_gender, _standard);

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

    final filteredRecords = _records.where((r) {
      final st = HealthClassifier.classifyKidney(
          r.ureum, r.creatinine, _gender, _standard);
      return matchesHistoryFilter(
        query: _searchQuery,
        statusFilter: _statusFilter,
        status: st,
        recordedAt: r.recordedAt,
        notes: r.notes,
        extraSearchText:
            'ureum ${_fmtUreum(r.ureum)} kreatinin ${_fmtCreatinine(r.creatinine)}',
      );
    }).toList();

    return Scaffold(
      backgroundColor: cs.pageBg,
      appBar: AppBar(
        title: const Text('Ureum & Kreatinin'),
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
                  label: 'Standar Rujukan Lab',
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
                                        latest.creatinine!, _gender, _standard)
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
                      color: cs.surfaceAlt,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: cs.border, width: cs.borderWidth),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.health_and_safety_outlined,
                            size: 38, color: cs.primary),
                        const SizedBox(height: 10),
                        Text(
                          'Belum ada catatan Ureum & Kreatinin',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: cs.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Catat hasil lab fungsi ginjal (Ureum & Kreatinin).',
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
                    valueDecimals: 1,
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
                    valueDecimals: 2,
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
                      final st = HealthClassifier.classifyKidney(
                          r.ureum, r.creatinine, _gender, _standard);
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
                                        'Ureum ${_fmtUreum(r.ureum)}  •  Kreatinin ${_fmtCreatinine(r.creatinine)} mg/dL',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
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
    final cs = context.cs;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.surfaceAlt,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.border, width: cs.borderWidth),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: cs.textSecondary,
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
                  color: status != null ? cs.statusFg(status!.color) : cs.textPrimary,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: TextStyle(
                  fontSize: 12,
                  color: cs.textSecondary,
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
    final cs = context.cs;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: active ? cs.primary : cs.border,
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
              color: active ? cs.primary : cs.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
