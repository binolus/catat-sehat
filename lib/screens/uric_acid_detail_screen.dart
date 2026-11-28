import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../domain/health_classifier.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/trend_chart.dart';

class UricAcidDetailScreen extends StatefulWidget {
  final Gender gender;
  final UricAcidStandard initialStandard;

  const UricAcidDetailScreen({
    super.key,
    required this.gender,
    this.initialStandard = UricAcidStandard.kemenkesRsup,
  });

  @override
  State<UricAcidDetailScreen> createState() => _UricAcidDetailScreenState();
}

class _UricAcidDetailScreenState extends State<UricAcidDetailScreen> {
  List<UricAcidRecord> _records = [];
  late UricAcidStandard _standard;
  ChartRange _range = ChartRange.year;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _standard = widget.initialStandard;
    _load();
  }

  Future<void> _load() async {
    final rows = await DatabaseHelper.instance.getUricAcidRecords();
    final profile = await DatabaseHelper.instance.getProfile();
    if (!mounted) return;
    setState(() {
      _records = rows;
      _standard = profile.uricAcidStandard;
      _loading = false;
    });
  }

  Future<void> _changeStandard(UricAcidStandard next) async {
    final profile = await DatabaseHelper.instance.getProfile();
    await DatabaseHelper.instance
        .saveProfile(profile.copyWith(uricAcidStandard: next));
    if (!mounted) return;
    setState(() => _standard = next);
  }

  String _summaryFor(UricAcidStandard std) {
    final (minN, maxN) = HealthClassifier.uricAcidNormalBand(widget.gender, std);
    final minS = minN.toStringAsFixed(1).replaceAll('.', ',');
    final maxS = maxN.toStringAsFixed(1).replaceAll('.', ',');
    if (std == UricAcidStandard.iraAcr) {
      return 'Batas jenuh serum dewasa $minS – $maxS mg/dL (umum)';
    }
    return '${widget.gender.label}: Normal $minS – $maxS mg/dL';
  }

  Future<void> _openStandardPicker() async {
    await showStandardPickerSheet<UricAcidStandard>(
      context,
      title: 'Pilih Standar Rujukan Asam Urat',
      subtitle: 'Sesuaikan dengan metode alat/lab Anda (${widget.gender.label}).',
      options: UricAcidStandard.values,
      selected: _standard,
      labelOf: (s) => s.label,
      summaryOf: _summaryFor,
      onSelected: _changeStandard,
    );
  }

  void _showInfo() {
    final (minN, maxN) =
        HealthClassifier.uricAcidNormalBand(widget.gender, _standard);
    final minS = minN.toStringAsFixed(1).replaceAll('.', ',');
    final maxS = maxN.toStringAsFixed(1).replaceAll('.', ',');
    final titleSuffix = _standard == UricAcidStandard.iraAcr
        ? 'Dewasa Umum'
        : widget.gender.label;
    showThresholdInfoSheet(
      context,
      title: 'Klasifikasi Asam Urat ($titleSuffix)',
      source: _standard.citation,
      rows: [
        ('Rendah', '< $minS mg/dL', AppColors.lowYellow),
        ('Normal', '$minS – $maxS mg/dL', AppColors.normalGreen),
        ('Tinggi', '> $maxS mg/dL', AppColors.highRed),
      ],
      actionLabel: 'Ganti Standar Asam Urat',
      onActionTap: _openStandardPicker,
    );
  }

  Future<void> _openAddForm() async {
    final valCtrl = TextEditingController();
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
                    'Tambah Asam Urat',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: valCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Kadar Asam Urat',
                      suffixText: 'mg/dL',
                      hintText: '5.8',
                    ),
                    validator: (v) {
                      final d = double.tryParse((v ?? '').replaceAll(',', '.'));
                      if (d == null || d < 0.5 || d > 25) return '0,5 – 25 mg/dL';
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
                      hintText: 'Mis. Cek mandiri pagi',
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      await DatabaseHelper.instance.insertUricAcid(
                        UricAcidRecord(
                          valueMgDl: double.parse(valCtrl.text.replaceAll(',', '.')),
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

  Future<void> _delete(UricAcidRecord rec) async {
    if (rec.id == null) return;
    await DatabaseHelper.instance.deleteUricAcid(rec.id!);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final latest = _records.isNotEmpty ? _records.first : null;
    final status = latest != null
        ? HealthClassifier.classifyUricAcid(
            latest.valueMgDl, widget.gender, _standard)
        : null;
    final (normMin, normMax) =
        HealthClassifier.uricAcidNormalBand(widget.gender, _standard);

    final chartPoints = _records
        .map(
          (r) => ChartPoint(
            date: r.recordedAt,
            primaryValue: r.valueMgDl,
            tooltipText: '${r.valueMgDl.toStringAsFixed(1)} mg/dL',
          ),
        )
        .toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Asam Urat'),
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
                  label: 'Standar Rujukan Asam Urat',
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
                        Text(
                          formatMonthYear(latest.recordedAt),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              latest.valueMgDl.toStringAsFixed(1),
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              'mg/dL',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        StatusBanner(
                          prefixLabel: 'Status Asam Urat Anda',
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
                        const Icon(Icons.biotech_outlined,
                            size: 38, color: AppColors.primary),
                        const SizedBox(height: 10),
                        const Text(
                          'Belum ada catatan asam urat',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Ambang normal menyesuaikan jenis kelamin di profil.',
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
                const SizedBox(height: 22),
                const Text(
                  'Tren Asam Urat',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                HealthTrendChart(
                  allPoints: chartPoints,
                  range: _range,
                  onRangeChanged: (r) => setState(() => _range = r),
                  normalMin: normMin,
                  normalMax: normMax,
                  minYFloor: 1.5,
                  maxYCeil: 11.0,
                  primaryColor: AppColors.primary,
                  primaryLabel: 'Asam Urat',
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
                    final st = HealthClassifier.classifyUricAcid(
                        r.valueMgDl, widget.gender, _standard);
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
                                Text(
                                  '${r.valueMgDl.toStringAsFixed(1)} mg/dL',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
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
