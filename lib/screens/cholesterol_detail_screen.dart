import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../domain/health_classifier.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/trend_chart.dart';

class CholesterolDetailScreen extends StatefulWidget {
  final Gender gender;
  final CholesterolStandard initialStandard;

  const CholesterolDetailScreen({
    super.key,
    this.gender = Gender.male,
    this.initialStandard = CholesterolStandard.kemenkesAtp3,
  });

  @override
  State<CholesterolDetailScreen> createState() => _CholesterolDetailScreenState();
}

class _CholesterolDetailScreenState extends State<CholesterolDetailScreen> {
  List<CholesterolRecord> _records = [];
  late Gender _gender;
  late CholesterolStandard _standard;
  ChartRange _range = ChartRange.year;
  int _chartTab = 0; // 0: Total, 1: LDL, 2: HDL, 3: Trigliserida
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
    final rows = await DatabaseHelper.instance.getCholesterolRecords();
    final profile = await DatabaseHelper.instance.getProfile();
    if (!mounted) return;
    setState(() {
      _records = rows;
      _gender = profile.gender;
      _standard = profile.cholesterolStandard;
      _loading = false;
    });
  }

  Future<void> _changeStandard(CholesterolStandard next) async {
    final profile = await DatabaseHelper.instance.getProfile();
    await DatabaseHelper.instance
        .saveProfile(profile.copyWith(cholesterolStandard: next));
    if (!mounted) return;
    setState(() => _standard = next);
  }

  String _summaryFor(CholesterolStandard std) {
    return switch (std) {
      CholesterolStandard.kemenkesAtp3 =>
        'Total <200 • LDL <130 (Opt <100) • HDL ≥40/50 • TG <150',
      CholesterolStandard.whoEsc =>
        'Total <190 • LDL <116 • HDL ≥40/45 • TG <150 mg/dL',
    };
  }

  Future<void> _openStandardPicker() async {
    await showStandardPickerSheet<CholesterolStandard>(
      context,
      title: 'Pilih Pedoman Profil Lipid',
      subtitle: 'WHO & ESC memakai batas Total (<190) dan LDL (<116) lebih ketat.',
      options: CholesterolStandard.values,
      selected: _standard,
      labelOf: (s) => s.label,
      summaryOf: _summaryFor,
      onSelected: _changeStandard,
    );
  }

  void _showInfo() {
    final totalLimit = _standard == CholesterolStandard.whoEsc ? 190 : 200;
    final ldlBorder = _standard == CholesterolStandard.whoEsc ? 116 : 130;
    final hdlMin = HealthClassifier.hdlNormalMin(_gender, _standard).toInt();
    showThresholdInfoSheet(
      context,
      title: 'Klasifikasi Profil Lipid (${_gender.label})',
      source: _standard.citation,
      rows: [
        ('Kolesterol Total Normal', '< $totalLimit mg/dL', AppColors.normalGreen),
        ('Kolesterol Total Tinggi', '≥ 240 mg/dL', AppColors.highRed),
        ('LDL Optimal / Normal', '< 100 / < $ldlBorder mg/dL', AppColors.normalGreen),
        ('LDL Tinggi', '≥ 160 mg/dL', AppColors.highRed),
        ('HDL Cukup / Protektif', '≥ $hdlMin / ≥ 60 mg/dL', AppColors.normalGreen),
        ('Trigliserida Normal', '< 150 mg/dL', AppColors.normalGreen),
        ('Trigliserida Tinggi', '≥ 200 mg/dL', AppColors.highRed),
      ],
      actionLabel: 'Ganti Pedoman Profil Lipid',
      onActionTap: _openStandardPicker,
    );
  }

  double? _parseOptional(String text) {
    final clean = text.trim().replaceAll(',', '.');
    if (clean.isEmpty) return null;
    return double.tryParse(clean);
  }

  Future<bool> _openForm({CholesterolRecord? editing}) async {
    final totalCtrl = TextEditingController(
      text: editing != null ? '${editing.totalMgDl.round()}' : '',
    );
    final ldlCtrl = TextEditingController(
      text: editing?.ldlMgDl != null ? '${editing!.ldlMgDl!.round()}' : '',
    );
    final hdlCtrl = TextEditingController(
      text: editing?.hdlMgDl != null ? '${editing!.hdlMgDl!.round()}' : '',
    );
    final tgCtrl = TextEditingController(
      text: editing?.triglyceridesMgDl != null
          ? '${editing!.triglyceridesMgDl!.round()}'
          : '',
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
                          ? 'Tambah Kolesterol & Profil Lipid'
                          : 'Edit Kolesterol & Profil Lipid',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: pcs.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Wajib isi Kolesterol Total. LDL, HDL & Trigliserida opsional (kosongkan jika cek stik jari).',
                      style: TextStyle(fontSize: 12.2, color: pcs.textSecondary),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: totalCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Kolesterol Total *',
                        suffixText: 'mg/dL',
                        hintText: '185',
                      ),
                      validator: (v) {
                        final d = double.tryParse((v ?? '').replaceAll(',', '.'));
                        if (d == null || d < 50 || d > 600) {
                          return '50 – 600 mg/dL';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Profil Lipid Lengkap (Opsional — Hasil Lab)',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: pcs.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: ldlCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'LDL',
                              suffixText: 'mg/dL',
                              hintText: '110',
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return null;
                              final d =
                                  double.tryParse(v.trim().replaceAll(',', '.'));
                              if (d == null || d < 20 || d > 400) {
                                return '20 – 400';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: hdlCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'HDL',
                              suffixText: 'mg/dL',
                              hintText: '52',
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return null;
                              final d =
                                  double.tryParse(v.trim().replaceAll(',', '.'));
                              if (d == null || d < 10 || d > 150) {
                                return '10 – 150';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: tgCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Trigliserida',
                        suffixText: 'mg/dL',
                        hintText: '130',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return null;
                        final d = double.tryParse(v.trim().replaceAll(',', '.'));
                        if (d == null || d < 20 || d > 1500) {
                          return '20 – 1500 mg/dL';
                        }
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
                        hintText: 'Mis. Hasil lab puasa 12 jam',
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
                        final rec = CholesterolRecord(
                          id: editing?.id,
                          totalMgDl:
                              double.parse(totalCtrl.text.replaceAll(',', '.')),
                          ldlMgDl: _parseOptional(ldlCtrl.text),
                          hdlMgDl: _parseOptional(hdlCtrl.text),
                          triglyceridesMgDl: _parseOptional(tgCtrl.text),
                          recordedAt: selected,
                          notes: notesCtrl.text.trim().isEmpty
                              ? null
                              : notesCtrl.text.trim(),
                        );
                        if (editing == null) {
                          await DatabaseHelper.instance.insertCholesterol(rec);
                        } else {
                          await DatabaseHelper.instance.updateCholesterol(rec);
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

  Future<void> _openDetail(CholesterolRecord r) async {
    final st = HealthClassifier.classifyLipidProfile(r, _gender, _standard);
    final totalSt = HealthClassifier.classifyCholesterol(r.totalMgDl, _standard);
    final ldlSt = r.ldlMgDl != null
        ? HealthClassifier.classifyLdl(r.ldlMgDl!, _standard)
        : null;
    final hdlSt = r.hdlMgDl != null
        ? HealthClassifier.classifyHdl(r.hdlMgDl!, _gender, _standard)
        : null;
    final tgSt = r.triglyceridesMgDl != null
        ? HealthClassifier.classifyTriglycerides(r.triglyceridesMgDl!)
        : null;

    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RecordDetailScreen(
          metricTitle: 'Kolesterol & Profil Lipid',
          recordedAt: r.recordedAt,
          fields: [
            RecordDetailField(
              label: 'Kolesterol Total (${totalSt.label})',
              value: '${r.totalMgDl.round()}',
              unit: 'mg/dL',
              valueColor: totalSt.color,
            ),
            if (r.ldlMgDl != null)
              RecordDetailField(
                label: 'LDL (${ldlSt?.label ?? ''})',
                value: '${r.ldlMgDl!.round()}',
                unit: 'mg/dL',
                valueColor: ldlSt?.color,
              ),
            if (r.hdlMgDl != null)
              RecordDetailField(
                label: 'HDL (${hdlSt?.label ?? ''})',
                value: '${r.hdlMgDl!.round()}',
                unit: 'mg/dL',
                valueColor: hdlSt?.color,
              ),
            if (r.triglyceridesMgDl != null)
              RecordDetailField(
                label: 'Trigliserida (${tgSt?.label ?? ''})',
                value: '${r.triglyceridesMgDl!.round()}',
                unit: 'mg/dL',
                valueColor: tgSt?.color,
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

  Future<void> _delete(CholesterolRecord rec) async {
    if (rec.id == null) return;
    await DatabaseHelper.instance.deleteCholesterol(rec.id!);
    await _load();
  }

  Widget _lipidSubTile({
    required AppPalette cs,
    required String label,
    required double? value,
    required HealthStatusResult? status,
  }) {
    final valColor = status != null ? cs.statusFg(status.color) : cs.textMuted;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: cs.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: cs.border, width: cs.borderWidth),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11.2,
                fontWeight: FontWeight.w600,
                color: cs.textSecondary,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value != null ? '${value.round()}' : '–',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: valColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              status?.label ?? 'Belum diisi',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.8,
                fontWeight: FontWeight.w700,
                color: valColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatLipidLine(CholesterolRecord r) {
    final parts = <String>[];
    if (r.ldlMgDl != null) parts.add('LDL ${r.ldlMgDl!.round()}');
    if (r.hdlMgDl != null) parts.add('HDL ${r.hdlMgDl!.round()}');
    if (r.triglyceridesMgDl != null) {
      parts.add('TG ${r.triglyceridesMgDl!.round()}');
    }
    return '${parts.join(' • ')} mg/dL';
  }

  Widget _buildChartSection(AppPalette cs) {
    const tabs = ['Total', 'LDL', 'HDL', 'Trigliserida'];
    final cholNormMax = HealthClassifier.cholesterolNormalMax(_standard);
    final ldlNormMax = HealthClassifier.ldlNormalMax(_standard);
    final hdlNormMin = HealthClassifier.hdlNormalMin(_gender, _standard);

    final List<ChartPoint> points;
    final double normMin;
    final double normMax;
    final double minFloor;
    final double maxCeil;
    final String primaryLabel;

    switch (_chartTab) {
      case 1:
        points = _records
            .where((r) => r.ldlMgDl != null)
            .map((r) => ChartPoint(
                  date: r.recordedAt,
                  primaryValue: r.ldlMgDl!,
                  tooltipText: 'LDL ${r.ldlMgDl!.round()} mg/dL',
                ))
            .toList();
        normMin = 40;
        normMax = ldlNormMax;
        minFloor = 40;
        maxCeil = 210;
        primaryLabel = 'LDL';
      case 2:
        points = _records
            .where((r) => r.hdlMgDl != null)
            .map((r) => ChartPoint(
                  date: r.recordedAt,
                  primaryValue: r.hdlMgDl!,
                  tooltipText: 'HDL ${r.hdlMgDl!.round()} mg/dL',
                ))
            .toList();
        normMin = hdlNormMin;
        normMax = 90;
        minFloor = 20;
        maxCeil = 100;
        primaryLabel = 'HDL';
      case 3:
        points = _records
            .where((r) => r.triglyceridesMgDl != null)
            .map((r) => ChartPoint(
                  date: r.recordedAt,
                  primaryValue: r.triglyceridesMgDl!,
                  tooltipText: 'TG ${r.triglyceridesMgDl!.round()} mg/dL',
                ))
            .toList();
        normMin = 40;
        normMax = 149;
        minFloor = 40;
        maxCeil = 300;
        primaryLabel = 'Trigliserida';
      default:
        points = _records
            .map((r) => ChartPoint(
                  date: r.recordedAt,
                  primaryValue: r.totalMgDl,
                  tooltipText: 'Total ${r.totalMgDl.round()} mg/dL',
                ))
            .toList();
        normMin = 100;
        normMax = cholNormMax;
        minFloor = 90;
        maxCeil = 280;
        primaryLabel = 'Kolesterol Total';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tren Profil Lipid',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: cs.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: cs.segmentTrack,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: List.generate(tabs.length, (i) {
              final active = _chartTab == i;
              return Expanded(
                child: InkWell(
                  onTap: () => setState(() => _chartTab = i),
                  borderRadius: BorderRadius.circular(9),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: active ? cs.cardBg : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                      boxShadow: active && !cs.isDark
                          ? const [
                              BoxShadow(
                                color: Color(0x14000000),
                                blurRadius: 4,
                                offset: Offset(0, 1),
                              )
                            ]
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      tabs[i],
                      style: TextStyle(
                        fontSize: 12.2,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                        color: active ? cs.primary : cs.textSecondary,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 10),
        HealthTrendChart(
          allPoints: points,
          range: _range,
          onRangeChanged: (r) => setState(() => _range = r),
          normalMin: normMin,
          normalMax: normMax,
          minYFloor: minFloor,
          maxYCeil: maxCeil,
          primaryColor: _chartTab == 2
              ? AppColors.normalGreen
              : _chartTab == 3
                  ? AppColors.teal
                  : AppColors.primary,
          primaryLabel: primaryLabel,
          unit: 'mg/dL',
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final latest = _records.isNotEmpty ? _records.first : null;
    final overallStatus = latest != null
        ? HealthClassifier.classifyLipidProfile(latest, _gender, _standard)
        : null;
    final totalStatus = latest != null
        ? HealthClassifier.classifyCholesterol(latest.totalMgDl, _standard)
        : null;
    final ldlStatus = latest?.ldlMgDl != null
        ? HealthClassifier.classifyLdl(latest!.ldlMgDl!, _standard)
        : null;
    final hdlStatus = latest?.hdlMgDl != null
        ? HealthClassifier.classifyHdl(latest!.hdlMgDl!, _gender, _standard)
        : null;
    final tgStatus = latest?.triglyceridesMgDl != null
        ? HealthClassifier.classifyTriglycerides(latest!.triglyceridesMgDl!)
        : null;

    final filteredRecords = _records.where((r) {
      final st = HealthClassifier.classifyLipidProfile(r, _gender, _standard);
      return matchesHistoryFilter(
        query: _searchQuery,
        statusFilter: _statusFilter,
        status: st,
        recordedAt: r.recordedAt,
        notes: r.notes,
        extraSearchText:
            '${r.totalMgDl.round()} ${r.ldlMgDl?.round() ?? ''} ${r.hdlMgDl?.round() ?? ''} ${r.triglyceridesMgDl?.round() ?? ''}',
      );
    }).toList();

    return Scaffold(
      backgroundColor: cs.pageBg,
      appBar: AppBar(
        title: const Text('Kolesterol & Profil Lipid'),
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
                  label: 'Pedoman Profil Lipid',
                  value: _standard.label,
                  onTap: _openStandardPicker,
                ),
                const SizedBox(height: 12),
                if (latest != null && overallStatus != null)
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
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              formatMonthYear(latest.recordedAt),
                              style: TextStyle(
                                fontSize: 13,
                                color: cs.textSecondary,
                              ),
                            ),
                            if (totalStatus != null && latest.hasLipidPanel)
                              StatusPill(status: totalStatus, fontSize: 11),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '${latest.totalMgDl.round()}',
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: cs.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'mg/dL (Total)',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: cs.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        if (latest.hasLipidPanel) ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _lipidSubTile(
                                cs: cs,
                                label: 'LDL',
                                value: latest.ldlMgDl,
                                status: ldlStatus,
                              ),
                              const SizedBox(width: 8),
                              _lipidSubTile(
                                cs: cs,
                                label: 'HDL',
                                value: latest.hdlMgDl,
                                status: hdlStatus,
                              ),
                              const SizedBox(width: 8),
                              _lipidSubTile(
                                cs: cs,
                                label: 'Trigliserida',
                                value: latest.triglyceridesMgDl,
                                status: tgStatus,
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 14),
                        StatusBanner(
                          prefixLabel: latest.hasLipidPanel
                              ? 'Status Profil Lipid Anda'
                              : 'Status Kolesterol Total Anda',
                          status: overallStatus,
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
                        Icon(Icons.science_outlined, size: 38, color: cs.primary),
                        const SizedBox(height: 10),
                        Text(
                          'Belum ada catatan kolesterol',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: cs.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Catat kolesterol total (stik jari) atau profil lipid lengkap (LDL, HDL, Trigliserida).',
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
                _buildChartSection(cs),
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
                      final st = HealthClassifier.classifyLipidProfile(
                          r, _gender, _standard);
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
                                        'Total ${r.totalMgDl.round()} mg/dL',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                          color: cs.textPrimary,
                                        ),
                                      ),
                                      if (r.hasLipidPanel) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          _formatLipidLine(r),
                                          style: TextStyle(
                                            fontSize: 12.2,
                                            fontWeight: FontWeight.w600,
                                            color: cs.primary,
                                          ),
                                        ),
                                      ],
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
