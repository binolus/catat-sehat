import 'dart:io';
import 'package:catat_sehat/data/backup_service.dart';
import 'package:catat_sehat/data/database_helper.dart';
import 'package:catat_sehat/models/health_models.dart';
import 'package:catat_sehat/screens/changelog_screen.dart';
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
    tempDir = await Directory.systemTemp.createTemp('catat_sehat_fixes_');
  });

  tearDown(() async {
    await DatabaseHelper.instance.closeForTest();
    if (tempDir.existsSync()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('card_settings are isolated per family profile in schema v14', () async {
    final dbPath = p.join(tempDir.path, 'cards_v14.db');
    await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
    final db = DatabaseHelper.instance;

    final p1Id = await db.ensureActiveProfileId();
    final p1Cards = await db.getCardSettings(profileId: p1Id);
    final p1Updated = [
      p1Cards[1].copyWith(visible: false, sortOrder: 0),
      p1Cards[0].copyWith(visible: true, sortOrder: 1),
      ...p1Cards.skip(2),
    ];
    await db.saveCardSettings(p1Updated);

    final p2Id = await db.insertProfile(
      const FamilyProfile(name: 'Ibu', gender: Gender.female),
    );
    await db.setActiveProfileId(p2Id);
    final p2Cards = await db.getCardSettings(profileId: p2Id);
    final p2Updated = [
      p2Cards.last.copyWith(visible: false, sortOrder: 0),
      ...p2Cards.take(p2Cards.length - 1),
    ];
    await db.saveCardSettings(p2Updated);

    final reloadedP1 = await db.getCardSettings(profileId: p1Id);
    final reloadedP2 = await db.getCardSettings(profileId: p2Id);

    expect(reloadedP1.first.type, p1Updated.first.type);
    expect(reloadedP1.first.visible, isFalse);
    expect(reloadedP2.first.type, p2Updated.first.type);
    expect(reloadedP2.first.visible, isFalse);
    expect(reloadedP1.first.type, isNot(reloadedP2.first.type));
  });

  test('single-profile restore preserves other profiles and restores card_settings', () async {
    final dbPath = p.join(tempDir.path, 'single_restore.db');
    await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
    final db = DatabaseHelper.instance;

    final p1Id = await db.ensureActiveProfileId();
    await db.insertBloodPressure(
      BloodPressureRecord(
        systolic: 115,
        diastolic: 75,
        recordedAt: DateTime(2026, 6, 1, 8, 0),
      ),
      profileId: p1Id,
    );

    final p2Id = await db.insertProfile(
      const FamilyProfile(name: 'Ayah', gender: Gender.male),
    );
    await db.setActiveProfileId(p2Id);
    await db.insertBloodPressure(
      BloodPressureRecord(
        systolic: 142,
        diastolic: 90,
        recordedAt: DateTime(2026, 6, 2, 8, 0),
      ),
      profileId: p2Id,
    );

    final backupMap = {
      'app': 'Catat Sehat',
      'format': 'catatsehat',
      'schema_version': 14,
      'user_profile': [
        const UserProfile(name: 'Ayah Baru', gender: Gender.male).toMap(),
      ],
      'card_settings': [
        {'card_key': MetricCardType.bloodPressure.key, 'visible': 1, 'sort_order': 0},
        {'card_key': MetricCardType.bmi.key, 'visible': 0, 'sort_order': 1},
      ],
      'blood_pressure_records': [
        BloodPressureRecord(
          systolic: 128,
          diastolic: 82,
          recordedAt: DateTime(2026, 6, 3, 9, 0),
        ).toMap(),
      ],
    };

    await db.importBackupMap(backupMap, mode: RestoreMode.overwrite);

    // Profile 1 must remain completely untouched.
    final p1Bps = await db.getBloodPressureRecords(profileId: p1Id);
    expect(p1Bps.length, 1);
    expect(p1Bps.first.systolic, 115);

    // Profile 2 receives the restored data and card_settings without crashing.
    final p2Bps = await db.getBloodPressureRecords(profileId: p2Id);
    expect(p2Bps.length, 1);
    expect(p2Bps.first.systolic, 128);
    final p2Cards = await db.getCardSettings(profileId: p2Id);
    expect(p2Cards.first.type, MetricCardType.bloodPressure);

    // Merge mode also isolates dedup and inserts per active profile.
    await db.importBackupMap(
      {
        'app': 'Catat Sehat',
        'blood_pressure_records': [
          BloodPressureRecord(
            systolic: 115,
            diastolic: 75,
            recordedAt: DateTime(2026, 6, 1, 8, 0),
          ).toMap(),
        ],
      },
      mode: RestoreMode.merge,
    );
    final p2BpsAfterMerge = await db.getBloodPressureRecords(profileId: p2Id);
    expect(p2BpsAfterMerge.length, 2);
  });

  test('exportAllProfilesBackupMap and importBackupMap keep all profiles separated', () async {
    final srcPath = p.join(tempDir.path, 'all_src.db');
    await DatabaseHelper.instance.useCustomDbPathForTest(srcPath);
    final db = DatabaseHelper.instance;

    final p1Id = await db.ensureActiveProfileId();
    await db.saveProfile(
      const UserProfile(
        id: 1,
        name: 'Sari',
        gender: Gender.female,
        bpStandard: BpStandard.accAha,
      ),
    );
    await db.insertBloodPressure(
      BloodPressureRecord(
        systolic: 110,
        diastolic: 70,
        recordedAt: DateTime(2026, 6, 1, 7, 0),
      ),
      profileId: p1Id,
    );
    final sched1 = await db.insertMedicationSchedule(
      MedicationSchedule(
        name: 'Vitamin C',
        dosage: '500 mg',
        form: 'Tablet',
        rule: 'Sesudah makan',
        times: const ['08:00'],
        createdAt: DateTime(2026, 6, 1),
      ),
      profileId: p1Id,
    );

    final p2Id = await db.insertProfile(
      const FamilyProfile(name: 'Budi', gender: Gender.male),
    );
    await db.setActiveProfileId(p2Id);
    await db.insertBloodPressure(
      BloodPressureRecord(
        systolic: 145,
        diastolic: 92,
        recordedAt: DateTime(2026, 6, 2, 7, 0),
      ),
      profileId: p2Id,
    );
    final sched2 = await db.insertMedicationSchedule(
      MedicationSchedule(
        name: 'Metformin',
        dosage: '500 mg',
        form: 'Tablet',
        rule: 'Sesudah makan',
        times: const ['20:00'],
        createdAt: DateTime(2026, 6, 2),
      ),
      profileId: p2Id,
    );
    expect(sched1, isNot(sched2));

    final allBackup = await db.exportAllProfilesBackupMap();

    // Restore into a fresh database using overwrite mode.
    final dstPath = p.join(tempDir.path, 'all_dst.db');
    await db.useCustomDbPathForTest(dstPath);
    final overwriteRes =
        await db.importBackupMap(allBackup, mode: RestoreMode.overwrite);
    expect(overwriteRes.addedRecords, 2);

    final restoredProfiles = await db.getProfiles();
    expect(restoredProfiles.length, 2);
    final sari = restoredProfiles.firstWhere((p) => p.name == 'Sari');
    final budi = restoredProfiles.firstWhere((p) => p.name == 'Budi');

    final sariBps = await db.getBloodPressureRecords(profileId: sari.id);
    final budiBps = await db.getBloodPressureRecords(profileId: budi.id);
    expect(sariBps.map((e) => e.systolic).toList(), [110]);
    expect(budiBps.map((e) => e.systolic).toList(), [145]);

    final sariMeds = await db.getMedicationSchedules(profileId: sari.id);
    final budiMeds = await db.getMedicationSchedules(profileId: budi.id);
    expect(sariMeds.map((m) => m.name).toList(), ['Vitamin C']);
    expect(budiMeds.map((m) => m.name).toList(), ['Metformin']);

    // Verify sari's custom standard was restored.
    await db.setActiveProfileId(sari.id!);
    final sariProfile = await db.getProfile();
    expect(sariProfile.bpStandard, BpStandard.accAha);

    // Re-importing the same multi-profile backup in merge mode skips duplicates.
    final mergeRes =
        await db.importBackupMap(allBackup, mode: RestoreMode.merge);
    expect(mergeRes.addedRecords, 0);
    expect(mergeRes.skippedDuplicates, 2);
    expect((await db.getProfiles()).length, 2);
  });

  test('setActiveProfileId preserves last_notified_update_version', () async {
    final dbPath = p.join(tempDir.path, 'update_ver.db');
    await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
    final db = DatabaseHelper.instance;

    await db.ensureActiveProfileId();
    await db.setLastNotifiedUpdateVersion('1.2.2');
    expect(await db.getLastNotifiedUpdateVersion(), '1.2.2');

    final p2 = await db.insertProfile(
      const FamilyProfile(name: 'Adi', gender: Gender.male),
    );
    await db.setActiveProfileId(p2);

    expect(await db.getLastNotifiedUpdateVersion(), '1.2.2');
  });

  test('limit parameter returns newest records while getProfileStats counts all', () async {
    final dbPath = p.join(tempDir.path, 'limit_stats.db');
    await DatabaseHelper.instance.useCustomDbPathForTest(dbPath);
    final db = DatabaseHelper.instance;

    await db.insertBmi(
      BmiRecord(
        weightKg: 60,
        heightCm: 170,
        recordedAt: DateTime(2026, 6, 1, 8, 0),
      ),
    );
    await db.insertBmi(
      BmiRecord(
        weightKg: 62,
        heightCm: 170,
        recordedAt: DateTime(2026, 6, 5, 8, 0),
      ),
    );
    await db.insertBloodSugar(
      BloodSugarRecord(
        valueMgDl: 98,
        type: BloodSugarType.puasa,
        recordedAt: DateTime(2026, 6, 6, 7, 0),
      ),
    );

    final limitedBmi = await db.getBmiRecords(limit: 1);
    expect(limitedBmi.length, 1);
    expect(limitedBmi.first.weightKg, 62);

    final stats = await db.getProfileStats();
    expect(stats.totalRecords, 3);
    expect(stats.lastRecordedAt, DateTime(2026, 6, 6, 7, 0));
  });

  test('CatatSehatBackupCodec roundtrips via Isolate.run for plain and encrypted data', () async {
    final payload = {
      'app': 'Catat Sehat',
      'schema_version': 14,
      'bmi_records': [
        {'weight_kg': 65.0, 'height_cm': 170.0, 'recorded_at': 1700000000000},
      ],
    };

    final plainBytes = await CatatSehatBackupCodec.encode(payload);
    final plainDecoded = await CatatSehatBackupCodec.decode(plainBytes);
    expect(plainDecoded['schema_version'], 14);

    final encBytes =
        await CatatSehatBackupCodec.encode(payload, password: 'kunci-uji');
    final encDecoded =
        await CatatSehatBackupCodec.decode(encBytes, password: 'kunci-uji');
    expect((encDecoded['bmi_records'] as List).length, 1);
  });

  testWidgets('ChangelogScreen displays v1.2.2 as installed release', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.light(),
        home: const ChangelogScreen(currentVersion: '1.2.2'),
      ),
    );
    await tester.scrollUntilVisible(find.textContaining('v1.2.2'), 300);
    expect(find.textContaining('v1.2.2'), findsWidgets);
  });
}
