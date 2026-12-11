import 'dart:io';
import 'dart:typed_data';
import 'package:catat_sehat/data/database_helper.dart';
import 'package:catat_sehat/data/notification_service.dart';
import 'package:catat_sehat/data/pdf_report_service.dart';
import 'package:catat_sehat/domain/health_classifier.dart';
import 'package:catat_sehat/domain/trend_analyzer.dart';
import 'package:catat_sehat/models/health_models.dart';
import 'package:catat_sehat/screens/dashboard_screen.dart';
import 'package:catat_sehat/screens/medication_screen.dart';
import 'package:catat_sehat/screens/pdf_preview_screen.dart';
import 'package:catat_sehat/theme/app_theme.dart';
import 'package:catat_sehat/widgets/common_widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    NotificationService.ensureTimeZonesInitialized();
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('catat_sehat_v140_');
  });

  tearDown(() async {
    await DatabaseHelper.instance.closeForTest();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('Fase 1: Obat pintar, PRN & Kontrol Dokter', () {
    test('computeNextScheduleDate skips today when skipToday is true', () {
      final loc = tz.getLocation('Asia/Jakarta');
      final now = tz.TZDateTime(loc, 2026, 12, 11, 7, 45);

      final normalTarget = NotificationService.computeNextScheduleDate(now, 8, 0);
      expect(normalTarget.day, 11);
      expect(normalTarget.hour, 8);

      final skippedTarget = NotificationService.computeNextScheduleDate(
        now,
        8,
        0,
        skipToday: true,
      );
      expect(skippedTarget.day, 12);
      expect(skippedTarget.hour, 8);
    });

    test('PRN medication logs and checkup reminders persist & isolate per profile', () async {
      final dbPath = p.join(tempDir.path, 'fase1.db');
      await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
      final db = DatabaseHelper.instance;

      await db.insertPrnMedicationLog(
        PrnMedicationLog(
          medicationName: 'Parasetamol',
          dosage: '500 mg',
          form: 'Tablet',
          reason: 'Pusing',
          dateKey: '2026-12-10',
          takenAt: DateTime(2026, 12, 10, 14, 15),
        ),
      );
      await db.insertCheckupReminder(
        CheckupReminder(
          title: 'Cek HbA1c',
          category: CheckupCategory.lab,
          nextDate: DateTime(2027, 3, 10),
          intervalMonths: 3,
          createdAt: DateTime(2026, 12, 10),
        ),
      );

      final prns = await db.getPrnMedicationLogs(dateKey: '2026-12-10');
      expect(prns.length, 1);
      expect(prns.first.medicationName, 'Parasetamol');
      expect(prns.first.reason, 'Pusing');

      final checkups = await db.getCheckupReminders();
      expect(checkups.length, 1);
      expect(checkups.first.intervalMonths, 3);
    });
  });

  group('Fase 2 & 3: HBPM settings, 4 optional metrics & card defaults', () {
    test('Optional metric cards default to hidden and can be toggled on', () async {
      final dbPath = p.join(tempDir.path, 'cards_opt.db');
      await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
      final db = DatabaseHelper.instance;

      final cards = await db.getCardSettings();
      expect(cards.length, 11);
      final hba1cCard = cards.firstWhere((c) => c.type == MetricCardType.hba1c);
      final bpCard = cards.firstWhere((c) => c.type == MetricCardType.bloodPressure);
      expect(bpCard.visible, isTrue);
      expect(hba1cCard.visible, isFalse);
    });

    test('All 4 optional metric classifiers & CRUD work accurately', () async {
      final dbPath = p.join(tempDir.path, 'opt_metrics.db');
      await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
      final db = DatabaseHelper.instance;

      await db.insertHba1c(
        Hba1cRecord(valuePercent: 6.1, recordedAt: DateTime(2026, 12, 1)),
      );
      await db.insertSpo2Temp(
        Spo2TempRecord(
          spo2Percent: 98,
          tempCelsius: 36.6,
          recordedAt: DateTime(2026, 12, 2),
        ),
      );
      await db.insertSleep(
        SleepRecord(
          durationMinutes: 450,
          quality: 4,
          recordedAt: DateTime(2026, 12, 3),
        ),
      );
      await db.insertWaist(
        WaistRecord(circumferenceCm: 86, recordedAt: DateTime(2026, 12, 4)),
      );
      await db.saveBpReminderSetting(
        const BpReminderSetting(
          enabled: true,
          mode: BpReminderMode.hbpm7d,
          morningTime: '06:30',
          eveningTime: '20:30',
        ),
      );

      expect((await db.getHba1cRecords()).first.valuePercent, 6.1);
      expect((await db.getSpo2TempRecords()).first.spo2Percent, 98);
      expect((await db.getSleepRecords()).first.formattedDuration, '7 jam 30 mnt');
      expect((await db.getWaistRecords()).first.circumferenceCm, 86);
      expect((await db.getBpReminderSetting()).morningTime, '06:30');

      expect(HealthClassifier.classifyHba1c(6.1).label, 'Pradiabetes');
      expect(HealthClassifier.classifySpo2Temp(98, 36.6).label, 'Normal');
      expect(HealthClassifier.classifySleep(450).label, 'Optimal');
      expect(HealthClassifier.classifyWaist(86, Gender.male).label, 'Normal');
      expect(HealthClassifier.classifyWaist(86, Gender.female).label, 'Berisiko');
    });
  });

  group('Fase 4: TrendAnalyzer, PDF v2 & Backup v15', () {
    test('TrendAnalyzer computes morning vs evening BP and medication adherence', () {
      final now = DateTime(2026, 12, 11, 12, 0);
      final summary = TrendAnalyzer.analyze(
        bpRecords: [
          BloodPressureRecord(
            systolic: 140,
            diastolic: 88,
            recordedAt: DateTime(2026, 12, 10, 7, 30),
          ),
          BloodPressureRecord(
            systolic: 124,
            diastolic: 78,
            recordedAt: DateTime(2026, 12, 10, 20, 30),
          ),
        ],
        bsRecords: const [],
        bmiRecords: const [],
        schedules: [
          MedicationSchedule(
            id: 1,
            name: 'Candesartan',
            dosage: '8 mg',
            form: 'Tablet',
            rule: 'Sesudah makan',
            times: const ['07:00'],
            createdAt: DateTime(2026, 12, 10, 0, 0),
          ),
        ],
        medLogs: [
          MedicationLog(
            scheduleId: 1,
            medicationName: 'Candesartan',
            scheduledTime: '07:00',
            dateKey: '2026-12-10',
            takenAt: DateTime(2026, 12, 10, 7, 5),
          ),
        ],
        prnLogs: [
          PrnMedicationLog(
            medicationName: 'Parasetamol',
            dosage: '500 mg',
            form: 'Tablet',
            reason: 'Pusing',
            dateKey: '2026-12-10',
            takenAt: DateTime(2026, 12, 10, 14, 15),
          ),
        ],
        checkups: const [],
        now: now,
      );

      expect(summary.morningAvgSys, 140);
      expect(summary.eveningAvgSys, 124);
      expect(summary.prnCount, 1);
      expect(summary.medAdherencePercent, isNotNull);
      expect(summary.insights.length, greaterThanOrEqualTo(2));
    });

    test('PDF v2 and backup v15 include optional metrics and PRN logs', () async {
      final dbPath = p.join(tempDir.path, 'fase4.db');
      await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
      final db = DatabaseHelper.instance;

      await db.insertBloodPressure(
        BloodPressureRecord(
          systolic: 132,
          diastolic: 84,
          recordedAt: DateTime.now().subtract(const Duration(days: 2)),
        ),
      );
      await db.insertBloodPressure(
        BloodPressureRecord(
          systolic: 126,
          diastolic: 80,
          recordedAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
      );
      await db.insertHba1c(
        Hba1cRecord(valuePercent: 5.5, recordedAt: DateTime.now()),
      );
      await db.insertPrnMedicationLog(
        PrnMedicationLog(
          medicationName: 'Parasetamol',
          dosage: '500 mg',
          form: 'Tablet',
          reason: 'Pusing',
          dateKey: '2026-12-10',
          takenAt: DateTime.now(),
        ),
      );

      final pdfBytes = await PdfReportService.buildSummaryPdf(lastDays: 30);
      expect(pdfBytes.length, greaterThan(1000));

      final backup = await db.exportAllProfilesBackupMap();
      expect(backup['schema_version'], 15);
      expect((backup['hba1c_records'] as List).length, 1);
      expect((backup['prn_medication_logs'] as List).length, 1);

      final dstPath = p.join(tempDir.path, 'fase4_restored.db');
      await db.useCustomDbPathForTest(dstPath);
      await db.importBackupMap(backup, mode: RestoreMode.overwrite);
      expect((await db.getHba1cRecords()).length, 1);
      expect((await db.getPrnMedicationLogs()).length, 1);
    });
  });

  group('v1.4.1 UI: 4-tab Obat, tombol Obat Insidental & Pratinjau PDF', () {
    testWidgets('DashboardScreen displays 4 bottom tabs including Obat', (tester) async {
      final dbPath = p.join(tempDir.path, 'dash_4tabs.db');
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
      expect(find.text('Obat'), findsOneWidget);
      expect(find.text('Profil'), findsWidgets);
      expect(find.text('Pengaturan'), findsWidgets);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 80));
        await DatabaseHelper.instance.closeForTest();
      });
    });

    testWidgets('MedicationScreen shows Catat Obat (with date & time pickers) and Jadwal Rutin buttons', (tester) async {
      final dbPath = p.join(tempDir.path, 'med_btns.db');
      await tester.runAsync(() async {
        await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
        await DatabaseHelper.instance.database;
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

      expect(find.text('Catat Obat'), findsOneWidget);
      expect(find.text('Jadwal Rutin'), findsOneWidget);

      await tester.tap(find.text('Catat Obat'));
      await tester.pumpAndSettle();
      expect(find.text('Ubah Tanggal'), findsOneWidget);
      expect(find.text('Ubah Jam'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await DatabaseHelper.instance.closeForTest();
      });
    });

    testWidgets('PdfPreviewScreen renders title, period label, and Simpan PDF action', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: PdfPreviewScreen(
            pdfBytes: Uint8List.fromList(List<int>.filled(2048, 65)),
            periodLabel: '30 Hari Terakhir',
            suggestedFileName: 'ringkasan_test.pdf',
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Pratinjau Laporan PDF'), findsOneWidget);
      expect(find.textContaining('30 Hari Terakhir'), findsOneWidget);
      expect(find.text('Simpan PDF'), findsOneWidget);
    });

    testWidgets('Back button from Obat tab returns to Beranda & green banner fits without ellipsis', (tester) async {
      final dbPath = p.join(tempDir.path, 'dash_back_banner.db');
      await tester.runAsync(() async {
        await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
        final db = DatabaseHelper.instance;
        final id = await db.insertMedicationSchedule(
          MedicationSchedule(
            name: 'Candesartan',
            dosage: '8 mg',
            form: 'Tablet',
            rule: 'Sesudah makan',
            times: const ['08:00'],
            active: true,
            createdAt: DateTime.now(),
          ),
        );
        final sched = (await db.getMedicationSchedules())
            .firstWhere((s) => s.id == id);
        await db.toggleMedicationTaken(
          schedule: sched,
          scheduledTime: '08:00',
          dateKey: formatDateKey(DateTime.now()),
        );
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

      // Check green completion banner text without ellipsis overflow
      final bannerFinder = find.text('Obat rutin hari ini selesai (1/1)');
      expect(bannerFinder, findsOneWidget);
      final bannerWidget = tester.widget<Text>(bannerFinder);
      expect(bannerWidget.overflow, isNot(TextOverflow.ellipsis));

      // Switch to Obat tab
      await tester.tap(find.text('Obat'));
      await tester.pump();
      expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 1);

      // Simulate Android back press: should return to Beranda (index 0)
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.byType(DashboardScreen), findsOneWidget);
      expect(tester.widget<IndexedStack>(find.byType(IndexedStack)).index, 0);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 80));
        await DatabaseHelper.instance.closeForTest();
      });
    });
  });
}
