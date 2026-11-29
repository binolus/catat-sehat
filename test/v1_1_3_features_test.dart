import 'package:catat_sehat/domain/health_classifier.dart';
import 'package:catat_sehat/screens/changelog_screen.dart';
import 'package:catat_sehat/theme/app_theme.dart';
import 'package:catat_sehat/widgets/common_widgets.dart';
import 'package:catat_sehat/widgets/release_notes_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  group('v1.1.3 ReleaseNotesView Markdown formatter', () {
    testWidgets('renders headings and inline styles without raw markdown syntax', (tester) async {
      const sampleMd = '''
### Fitur Baru
- **Mode Gelap** aktif untuk *semua layar* dengan `v1.1.3`.
  - Sub-poin rapi.

### Verifikasi APK
- SHA-256: `abc123deadbeef`
''';

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: SingleChildScrollView(
              child: ReleaseNotesView(markdown: sampleMd),
            ),
          ),
        ),
      );

      expect(find.text('Fitur Baru'), findsOneWidget);
      expect(find.textContaining('###'), findsNothing);
      expect(find.textContaining('**'), findsNothing);
      expect(find.textContaining('Verifikasi APK'), findsNothing);
      expect(find.textContaining('abc123deadbeef'), findsNothing);
    });
  });

  group('v1.1.3 RecordDetailScreen button layout', () {
    testWidgets('Hapus and Edit Catatan buttons stay aligned with no overflow at 1.42x text scale', (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final st = HealthClassifier.classifyBloodPressure(120, 78);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 700),
              textScaler: TextScaler.linear(1.42),
            ),
            child: RecordDetailScreen(
              metricTitle: 'Tekanan Darah',
              recordedAt: DateTime(2026, 5, 10, 7, 30),
              fields: const [
                RecordDetailField(
                  label: 'Tekanan Darah',
                  value: '120 / 78',
                  unit: 'mmHg',
                ),
              ],
              status: st,
              standardLabel: 'Kemenkes / ESC-ESH',
              notes: 'Pagi hari',
              onEdit: () async => false,
              onDelete: () async {},
            ),
          ),
        ),
      );

      expect(find.text('Hapus'), findsOneWidget);
      expect(find.text('Edit Catatan'), findsOneWidget);

      final deleteBox = tester.getSize(find.byType(OutlinedButton));
      final editBox = tester.getSize(find.byType(FilledButton));
      expect(deleteBox.height, closeTo(editBox.height, 1.0));
      expect(deleteBox.height, greaterThanOrEqualTo(50.0));
      expect(tester.takeException(), isNull);
    });
  });

  group('v1.1.3 ChangelogScreen', () {
    testWidgets('displays releases offline and marks installed version', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const ChangelogScreen(currentVersion: '1.1.3'),
        ),
      );

      expect(find.text('Catatan Rilis'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('v1.1.3'), 300);
      expect(find.text('v1.1.3'), findsOneWidget);
      expect(find.text('Versi Terpasang'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('v1.1.2'), 300);
      expect(find.text('v1.1.2'), findsOneWidget);
    });
  });
}
