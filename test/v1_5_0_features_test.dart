import 'dart:io';
import 'package:catat_sehat/data/database_helper.dart';
import 'package:catat_sehat/data/health_connect_service.dart';
import 'package:catat_sehat/data/ocr_health_parser.dart';
import 'package:catat_sehat/models/health_models.dart';
import 'package:catat_sehat/screens/health_connect_screen.dart';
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

  group('v1.5.0 OCR Offline Parser', () {
    test('Parses BP from slash, labeled, and stacked LCD monitor formats', () {
      final slash = OcrHealthParser.parseBloodPressure('TD: 128/82 mmHg Nadi 74');
      expect(slash, isNotNull);
      expect(slash!.systolic, 128);
      expect(slash.diastolic, 82);
      expect(slash.pulse, 74);

      final labeled = OcrHealthParser.parseBloodPressure('SYS 136\nDIA 88\nPUL 69');
      expect(labeled, isNotNull);
      expect(labeled!.systolic, 136);
      expect(labeled.diastolic, 88);
      expect(labeled.pulse, 69);

      final lcd = OcrHealthParser.parseBloodPressure('122\n79\n71');
      expect(lcd, isNotNull);
      expect(lcd!.systolic, 122);
      expect(lcd.diastolic, 79);
      expect(lcd.pulse, 71);
    });

    test('Parses lab sheet numbers with dot and comma decimals', () {
      const sample = '''
        Hasil Pemeriksaan Laboratorium
        Gula Darah Puasa : 104 mg/dL
        HbA1c : 6,2 %
        Kolesterol Total : 198 mg/dL
        LDL : 118 mg/dL
        HDL : 52 mg/dL
        Trigliserida : 140 mg/dL
        Asam Urat : 6,8 mg/dL
        SGOT : 24 U/L
        SGPT : 29 U/L
        Kreatinin : 0,95 mg/dL
      ''';
      final lab = OcrHealthParser.parseLabText(sample);
      expect(lab.isEmpty, isFalse);
      expect(lab.bloodSugar, 104);
      expect(lab.hba1c, 6.2);
      expect(lab.totalCholesterol, 198);
      expect(lab.ldl, 118);
      expect(lab.hdl, 52);
      expect(lab.triglycerides, 140);
      expect(lab.uricAcid, 6.8);
      expect(lab.sgot, 24);
      expect(lab.sgpt, 29);
      expect(lab.creatinine, 0.95);
      expect(lab.toSummaryRows().length, 10);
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
  });
}
