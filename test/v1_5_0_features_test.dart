import 'dart:io';
import 'package:catat_sehat/data/database_helper.dart';
import 'package:catat_sehat/data/health_connect_service.dart';
import 'package:catat_sehat/models/health_models.dart';
import 'package:catat_sehat/screens/bp_detail_screen.dart';
import 'package:catat_sehat/screens/health_connect_screen.dart';
import 'package:catat_sehat/screens/medication_screen.dart';
import 'package:catat_sehat/screens/settings_tab.dart';
import 'package:catat_sehat/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('catat_sehat_v150_');
  });

  tearDown(() async {
    await DatabaseHelper.instance.closeForTest();
    try {
      if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
    } catch (_) {}
  });

  group('v1.5.0 Pengingat Cadangan Berkala', () {
    test('Persists config, records last backup timestamp, and computes overdue accurately', () async {
      final dbPath = p.join(tempDir.path, 'backup_reminder.db');
      final db = DatabaseHelper.instance;
      await db.useCustomDbPathForTest(dbPath);

      final initial = await db.getBackupReminderConfig();
      expect(initial.enabled, isFalse);
      expect(initial.intervalDays, 30);
      expect(initial.lastBackupAt, isNull);

      await db.saveBackupReminderConfig(enabled: true, intervalDays: 14);
      final enabledCfg = await db.getBackupReminderConfig();
      expect(enabledCfg.enabled, isTrue);
      expect(enabledCfg.intervalDays, 14);
      expect(enabledCfg.isOverdue(), isTrue);

      final now = DateTime(2026, 12, 11, 10, 0);
      await db.recordBackupCompleted(now.subtract(const Duration(days: 5)));
      final recentCfg = await db.getBackupReminderConfig();
      expect(recentCfg.isOverdue(now), isFalse);
      expect(recentCfg.nextDueDate(now), now.add(const Duration(days: 9)));

      await db.recordBackupCompleted(now.subtract(const Duration(days: 20)));
      final overdueCfg = await db.getBackupReminderConfig();
      expect(overdueCfg.isOverdue(now), isTrue);
    });
  });

  group('v1.5.0 Android Health Connect Importer', () {
    test('Imports SpO2, Sleep & Heart Rate locally and deduplicates repeated syncs', () async {
      final dbPath = p.join(tempDir.path, 'hc_sync.db');
      final db = DatabaseHelper.instance;
      await db.useCustomDbPathForTest(dbPath);

      final t1 = DateTime(2026, 12, 10, 7, 30).millisecondsSinceEpoch;
      final t2 = DateTime(2026, 12, 11, 6, 45).millisecondsSinceEpoch;
      final raw = <String, dynamic>{
        'spo2': [
          {'percentage': 98.0, 'timeMs': t1},
          {'percentage': 97.5, 'timeMs': t2},
        ],
        'sleep': [
          {'durationMinutes': 450, 'startTimeMs': t1 - 450 * 60000, 'endTimeMs': t1},
        ],
        'heartRate': [
          {'bpm': 68, 'timeMs': t1},
          {'bpm': 72, 'timeMs': t2},
        ],
      };

      final first = await HealthConnectService.importRawData(raw, dbHelper: db);
      expect(first.spo2Imported, 2);
      expect(first.sleepImported, 1);
      expect(first.heartRateRead, 2);
      expect(first.latestHeartRateBpm, 72);
      expect(first.skippedDuplicates, 0);
      expect(await db.getHealthConnectLastSyncAt(), isNotNull);

      final second = await HealthConnectService.importRawData(raw, dbHelper: db);
      expect(second.spo2Imported, 0);
      expect(second.sleepImported, 0);
      expect(second.skippedDuplicates, 3);
    });
  });

  group('v1.5.0 UI Widgets', () {
    testWidgets('HealthConnectScreen renders status and range selector', (tester) async {
      final dbPath = p.join(tempDir.path, 'hc_ui.db');
      await tester.runAsync(() async {
        await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
        await DatabaseHelper.instance.database;
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const HealthConnectScreen(),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();

      expect(find.text('Android Health Connect'), findsOneWidget);
      expect(find.text('Rentang Data Sinkronisasi'), findsOneWidget);
      expect(find.text('14 Hari Terakhir'), findsOneWidget);
      expect(find.text('Panduan Singkat Hubungkan Smartwatch'), findsOneWidget);
    });

    testWidgets('SettingsTab displays Health Connect and Periodic Backup Reminder', (tester) async {
      final dbPath = p.join(tempDir.path, 'settings_v150.db');
      await tester.runAsync(() async {
        await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
        await DatabaseHelper.instance.database;
      });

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
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();

      await tester.scrollUntilVisible(
        find.text('Android Health Connect (Lokal)'),
        300,
      );
      expect(find.text('Android Health Connect (Lokal)'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Pengingat Cadangan Berkala'),
        300,
      );
      expect(find.text('Pengingat Cadangan Berkala'), findsOneWidget);
    });

    testWidgets('BpDetailScreen shows Mode HBPM alongside Tambah Data Baru at bottom', (tester) async {
      final dbPath = p.join(tempDir.path, 'bp_hbpm_bottom.db');
      await tester.runAsync(() async {
        await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
        await DatabaseHelper.instance.database;
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const BpDetailScreen(),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();

      expect(find.text('Mode HBPM'), findsOneWidget);
      expect(find.text('Tambah Data Baru'), findsOneWidget);
    });

    testWidgets('Catat Obat remembers previous medication and filters on typing "para"', (tester) async {
      final dbPath = p.join(tempDir.path, 'med_remember.db');
      await tester.runAsync(() async {
        await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
        await DatabaseHelper.instance.insertPrnMedicationLog(
          PrnMedicationLog(
            medicationName: 'Parasetamol',
            dosage: '500 mg',
            form: 'Tablet',
            reason: 'Pusing',
            dateKey: '2026-12-10',
            takenAt: DateTime(2026, 12, 10, 14, 0),
          ),
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const MedicationScreen(embedded: true),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();

      await tester.tap(find.text('Catat Obat'));
      await tester.pumpAndSettle();

      // v1.5.3: No chip clutter above input; suggestions appear only when typing
      expect(find.text('Obat yang Pernah Dicatat (1x klik)'), findsNothing);
      expect(find.text('Nama & Kekuatan Obat'), findsOneWidget);
      expect(find.text('Jumlah Minum'), findsOneWidget);

      await tester.enterText(find.byType(TextField).first, 'para');
      await tester.pump();
      expect(find.text('Pilih'), findsOneWidget);

      await tester.tap(find.text('Pilih'));
      await tester.pump();
      final nameField = tester.widget<TextField>(find.byType(TextField).first);
      expect(nameField.controller?.text, 'Parasetamol');
    });

    test('MedicationSchedule limited duration persists in DB v17 and computes active range accurately', () async {
      final dbPath = p.join(tempDir.path, 'med_duration_v17.db');
      final db = DatabaseHelper.instance;
      await db.useCustomDbPathForTest(dbPath);

      final start = DateTime(2026, 12, 15);
      final id = await db.insertMedicationSchedule(
        MedicationSchedule(
          name: 'Amoxicillin 500 mg',
          dosage: '1 kapsul',
          form: 'Kapsul',
          rule: 'Sesudah Makan',
          times: const ['07:00', '15:00', '23:00'],
          startDate: start,
          durationDays: 5,
          createdAt: start,
        ),
      );

      final loaded = (await db.getMedicationSchedules()).firstWhere((s) => s.id == id);
      expect(loaded.isLimitedDuration, isTrue);
      expect(loaded.durationDays, 5);
      expect(loaded.endDate, DateTime(2026, 12, 19));

      expect(loaded.isActiveOnDate(DateTime(2026, 12, 14)), isFalse);
      expect(loaded.isActiveOnDate(DateTime(2026, 12, 15)), isTrue);
      expect(loaded.dayProgressLabel(DateTime(2026, 12, 16)), 'Hari 2/5');
      expect(loaded.isActiveOnDate(DateTime(2026, 12, 19)), isTrue);
      expect(loaded.dayProgressLabel(DateTime(2026, 12, 19)), 'Hari 5/5');
      expect(loaded.isActiveOnDate(DateTime(2026, 12, 20)), isFalse);
      expect(loaded.isExpiredOn(DateTime(2026, 12, 20)), isTrue);
      expect(loaded.dayProgressLabel(DateTime(2026, 12, 20)), 'Selesai (5/5 hr)');
    });

    test('deleteMedicationSchedule preserves medication_logs by default and deletes when requested', () async {
      final dbPath = p.join(tempDir.path, 'med_delete_keep_logs.db');
      final db = DatabaseHelper.instance;
      await db.useCustomDbPathForTest(dbPath);

      final now = DateTime(2026, 12, 18, 8, 0);
      final id = await db.insertMedicationSchedule(
        MedicationSchedule(
          name: 'Kaditic 50 mg',
          dosage: '1 tablet',
          form: 'Tablet',
          rule: 'Sesudah Makan',
          times: const ['07:00', '19:00'],
          stockCount: 6,
          dosePerIntake: 1,
          createdAt: now,
        ),
      );
      final sched = (await db.getMedicationSchedules()).firstWhere((s) => s.id == id);
      await db.toggleMedicationTaken(
        schedule: sched,
        scheduledTime: '07:00',
        dateKey: '2026-12-18',
      );
      expect((await db.getMedicationLogs()).length, 1);

      // Default delete preserves medication_logs
      await db.deleteMedicationSchedule(id);
      expect((await db.getMedicationSchedules()).where((s) => s.id == id), isEmpty);
      expect((await db.getMedicationLogs()).length, 1);

      // Optional deleteLogs: true removes logs for that schedule
      final id2 = await db.insertMedicationSchedule(
        MedicationSchedule(
          name: 'Obat Tes',
          dosage: '1 tablet',
          form: 'Tablet',
          rule: 'Sesudah Makan',
          times: const ['08:00'],
          createdAt: now,
        ),
      );
      final sched2 = (await db.getMedicationSchedules()).firstWhere((s) => s.id == id2);
      await db.toggleMedicationTaken(
        schedule: sched2,
        scheduledTime: '08:00',
        dateKey: '2026-12-18',
      );
      expect((await db.getMedicationLogs()).length, 2);

      await db.deleteMedicationSchedule(id2, deleteLogs: true);
      expect((await db.getMedicationLogs()).length, 1);
    });

    testWidgets('MedicationScreen Jadwal tab shows Selesai button that deactivates schedule', (tester) async {
      final dbPath = p.join(tempDir.path, 'med_selesai_btn.db');
      final db = DatabaseHelper.instance;
      await tester.runAsync(() async {
        await db.useCustomDbPathForTest(dbPath);
        await db.insertMedicationSchedule(
          MedicationSchedule(
            name: 'Amoxicillin 500 mg',
            dosage: '1 kapsul',
            form: 'Kapsul',
            rule: 'Sesudah Makan',
            times: const ['07:00'],
            stockCount: 0,
            createdAt: DateTime(2026, 12, 18),
          ),
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const MedicationScreen(embedded: true),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await tester.pump();

      await tester.tap(find.text('Jadwal'));
      await tester.pumpAndSettle();

      expect(find.text('Selesai'), findsOneWidget);
      await tester.tap(find.text('Selesai'));
      await tester.pumpAndSettle();

      final schedules = await tester.runAsync(() => db.getMedicationSchedules());
      expect(schedules!.first.active, isFalse);
    });
  });
}
