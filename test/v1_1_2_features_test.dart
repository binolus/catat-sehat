import 'dart:io';
import 'package:catat_sehat/data/database_helper.dart';
import 'package:catat_sehat/data/pdf_report_service.dart';
import 'package:catat_sehat/domain/health_classifier.dart';
import 'package:catat_sehat/models/health_models.dart';
import 'package:catat_sehat/widgets/common_widgets.dart';
import 'package:flutter_test/flutter_test.dart';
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
    tempDir = await Directory.systemTemp.createTemp('catat_sehat_test_');
  });

  tearDown(() async {
    await DatabaseHelper.instance.closeForTest();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  group('SQLite v7 -> v8 migration', () {
    test('upgrades v7 database preserving data and adding v8 columns', () async {
      final dbPath = p.join(tempDir.path, 'migrate_v7.db');
      final v7Db = await databaseFactory.openDatabase(
        dbPath,
        options: OpenDatabaseOptions(
          version: 7,
          onCreate: (db, version) async {
            await db.execute('''
              CREATE TABLE user_profile (
                id INTEGER PRIMARY KEY CHECK (id = 1),
                name TEXT NOT NULL,
                gender TEXT NOT NULL,
                birth_date INTEGER,
                photo_path TEXT,
                app_lock_enabled INTEGER NOT NULL DEFAULT 0,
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
              'name': 'Budi Lama',
              'gender': 'male',
              'app_lock_enabled': 1,
            });
            await db.execute('''
              CREATE TABLE medication_schedules (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                dosage TEXT NOT NULL,
                form TEXT NOT NULL,
                rule TEXT NOT NULL,
                times_csv TEXT NOT NULL,
                notes TEXT,
                active INTEGER NOT NULL DEFAULT 1,
                created_at INTEGER NOT NULL
              )
            ''');
            await db.insert('medication_schedules', {
              'name': 'Amlodipine',
              'dosage': '5 mg',
              'form': 'Tablet',
              'rule': 'Sesudah makan',
              'times_csv': '08:00',
              'active': 1,
              'created_at': DateTime(2026, 1, 1).millisecondsSinceEpoch,
            });
          },
        ),
      );
      await v7Db.close();

      await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
      final profile = await DatabaseHelper.instance.getProfile();
      expect(profile.name, 'Budi Lama');
      expect(profile.appLockEnabled, isTrue);
      expect(profile.themeMode, AppThemeMode.system);
      expect(profile.largeTextEnabled, isFalse);
      expect(profile.highContrastEnabled, isFalse);

      final meds = await DatabaseHelper.instance.getMedicationSchedules();
      expect(meds.length, 1);
      expect(meds.first.name, 'Amlodipine');
      expect(meds.first.stockCount, isNull);
      expect(meds.first.dosePerIntake, 1);
      expect(meds.first.lowStockThreshold, 5);
    });
  });

  group('Edit (update*) CRUD for all 7 health metrics', () {
    test('updates existing records in-place for all 7 metrics', () async {
      final dbPath = p.join(tempDir.path, 'crud_v8.db');
      await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
      final t1 = DateTime(2026, 3, 10, 7, 30);
      final t2 = DateTime(2026, 3, 10, 8, 15);

      // 1. BMI
      final bmiId = await DatabaseHelper.instance.insertBmi(
        BmiRecord(weightKg: 72.0, heightCm: 170.0, recordedAt: t1, notes: 'Typo'),
      );
      await DatabaseHelper.instance.updateBmi(
        BmiRecord(
          id: bmiId,
          weightKg: 68.5,
          heightCm: 170.0,
          recordedAt: t2,
          notes: 'Pagi sebelum sarapan',
        ),
      );
      final bmis = await DatabaseHelper.instance.getBmiRecords();
      expect(bmis.length, 1);
      expect(bmis.first.id, bmiId);
      expect(bmis.first.weightKg, 68.5);
      expect(bmis.first.notes, 'Pagi sebelum sarapan');

      // 2. Blood Pressure
      final bpId = await DatabaseHelper.instance.insertBloodPressure(
        BloodPressureRecord(
          systolic: 145,
          diastolic: 90,
          heartRate: 80,
          recordedAt: t1,
        ),
      );
      await DatabaseHelper.instance.updateBloodPressure(
        BloodPressureRecord(
          id: bpId,
          systolic: 122,
          diastolic: 78,
          heartRate: 70,
          recordedAt: t2,
          notes: 'Lengan kiri',
        ),
      );
      final bps = await DatabaseHelper.instance.getBloodPressureRecords();
      expect(bps.length, 1);
      expect(bps.first.systolic, 122);
      expect(bps.first.heartRate, 70);
      expect(bps.first.notes, 'Lengan kiri');

      // 3. Blood Sugar
      final bsId = await DatabaseHelper.instance.insertBloodSugar(
        BloodSugarRecord(
          valueMgDl: 180,
          type: BloodSugarType.sewaktu,
          recordedAt: t1,
        ),
      );
      await DatabaseHelper.instance.updateBloodSugar(
        BloodSugarRecord(
          id: bsId,
          valueMgDl: 94,
          type: BloodSugarType.puasa,
          recordedAt: t2,
          notes: 'Puasa 10 jam',
        ),
      );
      final bss = await DatabaseHelper.instance.getBloodSugarRecords();
      expect(bss.length, 1);
      expect(bss.first.valueMgDl, 94);
      expect(bss.first.type, BloodSugarType.puasa);

      // 4. Cholesterol
      final cholId = await DatabaseHelper.instance.insertCholesterol(
        CholesterolRecord(totalMgDl: 240, ldlMgDl: 160, recordedAt: t1),
      );
      await DatabaseHelper.instance.updateCholesterol(
        CholesterolRecord(
          id: cholId,
          totalMgDl: 185,
          ldlMgDl: 105,
          hdlMgDl: 54,
          triglyceridesMgDl: 120,
          recordedAt: t2,
          notes: 'Lab prodi',
        ),
      );
      final chols = await DatabaseHelper.instance.getCholesterolRecords();
      expect(chols.length, 1);
      expect(chols.first.totalMgDl, 185);
      expect(chols.first.hdlMgDl, 54);

      // 5. Uric Acid
      final uaId = await DatabaseHelper.instance.insertUricAcid(
        UricAcidRecord(valueMgDl: 8.4, recordedAt: t1),
      );
      await DatabaseHelper.instance.updateUricAcid(
        UricAcidRecord(
          id: uaId,
          valueMgDl: 5.9,
          recordedAt: t2,
          notes: 'Cek ulang',
        ),
      );
      final uas = await DatabaseHelper.instance.getUricAcidRecords();
      expect(uas.length, 1);
      expect(uas.first.valueMgDl, 5.9);

      // 6. Liver
      final liverId = await DatabaseHelper.instance.insertLiver(
        LiverRecord(sgot: 50, sgpt: 60, recordedAt: t1),
      );
      await DatabaseHelper.instance.updateLiver(
        LiverRecord(id: liverId, sgot: 22, sgpt: 26, recordedAt: t2),
      );
      final livers = await DatabaseHelper.instance.getLiverRecords();
      expect(livers.length, 1);
      expect(livers.first.sgot, 22);
      expect(livers.first.sgpt, 26);

      // 7. Kidney
      final kidneyId = await DatabaseHelper.instance.insertKidney(
        KidneyRecord(ureum: 55, creatinine: 1.6, recordedAt: t1),
      );
      await DatabaseHelper.instance.updateKidney(
        KidneyRecord(id: kidneyId, ureum: 28, creatinine: 0.9, recordedAt: t2),
      );
      final kidneys = await DatabaseHelper.instance.getKidneyRecords();
      expect(kidneys.length, 1);
      expect(kidneys.first.ureum, 28);
      expect(kidneys.first.creatinine, 0.9);
    });
  });

  group('Medication stock decrement, low-stock alert & refill', () {
    test('decrements stock on taken, restores on untoggle, and refills', () async {
      final dbPath = p.join(tempDir.path, 'med_stock.db');
      await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);

      final id = await DatabaseHelper.instance.insertMedicationSchedule(
        MedicationSchedule(
          name: 'Metformin',
          dosage: '500 mg',
          form: 'Tablet',
          rule: 'Sesudah makan',
          times: const ['08:00', '20:00'],
          stockCount: 6,
          dosePerIntake: 2,
          lowStockThreshold: 4,
          createdAt: DateTime(2026, 5, 1),
        ),
      );
      final sched = (await DatabaseHelper.instance.getMedicationSchedules()).first;
      expect(sched.id, id);
      expect(sched.isLowStock, isFalse);

      // Mark taken -> 6 - 2 = 4 (reaches lowStockThreshold 4)
      final takeRes = await DatabaseHelper.instance.toggleMedicationTaken(
        schedule: sched,
        scheduledTime: '08:00',
        dateKey: '2026-05-02',
      );
      expect(takeRes.taken, isTrue);
      expect(takeRes.remainingStock, 4);
      expect(takeRes.isLowStock, isTrue);

      // Untoggle -> restores 4 + 2 = 6
      final undoRes = await DatabaseHelper.instance.toggleMedicationTaken(
        schedule: sched,
        scheduledTime: '08:00',
        dateKey: '2026-05-02',
      );
      expect(undoRes.taken, isFalse);
      expect(undoRes.remainingStock, 6);
      expect(undoRes.isLowStock, isFalse);

      // Refill +30 -> 36
      await DatabaseHelper.instance.refillMedicationStock(id, 30);
      final updated = (await DatabaseHelper.instance.getMedicationSchedules()).first;
      expect(updated.stockCount, 36);
    });
  });

  group('Backup RestoreMode.merge vs RestoreMode.overwrite', () {
    test('merge deduplicates existing records and remaps medication logs', () async {
      final dbPath = p.join(tempDir.path, 'restore_merge.db');
      await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);

      final tShared = DateTime(2026, 4, 1, 8, 0);
      final tLocalOnly = DateTime(2026, 4, 2, 8, 0);
      final tBackupOnly = DateTime(2026, 4, 3, 8, 0);

      await DatabaseHelper.instance.saveProfile(
        const UserProfile(name: 'Profil Lokal', gender: Gender.male),
      );
      await DatabaseHelper.instance.insertBloodPressure(
        BloodPressureRecord(
          systolic: 120,
          diastolic: 80,
          heartRate: 72,
          recordedAt: tShared,
          notes: 'Pagi',
        ),
      );
      await DatabaseHelper.instance.insertBloodPressure(
        BloodPressureRecord(
          systolic: 118,
          diastolic: 76,
          heartRate: 70,
          recordedAt: tLocalOnly,
        ),
      );
      final localMedId = await DatabaseHelper.instance.insertMedicationSchedule(
        MedicationSchedule(
          name: 'Vitamin D',
          dosage: '1000 IU',
          form: 'Kapsul',
          rule: 'Sesudah makan',
          times: const ['08:00'],
          createdAt: tShared,
        ),
      );

      final backupMap = {
        'app': 'Catat Sehat',
        'schema_version': 8,
        'user_profile': [
          const UserProfile(name: 'Profil Backup', gender: Gender.female).toMap(),
        ],
        'blood_pressure_records': [
          BloodPressureRecord(
            id: 99,
            systolic: 120,
            diastolic: 80,
            heartRate: 72,
            recordedAt: tShared,
            notes: 'Pagi',
          ).toMap(),
          BloodPressureRecord(
            id: 100,
            systolic: 132,
            diastolic: 84,
            heartRate: 75,
            recordedAt: tBackupOnly,
          ).toMap(),
        ],
        'medication_schedules': [
          MedicationSchedule(
            id: 50,
            name: 'Vitamin D',
            dosage: '1000 IU',
            form: 'Kapsul',
            rule: 'Sesudah makan',
            times: const ['08:00'],
            createdAt: tShared,
          ).toMap(),
          MedicationSchedule(
            id: 51,
            name: 'Omega 3',
            dosage: '1000 mg',
            form: 'Kapsul',
            rule: 'Sesudah makan',
            times: const ['20:00'],
            stockCount: 20,
            createdAt: tBackupOnly,
          ).toMap(),
        ],
        'medication_logs': [
          MedicationLog(
            id: 200,
            scheduleId: 50,
            medicationName: 'Vitamin D',
            scheduledTime: '08:00',
            dateKey: '2026-04-01',
            takenAt: tShared,
          ).toMap(),
          MedicationLog(
            id: 201,
            scheduleId: 51,
            medicationName: 'Omega 3',
            scheduledTime: '20:00',
            dateKey: '2026-04-03',
            takenAt: tBackupOnly,
          ).toMap(),
        ],
      };

      final mergeResult = await DatabaseHelper.instance.importBackupMap(
        backupMap,
        mode: RestoreMode.merge,
      );
      expect(mergeResult.mode, RestoreMode.merge);
      expect(mergeResult.addedRecords, 1); // 1 new BP record
      expect(mergeResult.skippedDuplicates, 1); // 1 duplicate BP record

      // Profile preserved in merge mode
      final profileAfterMerge = await DatabaseHelper.instance.getProfile();
      expect(profileAfterMerge.name, 'Profil Lokal');

      // 3 unique BP records (shared + localOnly + backupOnly)
      final bps = await DatabaseHelper.instance.getBloodPressureRecords();
      expect(bps.length, 3);

      // 2 unique medication schedules & logs remapped to valid IDs
      final meds = await DatabaseHelper.instance.getMedicationSchedules();
      expect(meds.length, 2);
      final omega = meds.firstWhere((m) => m.name == 'Omega 3');
      final logs = await DatabaseHelper.instance.getMedicationLogs();
      expect(logs.length, 2);
      expect(logs.any((l) => l.scheduleId == localMedId && l.dateKey == '2026-04-01'), isTrue);
      expect(logs.any((l) => l.scheduleId == omega.id && l.dateKey == '2026-04-03'), isTrue);

      // Now test overwrite mode replaces everything
      final overwriteResult = await DatabaseHelper.instance.importBackupMap(
        backupMap,
        mode: RestoreMode.overwrite,
      );
      expect(overwriteResult.mode, RestoreMode.overwrite);
      final profileAfterOverwrite = await DatabaseHelper.instance.getProfile();
      expect(profileAfterOverwrite.name, 'Profil Backup');
      final bpsAfterOverwrite = await DatabaseHelper.instance.getBloodPressureRecords();
      expect(bpsAfterOverwrite.length, 2);
    });
  });

  group('History search/filter & PDF Doctor Report', () {
    test('matchesHistoryFilter filters by query and status accurately', () {
      final normalSt = HealthClassifier.classifyBloodPressure(118, 76);
      final highSt = HealthClassifier.classifyBloodPressure(152, 96);
      final dt = DateTime(2026, 5, 12, 7, 30);

      expect(
        matchesHistoryFilter(
          query: 'setelah olahraga',
          statusFilter: HistoryStatusFilter.all,
          status: highSt,
          recordedAt: dt,
          notes: 'Setelah olahraga pagi',
        ),
        isTrue,
      );
      expect(
        matchesHistoryFilter(
          query: '',
          statusFilter: HistoryStatusFilter.normal,
          status: highSt,
          recordedAt: dt,
          notes: null,
        ),
        isFalse,
      );
      expect(
        matchesHistoryFilter(
          query: '',
          statusFilter: HistoryStatusFilter.attention,
          status: highSt,
          recordedAt: dt,
          notes: null,
        ),
        isTrue,
      );
      expect(
        matchesHistoryFilter(
          query: '118/76',
          statusFilter: HistoryStatusFilter.normal,
          status: normalSt,
          recordedAt: dt,
          notes: null,
          extraSearchText: '118/76',
        ),
        isTrue,
      );
    });

    test('PdfReportService builds valid Unicode PDF bytes across all metrics', () async {
      final dbPath = p.join(tempDir.path, 'pdf_report.db');
      await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
      final now = DateTime.now();

      await DatabaseHelper.instance.saveProfile(
        const UserProfile(name: 'Pasien Uji', gender: Gender.male),
      );
      await DatabaseHelper.instance.insertBmi(
        BmiRecord(weightKg: 68, heightCm: 170, recordedAt: now),
      );
      await DatabaseHelper.instance.insertBloodPressure(
        BloodPressureRecord(
          systolic: 124,
          diastolic: 80,
          heartRate: 72,
          recordedAt: now,
          notes: 'Pagi duduk tenang',
        ),
      );
      await DatabaseHelper.instance.insertBloodSugar(
        BloodSugarRecord(
          valueMgDl: 96,
          type: BloodSugarType.puasa,
          recordedAt: now,
        ),
      );
      await DatabaseHelper.instance.insertCholesterol(
        CholesterolRecord(
          totalMgDl: 192,
          ldlMgDl: 112,
          hdlMgDl: 52,
          triglyceridesMgDl: 130,
          recordedAt: now,
        ),
      );
      await DatabaseHelper.instance.insertUricAcid(
        UricAcidRecord(valueMgDl: 6.2, recordedAt: now),
      );
      await DatabaseHelper.instance.insertLiver(
        LiverRecord(sgot: 24, sgpt: 29, recordedAt: now),
      );
      await DatabaseHelper.instance.insertKidney(
        KidneyRecord(ureum: 26, creatinine: 0.95, recordedAt: now),
      );
      await DatabaseHelper.instance.insertMedicationSchedule(
        MedicationSchedule(
          name: 'Amlodipine',
          dosage: '5 mg',
          form: 'Tablet',
          rule: 'Sesudah makan',
          times: const ['08:00'],
          stockCount: 14,
          createdAt: now,
        ),
      );

      final bytes = await PdfReportService.buildSummaryPdf(lastDays: 90);
      expect(bytes.length, greaterThan(5000));
      final header = String.fromCharCodes(bytes.sublist(0, 5));
      expect(header, '%PDF-');
    });
  });
}
