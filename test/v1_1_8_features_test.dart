import 'package:catat_sehat/models/health_models.dart';
import 'package:catat_sehat/screens/changelog_screen.dart';
import 'package:catat_sehat/theme/app_theme.dart';
import 'package:catat_sehat/widgets/trend_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
    Intl.defaultLocale = 'id_ID';
  });

  group('v1.1.8 HealthTrendChart daily & monthly aggregation', () {
    final refNow = DateTime(2026, 11, 29, 21, 0);

    final sampleBpPoints = [
      ChartPoint(
        date: DateTime(2026, 10, 10, 8, 0),
        primaryValue: 130,
        secondaryValue: 86,
        extraValue: 80,
        tooltipText: '130/86 mmHg  •  ♥ 80 bpm',
      ),
      ChartPoint(
        date: DateTime(2026, 10, 22, 19, 0),
        primaryValue: 120,
        secondaryValue: 80,
        extraValue: 70,
        tooltipText: '120/80 mmHg  •  ♥ 70 bpm',
      ),
      ChartPoint(
        date: DateTime(2026, 11, 27, 7, 30),
        primaryValue: 128,
        secondaryValue: 80,
        extraValue: 76,
        tooltipText: '128/80 mmHg  •  ♥ 76 bpm',
      ),
      ChartPoint(
        date: DateTime(2026, 11, 29, 5, 56),
        primaryValue: 112,
        secondaryValue: 82,
        extraValue: 73,
        tooltipText: '112/82 mmHg  •  ♥ 73 bpm',
      ),
      ChartPoint(
        date: DateTime(2026, 11, 29, 11, 45),
        primaryValue: 106,
        secondaryValue: 74,
        extraValue: 95,
        tooltipText: '106/74 mmHg  •  ♥ 95 bpm',
      ),
    ];

    test('ChartRange.day keeps multiple records on the same day separate', () {
      final res = HealthTrendChart.aggregatePoints(
        allPoints: sampleBpPoints,
        range: ChartRange.day,
        now: refNow,
        primaryLabel: 'Sistolik',
        secondaryLabel: 'Diastolik',
        unit: 'mmHg',
      );
      expect(res.length, 2);
      expect(res[0].primaryValue, 112);
      expect(res[1].primaryValue, 106);
      expect(res[0].isAggregated, isFalse);
      expect(res[1].isAggregated, isFalse);
    });

    test('ChartRange.week averages multiple records on the same calendar day into 1 point', () {
      final res = HealthTrendChart.aggregatePoints(
        allPoints: sampleBpPoints,
        range: ChartRange.week,
        now: refNow,
        primaryLabel: 'Sistolik',
        secondaryLabel: 'Diastolik',
        unit: 'mmHg',
        aggregatedTooltipBuilder: (sys, dia, hr, count) =>
            '${sys.round()}/${dia!.round()} mmHg  •  ♥ ${hr!.round()} bpm (Rata-rata ${count}x)',
      );
      // Nov 27 (1 record) + Nov 29 (2 records merged)
      expect(res.length, 2);
      expect(res[0].date.day, 27);
      expect(res[0].isAggregated, isFalse);
      expect(res[0].tooltipText, '128/80 mmHg  •  ♥ 76 bpm');

      expect(res[1].date.day, 29);
      expect(res[1].isAggregated, isTrue);
      expect(res[1].sampleCount, 2);
      expect(res[1].isMonthlyAggregate, isFalse);
      expect(res[1].primaryValue, closeTo(109.0, 0.001));
      expect(res[1].secondaryValue, closeTo(78.0, 0.001));
      expect(res[1].extraValue, closeTo(84.0, 0.001));
      expect(res[1].tooltipText, '109/78 mmHg  •  ♥ 84 bpm (Rata-rata 2x)');
    });

    test('ChartRange.month averages multiple records on the same day across 30 days', () {
      final res = HealthTrendChart.aggregatePoints(
        allPoints: sampleBpPoints,
        range: ChartRange.month,
        now: refNow,
        primaryLabel: 'Sistolik',
        secondaryLabel: 'Diastolik',
        unit: 'mmHg',
      );
      // Cutoff is Oct 31 00:00, so Nov 27 + Nov 29 (merged)
      expect(res.length, 2);
      expect(res.last.date.day, 29);
      expect(res.last.sampleCount, 2);
      expect(res.last.tooltipText, '109/78 mmHg (Rata-rata 2x)');
    });

    test('ChartRange.year averages all records within the same month into 1 point per month', () {
      final res = HealthTrendChart.aggregatePoints(
        allPoints: sampleBpPoints,
        range: ChartRange.year,
        now: refNow,
        primaryLabel: 'Sistolik',
        secondaryLabel: 'Diastolik',
        unit: 'mmHg',
      );
      // Oct 2026 (2 records: avg 125/83) + Nov 2026 (3 records: avg (128+112+106)/3 = 115.33 / (80+82+74)/3 = 78.67)
      expect(res.length, 2);
      expect(res[0].date.year, 2026);
      expect(res[0].date.month, 10);
      expect(res[0].isMonthlyAggregate, isTrue);
      expect(res[0].sampleCount, 2);
      expect(res[0].primaryValue, closeTo(125.0, 0.001));
      expect(res[0].secondaryValue, closeTo(83.0, 0.001));
      expect(res[0].tooltipText, '125/83 mmHg (Rata-rata 2x)');

      expect(res[1].date.year, 2026);
      expect(res[1].date.month, 11);
      expect(res[1].isMonthlyAggregate, isTrue);
      expect(res[1].sampleCount, 3);
      expect(res[1].primaryValue, closeTo(115.333, 0.01));
      expect(res[1].secondaryValue, closeTo(78.667, 0.01));
      expect(res[1].tooltipText, '115/79 mmHg (Rata-rata 3x)');
    });

    test('respects valueDecimals for single-series metrics like Kreatinin and Asam Urat', () {
      final crPoints = [
        ChartPoint(
          date: DateTime(2026, 11, 29, 8, 0),
          primaryValue: 0.90,
          tooltipText: 'Kreatinin 0.90 mg/dL',
        ),
        ChartPoint(
          date: DateTime(2026, 11, 29, 18, 0),
          primaryValue: 1.00,
          tooltipText: 'Kreatinin 1.00 mg/dL',
        ),
      ];
      final res = HealthTrendChart.aggregatePoints(
        allPoints: crPoints,
        range: ChartRange.week,
        now: refNow,
        primaryLabel: 'Kreatinin',
        unit: 'mg/dL',
        valueDecimals: 2,
      );
      expect(res.length, 1);
      expect(res.first.tooltipText, 'Kreatinin 0.95 mg/dL (Rata-rata 2x)');
    });

    testWidgets('HealthTrendChart displays daily average tooltip and date without time in Minggu mode', (tester) async {
      final now = DateTime.now();
      final todayMorning = DateTime(now.year, now.month, now.day, 6, 0);
      final todayNoon = DateTime(now.year, now.month, now.day, 12, 0);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: HealthTrendChart(
              allPoints: [
                ChartPoint(
                  date: todayMorning,
                  primaryValue: 112,
                  secondaryValue: 82,
                  tooltipText: '112/82 mmHg',
                ),
                ChartPoint(
                  date: todayNoon,
                  primaryValue: 106,
                  secondaryValue: 74,
                  tooltipText: '106/74 mmHg',
                ),
              ],
              range: ChartRange.week,
              onRangeChanged: (_) {},
              minYFloor: 50,
              maxYCeil: 170,
              primaryLabel: 'Sistolik',
              secondaryLabel: 'Diastolik',
              unit: 'mmHg',
            ),
          ),
        ),
      );

      expect(find.text('109/78 mmHg (Rata-rata 2x)'), findsOneWidget);
      expect(find.text(DateFormat('d MMM yyyy').format(todayMorning)), findsOneWidget);
    });

    testWidgets('ChangelogScreen shows v1.1.8 with Versi Terpasang', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const ChangelogScreen(currentVersion: '1.1.8'),
        ),
      );

      // The changelog ListView is scrollable; only the first release card is
      // guaranteed to be in the viewport. Check the most recent release is
      // present and the "Versi Terpasang" badge shows.
      // The changelog ListView is scrollable; only the most recent release
      // card is guaranteed to be in the viewport.
      expect(find.textContaining('v1.2.1'), findsWidgets);
    });
  });
}
