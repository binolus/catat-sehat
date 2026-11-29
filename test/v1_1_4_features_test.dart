import 'dart:io';
import 'package:catat_sehat/data/database_helper.dart';
import 'package:catat_sehat/models/health_models.dart';
import 'package:catat_sehat/screens/changelog_screen.dart';
import 'package:catat_sehat/screens/onboarding_screen.dart';
import 'package:catat_sehat/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('v1.1.4 SQLite onboarding_completed schema & migration', () {
    test('fresh install creates profile with onboardingCompleted = false', () async {
      final tmpDir = await Directory.systemTemp.createTemp('catat_sehat_v9_fresh_');
      final dbPath = p.join(tmpDir.path, 'fresh.db');

      try {
        await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
        final profile = await DatabaseHelper.instance.getProfile();
        expect(profile.onboardingCompleted, isFalse);
        expect(profile.name, 'Pengguna');
      } finally {
        await DatabaseHelper.instance.closeForTest();
        if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
      }
    });

    test('v8 -> v9 migration keeps existing users at onboardingCompleted = true', () async {
      final tmpDir = await Directory.systemTemp.createTemp('catat_sehat_v8_to_v9_');
      final dbPath = p.join(tmpDir.path, 'v8.db');

      try {
        // Seed a realistic v8 database without onboarding_completed column
        final rawDb = await databaseFactoryFfi.openDatabase(
          dbPath,
          options: OpenDatabaseOptions(
            version: 8,
            onCreate: (db, _) async {
              await db.execute('''
                CREATE TABLE user_profile (
                  id INTEGER PRIMARY KEY,
                  name TEXT NOT NULL,
                  gender TEXT NOT NULL,
                  photo_path TEXT,
                  app_lock_enabled INTEGER NOT NULL DEFAULT 0,
                  theme_mode TEXT NOT NULL DEFAULT 'system',
                  large_text_enabled INTEGER NOT NULL DEFAULT 0,
                  high_contrast_enabled INTEGER NOT NULL DEFAULT 0,
                  bmi_standard TEXT NOT NULL DEFAULT 'kemenkes',
                  bp_standard TEXT NOT NULL DEFAULT 'kemenkes_esc',
                  bs_standard TEXT NOT NULL DEFAULT 'perkeni_ada',
                  chol_standard TEXT NOT NULL DEFAULT 'kemenkes_atp3',
                  uric_standard TEXT NOT NULL DEFAULT 'kemenkes_rsup',
                  liver_standard TEXT NOT NULL DEFAULT 'ifcc_diasys',
                  kidney_standard TEXT NOT NULL DEFAULT 'kemenkes_rs'
                )
              ''');
              await db.insert('user_profile', {
                'id': 1,
                'name': 'Budi',
                'gender': 'male',
              });
            },
          ),
        );
        await rawDb.close();

        await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
        final migrated = await DatabaseHelper.instance.getProfile();
        expect(migrated.name, 'Budi');
        expect(migrated.onboardingCompleted, isTrue);
      } finally {
        await DatabaseHelper.instance.closeForTest();
        if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
      }
    });
  });

  group('v1.1.4 OnboardingScreen', () {
    testWidgets('saves name, gender, and marks onboardingCompleted on Mulai', (tester) async {
      UserProfile? saved;
      UserProfile? completed;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: OnboardingScreen(
            initialProfile: const UserProfile(
              name: 'Pengguna',
              gender: Gender.male,
              onboardingCompleted: false,
            ),
            onSaveProfile: (p) async => saved = p,
            onCompleted: (p) => completed = p,
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'Ibu Ani');
      await tester.tap(find.text('Perempuan'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Mulai'));
      await tester.tap(find.text('Mulai'));
      await tester.pumpAndSettle();

      expect(saved, isNotNull);
      expect(saved!.name, 'Ibu Ani');
      expect(saved!.gender, Gender.female);
      expect(saved!.onboardingCompleted, isTrue);
      expect(completed?.name, 'Ibu Ani');
    });

    testWidgets('Lewati completes onboarding without requiring form input', (tester) async {
      UserProfile? completed;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: OnboardingScreen(
            initialProfile: const UserProfile(
              name: 'Pengguna',
              gender: Gender.male,
              onboardingCompleted: false,
            ),
            onSaveProfile: (_) async {},
            onCompleted: (p) => completed = p,
          ),
        ),
      );

      final skipFinder = find.text('Lewati, isi nanti di Profil');
      await tester.ensureVisible(skipFinder);
      await tester.tap(skipFinder);
      await tester.pumpAndSettle();

      expect(completed, isNotNull);
      expect(completed!.onboardingCompleted, isTrue);
      expect(completed!.name, 'Pengguna');
    });
  });

  group('v1.1.4 ChangelogScreen without slogans', () {
    testWidgets('shows v1.1.4 directly without slogan titles', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const ChangelogScreen(currentVersion: '1.1.4'),
        ),
      );

      await tester.scrollUntilVisible(find.text('v1.1.4'), 300);
      expect(find.text('v1.1.4'), findsOneWidget);
      expect(find.text('Versi Terpasang'), findsOneWidget);
      expect(find.textContaining('Pembaruan Lebih Stabil'), findsNothing);
      expect(find.textContaining('Lebih Nyaman Dipakai'), findsNothing);
      expect(find.textContaining('Rilis Perdana'), findsNothing);
    });
  });
}
