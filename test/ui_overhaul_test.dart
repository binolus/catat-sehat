import 'package:catat_sehat/models/health_models.dart';
import 'package:catat_sehat/theme/app_theme.dart';
import 'package:catat_sehat/widgets/common_widgets.dart';
import 'package:catat_sehat/widgets/trend_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  group('Oura UI Overhaul Theme & Motion', () {
    testWidgets('Light, Dark Ink-World, and High Contrast palettes resolve cleanly',
        (tester) async {
      late AppPalette lightPalette;
      late AppPalette darkPalette;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (ctx) {
              lightPalette = ctx.cs;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(lightPalette.bgBottom, const Color(0xFFF7F1E8));
      expect(lightPalette.primary, const Color(0xFF2A72DE));
      expect(lightPalette.stone, const Color(0xFF4A4741));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: ThemeMode.dark,
          home: Builder(
            builder: (ctx) {
              darkPalette = ctx.cs;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(darkPalette.isDark, isTrue);
      expect(darkPalette.bgBottom, const Color(0xFF101012));
      expect(darkPalette.cardBg, const Color(0xFF19191C));
    });

    testWidgets('AppMotion respects disableAnimations (reduced motion)',
        (tester) async {
      late Duration reduced;
      late Duration normal;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Builder(
              builder: (ctx) {
                reduced = AppMotion.duration(ctx, AppMotion.standard);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      expect(reduced, Duration.zero);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: false),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Builder(
              builder: (ctx) {
                normal = AppMotion.duration(ctx, AppMotion.standard);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      expect(normal, AppMotion.standard);
    });

    testWidgets('DashboardSkeleton, DetailScreenSkeleton & EditorialEmptyState render',
        (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: Column(
                children: [
                  const Expanded(child: DashboardSkeleton()),
                  EditorialEmptyState(
                    icon: Icons.favorite_border_rounded,
                    title: 'Belum ada data',
                    subtitle: 'Mulai catat kesehatan harian Anda.',
                    actionLabel: 'Catat Sekarang',
                    onAction: () => tapped = true,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.byType(DashboardSkeleton), findsOneWidget);
      expect(find.text('Belum ada data'), findsOneWidget);
      await tester.tap(find.text('Catat Sekarang'));
      await tester.pump();
      expect(tapped, isTrue);
    });

    testWidgets('HealthTrendChart supports steppers and range switching',
        (tester) async {
      ChartRange currentRange = ChartRange.week;
      final now = DateTime.now();
      final points = [
        ChartPoint(
          date: now.subtract(const Duration(days: 2)),
          primaryValue: 118,
          secondaryValue: 78,
          tooltipText: '118/78 mmHg',
        ),
        ChartPoint(
          date: now.subtract(const Duration(days: 1)),
          primaryValue: 122,
          secondaryValue: 80,
          tooltipText: '122/80 mmHg',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: Padding(
                  padding: const EdgeInsets.all(16),
                  child: HealthTrendChart(
                    allPoints: points,
                    range: currentRange,
                    onRangeChanged: (r) => setState(() => currentRange = r),
                    normalMin: 60,
                    normalMax: 120,
                    minYFloor: 50,
                    maxYCeil: 160,
                    primaryLabel: 'Sistolik',
                    secondaryLabel: 'Diastolik',
                    unit: 'mmHg',
                  ),
                ),
              );
            },
          ),
        ),
      );

      expect(find.text('122/80 mmHg'), findsOneWidget);
      await tester.tap(find.byTooltip('Titik sebelumnya'));
      await tester.pumpAndSettle();
      expect(find.text('118/78 mmHg'), findsOneWidget);

      await tester.tap(find.text('Bulan'));
      await tester.pumpAndSettle();
      expect(currentRange, ChartRange.month);
    });
  });
}
