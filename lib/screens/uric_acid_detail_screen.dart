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
  late Gender _gender;
  late UricAcidStandard _standard;
  ChartRange _range = ChartRange.year;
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
    final rows = await DatabaseHelper.instance.getUricAcidRecords();
    final profile = await DatabaseHelper.instance.getProfile();
    if (!mounted) return;
    setState(() {
      _records = rows;
      _gender = profile.gender;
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
    final (minN, maxN) = HealthClassifier.uricAcidNormalBand(_gender, std);
    final minS = minN.toStringAsFixed(1).replaceAll('.', ',');
    final maxS = maxN.toStringAsFixed(1).replaceAll('.', ',');
    if (std == UricAcidStandard.iraAcr) {
      return 'Batas jenuh serum dewasa $minS – $maxS mg/dL (umum)';
    }
    return '${_gender.label}: Normal $minS – $maxS mg/dL';
  }

  Future<void> _openStandardPicker() async {
    await showStandardPickerSheet<UricAcidStandard>(
      context,
      title: 'Pilih Standar Rujukan Asam Urat',
      subtitle: 'Sesuaikan dengan metode alat/lab Anda (${_gender.label}).',
      options: UricAcidStandard.values,
      selected: _standard,
      labelOf: (s) => s.label,
      summaryOf: _summaryFor,
      onSelected: _changeStandard,
    );
  }

  void _showInfo() {
    final (minN, maxN) =
        HealthClassifier.uricAcidNormalBand(_gender, _standard);
    final minS = minN.toStringAsFixed(1).replaceAll('.', ',');
    final maxS = maxN.toStringAsFixed(1).replaceAll('.', ',');
    final titleSuffix =
        _standard == UricAcidStandard.iraAcr ? 'Dewasa Umum' : _gender.label;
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

  Future<bool> _openForm({UricAcidRecord? editing}) async {
    final valCtrl = TextEditingController(
      text: editing != null ? editing.valueMgDl.toStringAsFixed(1) : '',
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
                      editing == null ? 'Tambah Asam Urat' : 'Edit Asam Urat',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: pcs.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: valCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Kadar Asam Urat',
                        suffixText: 'mg/dL',
                        hintText: '5.8',
                      ),
                      validator: (v) {
                        final d = double.tryParse((v ?? '').replaceAll(',', '.'));
                        if (d == null || d < 0.5 || d > 25) {
                          return '0,5 – 25 mg/dL';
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
                        hintText: 'Mis. Cek mandiri pagi',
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
                        final rec = UricAcidRecord(
                          id: editing?.id,
                          valueMgDl:
                              double.parse(valCtrl.text.replaceAll(',', '.')),
                          recordedAt: selected,
                          notes: notesCtrl.text.trim().isEmpty
                              ? null
                              : notesCtrl.text.trim(),
                        );
                        if (editing == null) {
                          await DatabaseHelper.instance.insertUricAcid(rec);
                        } else {
                          await DatabaseHelper.instance.updateUricAcid(rec);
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

  Future<void> _openDetail(UricAcidRecord r) async {
    final st = HealthClassifier.classifyUricAcid(r.valueMgDl, _gender, _standard);
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RecordDetailScreen(
          metricTitle: 'Asam Urat',
          recordedAt: r.recordedAt,
          fields: [
            RecordDetailField(
              label: 'Kadar Asam Urat',
              value: r.valueMgDl.toStringAsFixed(1),
              unit: 'mg/dL',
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

  Future<void> _delete(UricAcidRecord rec) async {
    if (rec.id == null) return;
    await DatabaseHelper.instance.deleteUricAcid(rec.id!);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final latest = _records.isNotEmpty ? _records.first : null;
    final status = latest != null
        ? HealthClassifier.classifyUricAcid(latest.valueMgDl, _gender, _standard)
        : null;
    final (normMin, normMax) =
        HealthClassifier.uricAcidNormalBand(_gender, _standard);

    final chartPoints = _records
        .map(
          (r) => ChartPoint(
            date: r.recordedAt,
            primaryValue: r.valueMgDl,
            tooltipText: '${r.valueMgDl.toStringAsFixed(1)} mg/dL',
          ),
        )
        .toList();

    final filteredRecords = _records.where((r) {
      final st =
          HealthClassifier.classifyUricAcid(r.valueMgDl, _gender, _standard);
      return matchesHistoryFilter(
        query: _searchQuery,
        statusFilter: _statusFilter,
        status: st,
        recordedAt: r.recordedAt,
        notes: r.notes,
        extraSearchText: r.valueMgDl.toStringAsFixed(1),
      );
    }).toList();

    return Scaffold(
      backgroundColor: cs.pageBg,
      appBar: AppBar(
        title: const Text('Asam Urat'),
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
                  label: 'Standar Rujukan Asam Urat',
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
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              latest.valueMgDl.toStringAsFixed(1),
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: cs.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'mg/dL',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: cs.textSecondary,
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
                      color: cs.surfaceAlt,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: cs.border, width: cs.borderWidth),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.biotech_outlined, size: 38, color: cs.primary),
                        const SizedBox(height: 10),
                        Text(
                          'Belum ada catatan asam urat',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: cs.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Ambang normal menyesuaikan jenis kelamin di profil.',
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
                  'Tren Asam Urat',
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
                  minYFloor: 1.5,
                  maxYCeil: 11.0,
                  primaryColor: AppColors.primary,
                  primaryLabel: 'Asam Urat',
                  unit: 'mg/dL',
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
                      final st = HealthClassifier.classifyUricAcid(
                          r.valueMgDl, _gender, _standard);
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
                                        '${r.valueMgDl.toStringAsFixed(1)} mg/dL',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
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
