import 'package:catat_sehat/screens/changelog_screen.dart';
import 'package:catat_sehat/screens/dashboard_screen.dart';
import 'package:catat_sehat/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('v1.1.5 DashboardMedicationCard', () {
    testWidgets('uses Pengingat Minum Obat title and centers empty-state content on wide screens', (tester) async {
      tester.view.physicalSize = const Size(540, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(18),
              child: DashboardMedicationCard(
                medications: const [],
                todayMedLogs: const [],
                onOpenMedications: () {},
                onToggleSlot: (_, _) async {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Pengingat Minum Obat'), findsOneWidget);
      expect(find.text('Tindak Lanjut Kesehatan'), findsNothing);
      expect(find.text('Buat Pengingat Minum Obat'), findsOneWidget);

      final textCenterX = tester
          .getCenter(find.text('Belum ada pengingat minum obat yang aktif'))
          .dx;
      final iconCenterX =
          tester.getCenter(find.byIcon(Icons.medication_outlined)).dx;
      final btnCenterX =
          tester.getCenter(find.text('Buat Pengingat Minum Obat')).dx;

      expect(textCenterX, closeTo(270.0, 2.0));
      expect(iconCenterX, closeTo(270.0, 2.0));
      expect(btnCenterX, closeTo(270.0, 14.0));
    });
  });

  group('v1.1.5 ChangelogScreen', () {
    testWidgets('shows v1.1.5 with Versi Terpasang', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const ChangelogScreen(currentVersion: '1.1.5'),
        ),
      );

      await tester.scrollUntilVisible(find.text('v1.1.5'), 300);
      expect(find.text('v1.1.5'), findsOneWidget);
      expect(find.text('Versi Terpasang'), findsOneWidget);
    });
  });
}
