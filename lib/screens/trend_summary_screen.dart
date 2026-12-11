import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../domain/trend_analyzer.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';

class TrendSummaryScreen extends StatefulWidget {
  const TrendSummaryScreen({super.key});

  @override
  State<TrendSummaryScreen> createState() => _TrendSummaryScreenState();
}

class _TrendSummaryScreenState extends State<TrendSummaryScreen> {
  LocalTrendSummary _summary = const LocalTrendSummary();
  int _windowDays = 30;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final db = DatabaseHelper.instance;
    final res = await Future.wait([
      db.getBloodPressureRecords(),
      db.getBloodSugarRecords(),
      db.getBmiRecords(),
      db.getMedicationSchedules(),
      db.getMedicationLogs(),
      db.getPrnMedicationLogs(),
      db.getCheckupReminders(),
    ]);
    final summary = TrendAnalyzer.analyze(
      bpRecords: res[0] as List<BloodPressureRecord>,
      bsRecords: res[1] as List<BloodSugarRecord>,
      bmiRecords: res[2] as List<BmiRecord>,
      schedules: res[3] as List<MedicationSchedule>,
      medLogs: res[4] as List<MedicationLog>,
      prnLogs: res[5] as List<PrnMedicationLog>,
      checkups: res[6] as List<CheckupReminder>,
      windowDays: _windowDays,
    );
    if (!mounted) return;
    setState(() {
      _summary = summary;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Scaffold(
      backgroundColor: cs.pageBg,
      appBar: AppBar(title: const Text('Ringkasan Tren Otomatis')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                for (final days in const [14, 30, 90]) ...[
                  ChoiceChip(
                    label: Text('$days Hari'),
                    selected: _windowDays == days,
                    onSelected: (_) {
                      setState(() => _windowDays = days);
                      _load();
                    },
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _summary.insights.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.insights_rounded,
                                  size: 48, color: cs.textMuted),
                              const SizedBox(height: 12),
                              Text(
                                'Belum cukup data untuk ringkasan tren',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: cs.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Catat tensi, gula darah, berat badan, atau obat rutin dalam $_windowDays hari terakhir untuk melihat perbandingan otomatis secara lokal.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: cs.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                        itemCount: _summary.insights.length,
                        itemBuilder: (ctx, i) {
                          final item = _summary.insights[i];
                          final accent = item.isWarning
                              ? cs.statusFg(AppColors.riskOrange)
                              : cs.primary;
                          final bg = item.isWarning
                              ? cs.statusBg(accent, AppColors.riskOrangeBg)
                              : cs.primary.withValues(alpha: 0.10);
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: cs.cardBg,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: item.isWarning
                                    ? accent.withValues(alpha: 0.45)
                                    : cs.border,
                                width: cs.borderWidth,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: bg,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    item.isWarning
                                        ? Icons.warning_amber_rounded
                                        : Icons.trending_up_rounded,
                                    color: accent,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: cs.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        item.headline,
                                        style: TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w800,
                                          color: cs.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item.detail,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: cs.textSecondary,
                                          height: 1.35,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
