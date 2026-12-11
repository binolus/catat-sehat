import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../data/ocr_health_parser.dart';
import '../domain/health_classifier.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/trend_chart.dart';
import 'hbpm_screen.dart';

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

  Future<bool> _openForm({BloodPressureRecord? editing}) async {
    final sysCtrl = TextEditingController(
      text: editing != null ? '${editing.systolic}' : '',
    );
    final diaCtrl = TextEditingController(
      text: editing != null ? '${editing.diastolic}' : '',
    );
    final hrCtrl = TextEditingController(
      text: editing?.heartRate != null ? '${editing!.heartRate}' : '',
    );
    final notesCtrl = TextEditingController(text: editing?.notes ?? '');
    final formKey = GlobalKey<FormState>();
    DateTime selected = editing?.recordedAt ?? DateTime.now();
    bool scanningOcr = false;
    String? ocrNotice;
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
                          ? 'Tambah Tekanan Darah & Detak Jantung'
                          : 'Edit Tekanan Darah & Detak Jantung',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: pcs.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: scanningOcr
                          ? null
                          : () async {
                              final src = await showModalBottomSheet<ImageSource>(
                                context: ctx,
                                backgroundColor: pcs.sheetBg,
                                builder: (sCtx) => SafeArea(
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ListTile(
                                        leading: const Icon(Icons.camera_alt_outlined),
                                        title: const Text('Foto Layar Alat Tensi (Kamera)'),
                                        onTap: () => Navigator.pop(sCtx, ImageSource.camera),
                                      ),
                                      ListTile(
                                        leading: const Icon(Icons.photo_library_outlined),
                                        title: const Text('Pilih Foto dari Galeri'),
                                        onTap: () => Navigator.pop(sCtx, ImageSource.gallery),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                              if (src == null) return;
                              final picked = await ImagePicker().pickImage(
                                source: src,
                                imageQuality: 85,
                                maxWidth: 1600,
                              );
                              if (picked == null) return;
                              setModalState(() {
                                scanningOcr = true;
                                ocrNotice = null;
                              });
                              try {
                                final text = await OcrService.recognizeTextFromFile(picked.path);
                                final parsed = OcrHealthParser.parseBloodPressure(text);
                                if (parsed != null) {
                                  sysCtrl.text = '${parsed.systolic}';
                                  diaCtrl.text = '${parsed.diastolic}';
                                  if (parsed.pulse != null) {
                                    hrCtrl.text = '${parsed.pulse}';
                                  }
                                  setModalState(() {
                                    ocrNotice =
                                        'Angka terbaca (${parsed.systolic}/${parsed.diastolic}'
                                        '${parsed.pulse != null ? ', nadi ${parsed.pulse}' : ''}). '
                                        'Periksa kembali sebelum menyimpan.';
                                  });
                                } else {
                                  setModalState(() {
                                    ocrNotice =
                                        'Angka tensi tidak terbaca jelas dari foto. Silakan ketik manual.';
                                  });
                                }
                              } catch (e) {
                                setModalState(() {
                                  ocrNotice = 'Gagal membaca foto: $e';
                                });
                              } finally {
                                setModalState(() => scanningOcr = false);
                              }
                            },
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(42),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: scanningOcr
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.document_scanner_outlined, size: 18),
                      label: Text(
                        scanningOcr
                            ? 'Membaca angka (OCR offline)...'
                            : 'Baca Angka dari Foto (OCR Offline)',
                      ),
                    ),
                    if (ocrNotice != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: pcs.infoBannerBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          ocrNotice!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: pcs.primary,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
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
                              if (n == null || n < 50 || n > 280) {
                                return '50 – 280';
                              }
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
                              if (n == null || n < 30 || n > 180) {
                                return '30 – 180';
                              }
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
                      decoration: InputDecoration(
                        labelText: 'Detak Jantung / Nadi',
                        suffixText: 'bpm',
                        hintText: '72',
                        prefixIcon: Icon(
                          Icons.favorite_rounded,
                          color: pcs.statusFg(AppColors.heartRed),
                          size: 20,
                        ),
                      ),
                      validator: (v) {
                        final trimmed = (v ?? '').trim();
                        if (trimmed.isEmpty) return null;
                        final n = int.tryParse(trimmed);
                        if (n == null || n < 30 || n > 230) {
                          return '30 – 230 bpm';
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
                        hintText: 'Mis. Lengan kiri, duduk tenang 5 menit',
                      ),
                    ),
                    const SizedBox(height: 10),
                    QuickNoteChips(
                      controller: notesCtrl,
                      tags: QuickNoteChips.bpTags,
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        final hrText = hrCtrl.text.trim();
                        final rec = BloodPressureRecord(
                          id: editing?.id,
                          systolic: int.parse(sysCtrl.text.trim()),
                          diastolic: int.parse(diaCtrl.text.trim()),
                          heartRate: hrText.isEmpty ? null : int.parse(hrText),
                          recordedAt: selected,
                          notes: notesCtrl.text.trim().isEmpty
                              ? null
                              : notesCtrl.text.trim(),
                        );
                        if (editing == null) {
                          await DatabaseHelper.instance.insertBloodPressure(rec);
                        } else {
                          await DatabaseHelper.instance.updateBloodPressure(rec);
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

  Future<void> _openDetail(BloodPressureRecord r) async {
    final st = HealthClassifier.classifyBloodPressure(
        r.systolic, r.diastolic, _standard);
    final hrSt = r.heartRate != null
        ? HealthClassifier.classifyHeartRate(r.heartRate!)
        : null;
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RecordDetailScreen(
          metricTitle: 'Tekanan Darah & Detak Jantung',
          recordedAt: r.recordedAt,
          fields: [
            RecordDetailField(
              label: 'Tekanan Darah (Sistolik / Diastolik)',
              value: '${r.systolic} / ${r.diastolic}',
              unit: 'mmHg',
              valueColor: st.color,
            ),
            if (r.heartRate != null)
              RecordDetailField(
                label: 'Detak Jantung (${hrSt?.label ?? ''})',
                value: '${r.heartRate}',
                unit: 'bpm',
                valueColor: AppColors.heartRed,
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

  Future<void> _delete(BloodPressureRecord rec) async {
    if (rec.id == null) return;
    await DatabaseHelper.instance.deleteBloodPressure(rec.id!);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final latest = _records.isNotEmpty ? _records.first : null;
    final status = latest != null
        ? HealthClassifier.classifyBloodPressure(
            latest.systolic, latest.diastolic, _standard)
        : null;
    final hrStatus = latest?.heartRate != null
        ? HealthClassifier.classifyHeartRate(latest!.heartRate!)
        : null;
    final bpNormMax = HealthClassifier.bpNormalMaxSystolic(_standard);
    final heartCol = cs.statusFg(AppColors.heartRed);

    final bpPoints = _records
        .map(
          (r) => ChartPoint(
            date: r.recordedAt,
            primaryValue: r.systolic.toDouble(),
            secondaryValue: r.diastolic.toDouble(),
            extraValue: r.heartRate?.toDouble(),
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

    final filteredRecords = _records.where((r) {
      final st = HealthClassifier.classifyBloodPressure(
          r.systolic, r.diastolic, _standard);
      return matchesHistoryFilter(
        query: _searchQuery,
        statusFilter: _statusFilter,
        status: st,
        recordedAt: r.recordedAt,
        notes: r.notes,
        extraSearchText: '${r.systolic}/${r.diastolic} ${r.heartRate ?? ''}',
      );
    }).toList();

    return Scaffold(
      backgroundColor: cs.pageBg,
      appBar: AppBar(
        title: const Text('Tekanan Darah'),
        actions: [
          IconButton(
            tooltip: 'Mode HBPM & Pengingat',
            onPressed: () async {
              final changed = await Navigator.push<bool>(
                context,
                MaterialPageRoute(
                  builder: (_) => HbpmScreen(bpStandard: _standard),
                ),
              );
              if (changed == true) _load();
            },
            icon: Icon(Icons.timer_outlined, color: cs.primary),
          ),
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
                  label: 'Pedoman Tekanan Darah',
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
                            if (latest.heartRate != null && hrStatus != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: cs.statusBg(
                                      heartCol, const Color(0xFFFFF1F2)),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.favorite_rounded,
                                      size: 14,
                                      color: heartCol,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      '${latest.heartRate} bpm',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: heartCol,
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
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: cs.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'mmHg',
                              style: TextStyle(
                                fontSize: 14,
                                color: cs.textSecondary,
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
                              color: cs.statusFg(hrStatus.color),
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
                      color: cs.surfaceAlt,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: cs.border, width: cs.borderWidth),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.favorite_border_rounded,
                            size: 40, color: cs.primary),
                        const SizedBox(height: 10),
                        Text(
                          'Belum ada catatan tekanan darah',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: cs.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Catat sistolik, diastolik, dan detak jantung (bpm).',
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
                    aggregatedTooltipBuilder: (sys, dia, hr, count) => hr != null
                        ? '${sys.round()}/${dia!.round()} mmHg  •  ♥ ${hr.round()} bpm (Rata-rata ${count}x)'
                        : '${sys.round()}/${dia!.round()} mmHg (Rata-rata ${count}x)',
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
                    aggregatedTooltipBuilder: (hr, _, _, count) =>
                        '♥ ${hr.round()} bpm (Rata-rata ${count}x)',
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
                      final st = HealthClassifier.classifyBloodPressure(
                          r.systolic, r.diastolic, _standard);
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
                                      Wrap(
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        spacing: 10,
                                        children: [
                                          Text(
                                            '${r.systolic}/${r.diastolic} mmHg',
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 15,
                                              color: cs.textPrimary,
                                            ),
                                          ),
                                          if (r.heartRate != null)
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.favorite_rounded,
                                                  size: 13,
                                                  color: heartCol,
                                                ),
                                                const SizedBox(width: 3),
                                                Text(
                                                  '${r.heartRate} bpm',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 13,
                                                    color: heartCol,
                                                  ),
                                                ),
                                              ],
                                            ),
                                        ],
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
