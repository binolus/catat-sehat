import 'dart:io';
import 'package:catat_sehat/data/database_helper.dart';
import 'package:catat_sehat/data/notification_service.dart';
import 'package:catat_sehat/data/pdf_report_service.dart';
import 'package:catat_sehat/models/health_models.dart';
import 'package:catat_sehat/screens/changelog_screen.dart';
import 'package:catat_sehat/screens/dashboard_screen.dart';
import 'package:catat_sehat/screens/profile_tab.dart';
import 'package:catat_sehat/screens/settings_tab.dart';
import 'package:catat_sehat/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('id_ID', null);
    Intl.defaultLocale = 'id_ID';
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('catat_sehat_v117_');
  });

  tearDown(() async {
    await DatabaseHelper.instance.closeForTest();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('v1.1.7 SQLite v9 -> v10 migration & medication log time edit', () {
    test('upgrades v9 database adding notification preferences defaulted to true', () async {
      final dbPath = p.join(tempDir.path, 'v9_to_v10.db');
      final v9Db = await databaseFactory.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 9,
          onCreate: (db, _) async {
            await db.execute('''
              CREATE TABLE user_profile (
                id INTEGER PRIMARY KEY,
                name TEXT NOT NULL,
                gender TEXT NOT NULL,
                photo_path TEXT,
                app_lock_enabled INTEGER NOT NULL DEFAULT 0,
                onboarding_completed INTEGER NOT NULL DEFAULT 1,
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
              'name': 'Rina',
              'gender': 'female',
              'onboarding_completed': 1,
            });
          },
        ),
      );
      await v9Db.close();

      await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
      final migrated = await DatabaseHelper.instance.getProfile();
      expect(migrated.name, 'Rina');
      expect(migrated.medReminderEnabled, isTrue);
      expect(migrated.lowStockAlertEnabled, isTrue);

      // Save updated notification toggles and verify persistence
      await DatabaseHelper.instance.saveProfile(
        migrated.copyWith(medReminderEnabled: false, lowStockAlertEnabled: false),
      );
      final reloaded = await DatabaseHelper.instance.getProfile();
      expect(reloaded.medReminderEnabled, isFalse);
      expect(reloaded.lowStockAlertEnabled, isFalse);
    });

    test('updates medication log takenAt without changing dateKey, scheduledTime, or stock', () async {
      final dbPath = p.join(tempDir.path, 'med_log_edit.db');
      await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);

      await DatabaseHelper.instance.insertMedicationSchedule(
        MedicationSchedule(
          name: 'Amlodipine',
          dosage: '5 mg',
          form: 'Tablet',
          rule: 'Sesudah Makan',
          times: const ['07:00'],
          stockCount: 10,
          createdAt: DateTime(2026, 11, 1),
        ),
      );
      final sched = (await DatabaseHelper.instance.getMedicationSchedules()).first;
      await DatabaseHelper.instance.toggleMedicationTaken(
        schedule: sched,
        scheduledTime: '07:00',
        dateKey: '2026-11-29',
      );

      final logsBefore = await DatabaseHelper.instance.getMedicationLogs();
      expect(logsBefore.length, 1);
      final log = logsBefore.first;
      expect(log.id, isNotNull);

      final corrected = DateTime(2026, 11, 29, 7, 12);
      await DatabaseHelper.instance.updateMedicationLogTakenAt(log.id!, corrected);

      final logsAfter = await DatabaseHelper.instance.getMedicationLogs();
      expect(logsAfter.length, 1);
      expect(logsAfter.first.takenAt, corrected);
      expect(logsAfter.first.scheduledTime, '07:00');
      expect(logsAfter.first.dateKey, '2026-11-29');

      final schedAfter = (await DatabaseHelper.instance.getMedicationSchedules()).first;
      expect(schedAfter.stockCount, 9);
    });
  });

  group('v1.1.7 NotificationService timezone & scheduling helpers', () {
    test('resolves IANA timezone names and Indonesian UTC offsets accurately', () {
      expect(
        NotificationService.resolveTimeZoneName(nativeTimeZone: 'Asia/Jakarta'),
        'Asia/Jakarta',
      );
      expect(
        NotificationService.resolveTimeZoneName(nativeTimeZone: 'Asia/Ujung_Pandang'),
        'Asia/Makassar',
      );
      expect(
        NotificationService.resolveTimeZoneName(
          nativeTimeZone: 'Invalid/Zone',
          localOffset: const Duration(hours: 7),
        ),
        'Asia/Jakarta',
      );
      expect(
        NotificationService.resolveTimeZoneName(
          nativeTimeZone: null,
          localOffset: const Duration(hours: 8),
        ),
        'Asia/Makassar',
      );
      expect(
        NotificationService.resolveTimeZoneName(
          nativeTimeZone: null,
          localOffset: const Duration(hours: 9),
        ),
        'Asia/Jayapura',
      );
    });

    test('computeNextScheduleDate schedules today if future and tomorrow if passed', () {
      NotificationService.ensureTimeZonesInitialized();
      final jakarta = tz.getLocation('Asia/Jakarta');
      final morning = tz.TZDateTime(jakarta, 2026, 11, 29, 7, 30);

      final upcoming = NotificationService.computeNextScheduleDate(morning, 8, 0);
      expect(upcoming.day, 29);
      expect(upcoming.hour, 8);
      expect(upcoming.minute, 0);

      final passed = NotificationService.computeNextScheduleDate(morning, 7, 0);
      expect(passed.day, 30);
      expect(passed.hour, 7);
      expect(passed.minute, 0);
    });
  });

  group('v1.1.7 PdfReportService custom date range', () {
    test('formats custom period labels, filenames, and builds valid PDF for custom range', () async {
      final dbPath = p.join(tempDir.path, 'pdf_custom.db');
      await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);

      expect(
        PdfReportService.buildFileName(
          startDate: DateTime(2026, 11, 1),
          endDate: DateTime(2026, 11, 29),
        ),
        'ringkasan_catat_sehat_20261101_20261129.pdf',
      );
      expect(
        PdfReportService.buildFileName(
          startDate: DateTime(2026, 11, 29),
          endDate: DateTime(2026, 11, 29),
        ),
        'ringkasan_catat_sehat_20261129.pdf',
      );
      // Swapped dates normalize cleanly
      expect(
        PdfReportService.buildFileName(
          startDate: DateTime(2026, 11, 29),
          endDate: DateTime(2026, 11, 1),
        ),
        'ringkasan_catat_sehat_20261101_20261129.pdf',
      );

      await DatabaseHelper.instance.saveProfile(
        const UserProfile(name: 'Pasien Custom', gender: Gender.male),
      );
      // Insert 25 BP records inside Nov 1..Nov 25 + 1 outside in Oct
      for (var d = 1; d <= 25; d++) {
        await DatabaseHelper.instance.insertBloodPressure(
          BloodPressureRecord(
            systolic: 120 + (d % 5),
            diastolic: 78,
            heartRate: 70,
            recordedAt: DateTime(2026, 11, d, 8, 0),
          ),
        );
      }
      await DatabaseHelper.instance.insertBloodPressure(
        BloodPressureRecord(
          systolic: 150,
          diastolic: 95,
          recordedAt: DateTime(2026, 10, 15, 8, 0),
        ),
      );

      final bytes = await PdfReportService.buildSummaryPdf(
        startDate: DateTime(2026, 11, 1),
        endDate: DateTime(2026, 11, 29),
      );
      expect(bytes.length, greaterThan(5000));
      expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
    });
  });

  group('v1.1.7 3-tab Navigation, ProfileTab PDF placement & SettingsTab', () {
    testWidgets('DashboardScreen renders 3 bottom tabs: Beranda, Profil, Pengaturan', (tester) async {
      final dbPath = p.join(tempDir.path, 'dash_tabs.db');
      await tester.runAsync(() async {
        await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
        await DatabaseHelper.instance.database;
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const DashboardScreen(checkUpdateOnInit: false),
        ),
      );
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump();
        if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
          break;
        }
      }

      expect(find.text('Beranda'), findsOneWidget);
      expect(find.text('Profil'), findsWidgets);
      expect(find.text('Pengaturan'), findsWidgets);

      // Unmount DashboardScreen cleanly before tearDown closes SQLite
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        await DatabaseHelper.instance.closeForTest();
      });
    });

    testWidgets('ProfileTab places PDF export card right below stats and above Identitas Ringkas', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: ProfileTab(
              profile: const UserProfile(name: 'Budi', gender: Gender.male),
              stats: const ProfileStats(totalRecords: 12, activeMedications: 2),
              onProfileUpdated: (_) async {},
            ),
          ),
        ),
      );

      final statsY = tester.getTopLeft(find.text('Total Catatan')).dy;
      final pdfY = tester.getTopLeft(find.text('Laporan PDF untuk Dokter')).dy;
      expect(pdfY, greaterThan(statsY));
      expect(find.text('Ekspor Ringkasan PDF untuk Dokter'), findsOneWidget);

      // Tap PDF export opens bottom sheet with Pilih Rentang Tanggal PDF
      await tester.ensureVisible(find.text('Ekspor Ringkasan PDF untuk Dokter'));
      await tester.tap(find.text('Ekspor Ringkasan PDF untuk Dokter'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih Rentang Tanggal PDF'), findsOneWidget);
    });

    testWidgets('SettingsTab displays Tampilan, Notifikasi, Kunci Aplikasi, Cadangan, and Pembaruan', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SettingsTab(
              profile: const UserProfile(name: 'Budi', gender: Gender.male),
              onProfileUpdated: (_) async {},
              onDataRestored: () async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tampilan & Aksesibilitas'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Notifikasi & Pengingat'), 250);
      expect(find.text('Notifikasi & Pengingat'), findsOneWidget);
      expect(find.text('Tes Notifikasi'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Kunci Aplikasi (Biometrik / PIN)'), 250);
      expect(find.text('Kunci Aplikasi (Biometrik / PIN)'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Cadangan Data (.catatsehat)'), 250);
      expect(find.text('Cadangan Data (.catatsehat)'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Catatan Rilis (Changelog)'), 250);
      expect(find.text('Cek Pembaruan Aplikasi'), findsOneWidget);
      expect(find.text('Catatan Rilis (Changelog)'), findsOneWidget);
    });

    testWidgets('ChangelogScreen shows v1.1.7 with Versi Terpasang', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const ChangelogScreen(currentVersion: '1.1.7'),
        ),
      );

      await tester.scrollUntilVisible(find.text('v1.1.7'), 300);
      expect(find.text('v1.1.7'), findsOneWidget);
      expect(find.text('Versi Terpasang'), findsOneWidget);
    });
  });
}
