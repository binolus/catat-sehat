import 'package:catat_sehat/data/update_service.dart';
import 'package:catat_sehat/screens/changelog_screen.dart';
import 'package:catat_sehat/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('v1.1.6 UpdateService ABI-aware APK selection', () {
    const dualAssets = [
      {
        'name': 'catat-sehat-v1.1.6-arm64-v8a.apk',
        'browser_download_url': 'https://example.com/arm64.apk',
        'size': 25000000,
      },
      {
        'name': 'catat-sehat-v1.1.6-universal.apk',
        'browser_download_url': 'https://example.com/universal.apk',
        'size': 70000000,
      },
    ];

    test('selects arm64-v8a APK on arm64-v8a Android devices', () {
      final picked = UpdateService.selectBestApkAsset(
        dualAssets,
        const ['arm64-v8a', 'armeabi-v7a', 'armeabi'],
      );
      expect(picked?['name'], 'catat-sehat-v1.1.6-arm64-v8a.apk');
    });

    test('falls back to universal APK on 32-bit armeabi-v7a devices', () {
      final picked = UpdateService.selectBestApkAsset(
        dualAssets,
        const ['armeabi-v7a', 'armeabi'],
      );
      expect(picked?['name'], 'catat-sehat-v1.1.6-universal.apk');
    });

    test('falls back to universal APK on x86_64 emulator', () {
      final picked = UpdateService.selectBestApkAsset(
        dualAssets,
        const ['x86_64', 'x86'],
      );
      expect(picked?['name'], 'catat-sehat-v1.1.6-universal.apk');
    });

    test('falls back to universal APK when supportedAbis is empty', () {
      final picked = UpdateService.selectBestApkAsset(dualAssets, const []);
      expect(picked?['name'], 'catat-sehat-v1.1.6-universal.apk');
    });

    test('remains compatible with legacy single-APK releases', () {
      const legacyAssets = [
        {
          'name': 'catat-sehat-v1.1.5.apk',
          'browser_download_url': 'https://example.com/v1.1.5.apk',
          'size': 70946897,
        },
      ];
      final picked = UpdateService.selectBestApkAsset(
        legacyAssets,
        const ['arm64-v8a'],
      );
      expect(picked?['name'], 'catat-sehat-v1.1.5.apk');
    });
  });

  group('v1.1.6 ChangelogScreen', () {
    testWidgets('shows v1.1.6 with Versi Terpasang', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const ChangelogScreen(currentVersion: '1.1.6'),
        ),
      );

      await tester.scrollUntilVisible(find.text('v1.1.6'), 300);
      expect(find.text('v1.1.6'), findsOneWidget);
      expect(find.text('Versi Terpasang'), findsOneWidget);
    });
  });
}
