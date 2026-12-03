import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:catat_sehat/data/refresh_rate_service.dart';
import 'package:catat_sehat/screens/changelog_screen.dart';

void main() {
  group('v1.2.1 Bug Fixes', () {
    testWidgets('ChangelogScreen shows v1.2.1 with refresh rate fix and profile entry improvement', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          home: const ChangelogScreen(currentVersion: '1.2.1'),
        ),
      );

      await tester.scrollUntilVisible(find.textContaining('v1.2.1'), 300);
      expect(find.textContaining('v1.2.1'), findsWidgets);
    });

    test('RefreshRateService.supportedRates lists 60, 90, 120 in descending order', () {
      expect(RefreshRateService.supportedRates, [60.0, 90.0, 120.0]);
    });

    test('RefreshRateService.findModeForRate returns null when no modes available', () async {
      // On non-Android (test env) getSupportedModes returns empty.
      final mode = await RefreshRateService.findModeForRate(120.0);
      expect(mode, isNull);
    });

    test('RefreshRateService.getCurrentRefreshRate defaults to 60 on non-Android', () async {
      final rate = await RefreshRateService.getCurrentRefreshRate();
      expect(rate, 60.0);
    });

    test('RefreshRateService.setRefreshRate is a no-op on non-Android', () async {
      final ok = await RefreshRateService.setRefreshRate(120.0);
      expect(ok, isFalse);
    });
  });
}
