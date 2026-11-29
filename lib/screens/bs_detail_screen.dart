import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../domain/health_classifier.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../widgets/trend_chart.dart';

class BsDetailScreen extends StatefulWidget {
  final BloodSugarStandard initialStandard;

  const BsDetailScreen({
    super.key,
    this.initialStandard = BloodSugarStandard.perkeniAda,
  });

  @override
  State<BsDetailScreen> createState() => _BsDetailScreenState();
}

class _BsDetailScreenState extends State<BsDetailScreen> {
  List<BloodSugarRecord> _allRecords = [];
  late BloodSugarStandard _standard;
  BloodSugarType _selectedTab = BloodSugarType.sewaktu;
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
    final rows = await DatabaseHelper.instance.getBloodSugarRecords();
    final profile = await DatabaseHelper.instance.getProfile();
    if (!mounted) return;
    setState(() {
      _allRecords = rows;
      _standard = profile.bloodSugarStandard;
      _loading = false;
    });
  }

  Future<void> _changeStandard(BloodSugarStandard next) async {
    final profile = await DatabaseHelper.instance.getProfile();
    await DatabaseHelper.instance
        .saveProfile(profile.copyWith(bloodSugarStandard: next));
    if (!mounted) return;
    setState(() => _standard = next);
  }

  String _summaryFor(BloodSugarStandard std) {
    return switch (std) {
      BloodSugarStandard.perkeniAda =>
        'Puasa 70–99 • Prediabetes 100–125 • Tinggi ≥ 126 mg/dL',
      BloodSugarStandard.whoIdf =>
        'Puasa 70–109 • Prediabetes (IFG) 110–125 • Tinggi ≥ 126 mg/dL',
    };
  }

  Future<void> _openStandardPicker() async {
    await showStandardPickerSheet<BloodSugarStandard>(
      context,
      title: 'Pilih Pedoman Gula Darah',
      subtitle:
          'Beda utama ada di batas gula darah puasa (PERKENI/ADA <100 vs WHO/IDF <110).',
      options: BloodSugarStandard.values,
      selected: _standard,
      labelOf: (s) => s.label,
      summaryOf: _summaryFor,
      onSelected: _changeStandard,
    );
  }

  List<BloodSugarRecord> get _tabRecords =>
      _allRecords.where((r) => r.type == _selectedTab).toList();

  void _showInfo() {
    final isFasting = _selectedTab == BloodSugarType.puasa;
    final (_, maxN) =
        HealthClassifier.bloodSugarNormalBand(_selectedTab, _standard);
    showThresholdInfoSheet(
      context,
      title: 'Klasifikasi Gula Darah (${_selectedTab.label})',
      source: _standard.citation,
      rows: isFasting
          ? [
              ('Rendah', '< 70 mg/dL', AppColors.lowYellow),
              ('Normal', '70 – ${maxN.toInt()} mg/dL', AppColors.normalGreen),
              (
                'Normal Berisiko (IFG)',
                '${maxN.toInt() + 1} – 125 mg/dL',
                AppColors.riskOrange,
              ),
              ('Tinggi', '≥ 126 mg/dL', AppColors.highRed),
            ]
          : const [
              ('Rendah', '< 70 mg/dL', AppColors.lowYellow),
              ('Normal', '70 – 139 mg/dL', AppColors.normalGreen),
              ('Normal Berisiko', '140 – 199 mg/dL', AppColors.riskOrange),
              ('Tinggi', '≥ 200 mg/dL', AppColors.highRed),
            ],
      actionLabel: 'Ganti Pedoman Gula Darah',
      onActionTap: _openStandardPicker,
    );
  }

  Future<bool> _openForm({BloodSugarRecord? editing}) async {
    final valCtrl = TextEditingController(
      text: editing != null ? '${editing.valueMgDl.round()}' : '',
    );
    final notesCtrl = TextEditingController(text: editing?.notes ?? '');
    final formKey = GlobalKey<FormState>();
    DateTime selected = editing?.recordedAt ?? DateTime.now();
    BloodSugarType formType = editing?.type ?? _selectedTab;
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
                      editing == null ? 'Tambah Gula Darah' : 'Edit Gula Darah',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: pcs.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Jenis Pemeriksaan',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: pcs.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: BloodSugarType.values.map((t) {
                        final active = t == formType;
                        return ChoiceChip(
                          label: Text(t.label),
                          selected: active,
                          selectedColor: pcs.primary.withValues(alpha: 0.16),
                          labelStyle: TextStyle(
                            color: active ? pcs.primary : pcs.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                          onSelected: (_) => setModalState(() => formType = t),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: valCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'Kadar Gula Darah',
                        suffixText: 'mg/dL',
                        hintText: '110',
                      ),
                      validator: (v) {
                        final d = double.tryParse((v ?? '').replaceAll(',', '.'));
                        if (d == null || d < 20 || d > 800) {
                          return '20 – 800 mg/dL';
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
                        hintText: 'Mis. Setelah makan siang',
                      ),
                    ),
                    const SizedBox(height: 10),
                    QuickNoteChips(
                      controller: notesCtrl,
                      tags: QuickNoteChips.bsTags,
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        final rec = BloodSugarRecord(
                          id: editing?.id,
                          valueMgDl:
                              double.parse(valCtrl.text.replaceAll(',', '.')),
                          type: formType,
                          recordedAt: selected,
                          notes: notesCtrl.text.trim().isEmpty
                              ? null
                              : notesCtrl.text.trim(),
                        );
                        if (editing == null) {
                          await DatabaseHelper.instance.insertBloodSugar(rec);
                        } else {
                          await DatabaseHelper.instance.updateBloodSugar(rec);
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
      if (mounted) setState(() => _selectedTab = formType);
      await _load();
      return true;
    }
    return false;
  }

  Future<void> _openDetail(BloodSugarRecord r) async {
    final st =
        HealthClassifier.classifyBloodSugar(r.valueMgDl, r.type, _standard);
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => RecordDetailScreen(
          metricTitle: 'Gula Darah (${r.type.label})',
          recordedAt: r.recordedAt,
          fields: [
            RecordDetailField(
              label: 'Kadar Gula Darah (${r.type.label})',
              value: '${r.valueMgDl.round()}',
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

  Future<void> _delete(BloodSugarRecord rec) async {
    if (rec.id == null) return;
    await DatabaseHelper.instance.deleteBloodSugar(rec.id!);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final list = _tabRecords;
    final latest = list.isNotEmpty ? list.first : null;
    final status = latest != null
        ? HealthClassifier.classifyBloodSugar(
            latest.valueMgDl, latest.type, _standard)
        : null;
    final (normMin, normMax) =
        HealthClassifier.bloodSugarNormalBand(_selectedTab, _standard);

    final chartPoints = list
        .map(
          (r) => ChartPoint(
            date: r.recordedAt,
            primaryValue: r.valueMgDl,
            tooltipText: '${r.valueMgDl.round()} mg/dL (${r.type.label})',
          ),
        )
        .toList();

    final filteredRecords = list.where((r) {
      final st =
          HealthClassifier.classifyBloodSugar(r.valueMgDl, r.type, _standard);
      return matchesHistoryFilter(
        query: _searchQuery,
        statusFilter: _statusFilter,
        status: st,
        recordedAt: r.recordedAt,
        notes: r.notes,
        extraSearchText: '${r.valueMgDl.round()} ${r.type.label}',
      );
    }).toList();

    return Scaffold(
      backgroundColor: cs.pageBg,
      appBar: AppBar(
        title: const Text('Gula Darah'),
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
                  label: 'Pedoman Gula Darah',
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
                              '${latest.valueMgDl.round()}',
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
                          prefixLabel: 'Status Gula Darah Anda',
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
                        Icon(Icons.water_drop_outlined,
                            size: 38, color: cs.primary),
                        const SizedBox(height: 10),
                        Text(
                          'Belum ada data gula darah ${_selectedTab.label.toLowerCase()}',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                            color: cs.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Catat hasil ukur mandiri gula darah Anda.',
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
                  children: BloodSugarType.values.map((t) {
                    final active = t == _selectedTab;
                    return Expanded(
                      child: InkWell(
                        onTap: () => setState(() => _selectedTab = t),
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
                            t.label,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w500,
                              color: active ? cs.primary : cs.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                HealthTrendChart(
                  allPoints: chartPoints,
                  range: _range,
                  onRangeChanged: (r) => setState(() => _range = r),
                  normalMin: normMin,
                  normalMax: normMax,
                  minYFloor: 40,
                  maxYCeil: 240,
                  primaryColor: AppColors.primary,
                  primaryLabel: 'Gula Darah',
                  unit: 'mg/dL',
                  aggregatedTooltipBuilder: (v, _, _, count) =>
                      '${v.round()} mg/dL (Rata-rata ${count}x)',
                ),
                const SizedBox(height: 24),
                Text(
                  'Riwayat ${_selectedTab.label}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: cs.textPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                if (list.isEmpty)
                  Text(
                    'Belum ada riwayat pada kategori ini.',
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
                      final st = HealthClassifier.classifyBloodSugar(
                          r.valueMgDl, r.type, _standard);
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
                                        '${r.valueMgDl.round()} mg/dL',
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
