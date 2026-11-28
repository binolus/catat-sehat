import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../models/health_models.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  DatabaseHelper._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final dir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(dir.path, 'catat_sehat.db');

    return databaseFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 7,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
      ),
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createV2Tables(db);
      final existing = await db.query('card_settings');
      final existingKeys =
          existing.map((r) => r['card_key'] as String? ?? '').toSet();
      var nextOrder = existing.length;
      for (final card in [MetricCardType.liver, MetricCardType.kidney]) {
        if (!existingKeys.contains(card.key)) {
          await db.insert('card_settings', {
            'card_key': card.key,
            'visible': 1,
            'sort_order': nextOrder++,
          });
        }
      }
    }
    if (oldVersion < 3) {
      await db.execute(
        "ALTER TABLE user_profile ADD COLUMN liver_standard TEXT NOT NULL DEFAULT 'ifcc_diasys'",
      );
      await db.execute(
        "ALTER TABLE user_profile ADD COLUMN kidney_standard TEXT NOT NULL DEFAULT 'kemenkes_rs'",
      );
    }
    if (oldVersion < 4) {
      await db.execute(
        "ALTER TABLE user_profile ADD COLUMN bmi_standard TEXT NOT NULL DEFAULT 'kemenkes'",
      );
      await db.execute(
        "ALTER TABLE user_profile ADD COLUMN bp_standard TEXT NOT NULL DEFAULT 'kemenkes_esc'",
      );
      await db.execute(
        "ALTER TABLE user_profile ADD COLUMN bs_standard TEXT NOT NULL DEFAULT 'perkeni_ada'",
      );
      await db.execute(
        "ALTER TABLE user_profile ADD COLUMN chol_standard TEXT NOT NULL DEFAULT 'kemenkes_atp3'",
      );
      await db.execute(
        "ALTER TABLE user_profile ADD COLUMN uric_standard TEXT NOT NULL DEFAULT 'kemenkes_rsup'",
      );
    }
    if (oldVersion < 5) {
      await db.execute('ALTER TABLE cholesterol_records ADD COLUMN ldl_mg_dl REAL');
      await db.execute('ALTER TABLE cholesterol_records ADD COLUMN hdl_mg_dl REAL');
      await db.execute(
          'ALTER TABLE cholesterol_records ADD COLUMN triglycerides_mg_dl REAL');
    }
    if (oldVersion < 6) {
      await db.execute('ALTER TABLE user_profile ADD COLUMN photo_path TEXT');
    }
    if (oldVersion < 7) {
      await db.execute(
        'ALTER TABLE user_profile ADD COLUMN app_lock_enabled INTEGER NOT NULL DEFAULT 0',
      );
    }
  }

  Future<void> _createV2Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS liver_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sgot REAL,
        sgpt REAL,
        recorded_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS kidney_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ureum REAL,
        creatinine REAL,
        recorded_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE user_profile (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        gender TEXT NOT NULL,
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

    await db.execute('''
      CREATE TABLE card_settings (
        card_key TEXT PRIMARY KEY,
        visible INTEGER NOT NULL,
        sort_order INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE bmi_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        weight_kg REAL NOT NULL,
        height_cm REAL NOT NULL,
        recorded_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE blood_pressure_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        systolic INTEGER NOT NULL,
        diastolic INTEGER NOT NULL,
        heart_rate INTEGER,
        recorded_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE blood_sugar_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        value_mg_dl REAL NOT NULL,
        sugar_type TEXT NOT NULL,
        recorded_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE cholesterol_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        total_mg_dl REAL NOT NULL,
        ldl_mg_dl REAL,
        hdl_mg_dl REAL,
        triglycerides_mg_dl REAL,
        recorded_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE uric_acid_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        value_mg_dl REAL NOT NULL,
        recorded_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE medication_schedules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        dosage TEXT NOT NULL,
        form TEXT NOT NULL,
        rule TEXT NOT NULL,
        times_csv TEXT NOT NULL,
        active INTEGER NOT NULL DEFAULT 1,
        notes TEXT,
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE medication_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        schedule_id INTEGER NOT NULL,
        medication_name TEXT NOT NULL,
        scheduled_time TEXT NOT NULL,
        date_key TEXT NOT NULL,
        taken_at INTEGER NOT NULL
      )
    ''');

    await _createV2Tables(db);

    await db.insert('user_profile', {
      'id': 1,
      'name': 'Pengguna',
      'gender': Gender.male.name,
      'bmi_standard': BmiStandard.kemenkes.key,
      'bp_standard': BpStandard.kemenkesEsc.key,
      'bs_standard': BloodSugarStandard.perkeniAda.key,
      'chol_standard': CholesterolStandard.kemenkesAtp3.key,
      'uric_standard': UricAcidStandard.kemenkesRsup.key,
      'liver_standard': LiverStandard.ifccDiasys.key,
      'kidney_standard': KidneyStandard.kemenkesRs.key,
    });

    for (var i = 0; i < MetricCardType.values.length; i++) {
      await db.insert('card_settings', {
        'card_key': MetricCardType.values[i].key,
        'visible': 1,
        'sort_order': i,
      });
    }
  }

  // --- Profile ---
  Future<UserProfile> getProfile() async {
    final db = await database;
    final rows = await db.query('user_profile', where: 'id = 1');
    if (rows.isEmpty) {
      return const UserProfile(name: 'Pengguna', gender: Gender.male);
    }
    return UserProfile.fromMap(rows.first);
  }

  Future<void> saveProfile(UserProfile profile) async {
    final db = await database;
    await db.insert(
      'user_profile',
      profile.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // --- Card Settings ---
  Future<List<CardSetting>> getCardSettings() async {
    final db = await database;
    final rows = await db.query('card_settings', orderBy: 'sort_order ASC');
    final parsed = rows.map(CardSetting.fromMap).whereType<CardSetting>().toList();
    final existingTypes = parsed.map((e) => e.type).toSet();
    for (final t in MetricCardType.values) {
      if (!existingTypes.contains(t)) {
        parsed.add(CardSetting(type: t, visible: true, sortOrder: parsed.length));
      }
    }
    return parsed;
  }

  Future<void> saveCardSettings(List<CardSetting> settings) async {
    final db = await database;
    final batch = db.batch();
    for (var i = 0; i < settings.length; i++) {
      batch.insert(
        'card_settings',
        settings[i].copyWith(sortOrder: i).toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  // --- BMI ---
  Future<List<BmiRecord>> getBmiRecords() async {
    final db = await database;
    final rows = await db.query('bmi_records', orderBy: 'recorded_at DESC');
    return rows.map(BmiRecord.fromMap).toList();
  }

  Future<int> insertBmi(BmiRecord record) async {
    final db = await database;
    return db.insert('bmi_records', record.toMap());
  }

  Future<void> deleteBmi(int id) async {
    final db = await database;
    await db.delete('bmi_records', where: 'id = ?', whereArgs: [id]);
  }

  // --- Blood Pressure + Heart Rate ---
  Future<List<BloodPressureRecord>> getBloodPressureRecords() async {
    final db = await database;
    final rows = await db.query('blood_pressure_records', orderBy: 'recorded_at DESC');
    return rows.map(BloodPressureRecord.fromMap).toList();
  }

  Future<int> insertBloodPressure(BloodPressureRecord record) async {
    final db = await database;
    return db.insert('blood_pressure_records', record.toMap());
  }

  Future<void> deleteBloodPressure(int id) async {
    final db = await database;
    await db.delete('blood_pressure_records', where: 'id = ?', whereArgs: [id]);
  }

  // --- Blood Sugar ---
  Future<List<BloodSugarRecord>> getBloodSugarRecords({BloodSugarType? type}) async {
    final db = await database;
    final rows = await db.query(
      'blood_sugar_records',
      where: type != null ? 'sugar_type = ?' : null,
      whereArgs: type != null ? [type.key] : null,
      orderBy: 'recorded_at DESC',
    );
    return rows.map(BloodSugarRecord.fromMap).toList();
  }

  Future<int> insertBloodSugar(BloodSugarRecord record) async {
    final db = await database;
    return db.insert('blood_sugar_records', record.toMap());
  }

  Future<void> deleteBloodSugar(int id) async {
    final db = await database;
    await db.delete('blood_sugar_records', where: 'id = ?', whereArgs: [id]);
  }

  // --- Cholesterol ---
  Future<List<CholesterolRecord>> getCholesterolRecords() async {
    final db = await database;
    final rows = await db.query('cholesterol_records', orderBy: 'recorded_at DESC');
    return rows.map(CholesterolRecord.fromMap).toList();
  }

  Future<int> insertCholesterol(CholesterolRecord record) async {
    final db = await database;
    return db.insert('cholesterol_records', record.toMap());
  }

  Future<void> deleteCholesterol(int id) async {
    final db = await database;
    await db.delete('cholesterol_records', where: 'id = ?', whereArgs: [id]);
  }

  // --- Uric Acid ---
  Future<List<UricAcidRecord>> getUricAcidRecords() async {
    final db = await database;
    final rows = await db.query('uric_acid_records', orderBy: 'recorded_at DESC');
    return rows.map(UricAcidRecord.fromMap).toList();
  }

  Future<int> insertUricAcid(UricAcidRecord record) async {
    final db = await database;
    return db.insert('uric_acid_records', record.toMap());
  }

  Future<void> deleteUricAcid(int id) async {
    final db = await database;
    await db.delete('uric_acid_records', where: 'id = ?', whereArgs: [id]);
  }

  // --- Liver (SGOT / SGPT) ---
  Future<List<LiverRecord>> getLiverRecords() async {
    final db = await database;
    final rows = await db.query('liver_records', orderBy: 'recorded_at DESC');
    return rows.map(LiverRecord.fromMap).toList();
  }

  Future<int> insertLiver(LiverRecord record) async {
    final db = await database;
    return db.insert('liver_records', record.toMap());
  }

  Future<void> deleteLiver(int id) async {
    final db = await database;
    await db.delete('liver_records', where: 'id = ?', whereArgs: [id]);
  }

  // --- Kidney (Ureum / Kreatinin) ---
  Future<List<KidneyRecord>> getKidneyRecords() async {
    final db = await database;
    final rows = await db.query('kidney_records', orderBy: 'recorded_at DESC');
    return rows.map(KidneyRecord.fromMap).toList();
  }

  Future<int> insertKidney(KidneyRecord record) async {
    final db = await database;
    return db.insert('kidney_records', record.toMap());
  }

  Future<void> deleteKidney(int id) async {
    final db = await database;
    await db.delete('kidney_records', where: 'id = ?', whereArgs: [id]);
  }

  // --- Medications ---
  Future<List<MedicationSchedule>> getMedicationSchedules() async {
    final db = await database;
    final rows = await db.query('medication_schedules', orderBy: 'created_at DESC');
    return rows.map(MedicationSchedule.fromMap).toList();
  }

  Future<int> insertMedicationSchedule(MedicationSchedule schedule) async {
    final db = await database;
    return db.insert('medication_schedules', schedule.toMap());
  }

  Future<void> updateMedicationSchedule(MedicationSchedule schedule) async {
    final db = await database;
    await db.update(
      'medication_schedules',
      schedule.toMap(),
      where: 'id = ?',
      whereArgs: [schedule.id],
    );
  }

  Future<void> deleteMedicationSchedule(int id) async {
    final db = await database;
    await db.delete('medication_schedules', where: 'id = ?', whereArgs: [id]);
    await db.delete('medication_logs', where: 'schedule_id = ?', whereArgs: [id]);
  }

  Future<List<MedicationLog>> getMedicationLogs({String? dateKey}) async {
    final db = await database;
    final rows = await db.query(
      'medication_logs',
      where: dateKey != null ? 'date_key = ?' : null,
      whereArgs: dateKey != null ? [dateKey] : null,
      orderBy: 'taken_at DESC',
    );
    return rows.map(MedicationLog.fromMap).toList();
  }

  Future<void> toggleMedicationTaken({
    required MedicationSchedule schedule,
    required String scheduledTime,
    required String dateKey,
  }) async {
    final db = await database;
    final existing = await db.query(
      'medication_logs',
      where: 'schedule_id = ? AND scheduled_time = ? AND date_key = ?',
      whereArgs: [schedule.id, scheduledTime, dateKey],
    );
    if (existing.isNotEmpty) {
      await db.delete(
        'medication_logs',
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    } else {
      await db.insert(
        'medication_logs',
        MedicationLog(
          scheduleId: schedule.id!,
          medicationName: schedule.name,
          scheduledTime: scheduledTime,
          dateKey: dateKey,
          takenAt: DateTime.now(),
        ).toMap(),
      );
    }
  }

  // --- Profile Stats ---
  Future<ProfileStats> getProfileStats() async {
    final db = await database;
    const metricTables = [
      'bmi_records',
      'blood_pressure_records',
      'blood_sugar_records',
      'cholesterol_records',
      'uric_acid_records',
      'liver_records',
      'kidney_records',
    ];
    int total = 0;
    int? latestMs;

    for (final t in metricTables) {
      final res = await db.rawQuery(
        'SELECT COUNT(*) AS cnt, MAX(recorded_at) AS latest FROM $t',
      );
      if (res.isNotEmpty) {
        total += (res.first['cnt'] as int?) ?? 0;
        final ms = res.first['latest'] as int?;
        if (ms != null && (latestMs == null || ms > latestMs)) {
          latestMs = ms;
        }
      }
    }

    final medRes = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM medication_schedules WHERE active = 1',
    );
    final activeMeds = medRes.isNotEmpty ? ((medRes.first['cnt'] as int?) ?? 0) : 0;

    return ProfileStats(
      totalRecords: total,
      activeMedications: activeMeds,
      lastRecordedAt: latestMs != null
          ? DateTime.fromMillisecondsSinceEpoch(latestMs)
          : null,
    );
  }

  // --- Backup & Restore ---
  Future<Map<String, dynamic>> exportBackupMap() async {
    final db = await database;
    return {
      'app': 'Catat Sehat',
      'format': 'catatsehat',
      'schema_version': 7,
      'exported_at': DateTime.now().toIso8601String(),
      'user_profile': await db.query('user_profile'),
      'card_settings': await db.query('card_settings'),
      'bmi_records': await db.query('bmi_records'),
      'blood_pressure_records': await db.query('blood_pressure_records'),
      'blood_sugar_records': await db.query('blood_sugar_records'),
      'cholesterol_records': await db.query('cholesterol_records'),
      'uric_acid_records': await db.query('uric_acid_records'),
      'liver_records': await db.query('liver_records'),
      'kidney_records': await db.query('kidney_records'),
      'medication_schedules': await db.query('medication_schedules'),
      'medication_logs': await db.query('medication_logs'),
    };
  }

  Future<String> exportBackupJson() async {
    final data = await exportBackupMap();
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  Future<int> importBackupMap(Map<String, dynamic> data) async {
    if (data['app'] != 'Catat Sehat') {
      throw const FormatException('File bukan cadangan resmi Catat Sehat.');
    }

    final db = await database;
    final currentProfile = await getProfile();
    int restoredRecords = 0;

    List<Map<String, dynamic>> rowsOf(String key) {
      final raw = data[key];
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    }

    await db.transaction((txn) async {
      // Restore user_profile safely via model normalization
      final profileRows = rowsOf('user_profile');
      if (profileRows.isNotEmpty) {
        var imported = UserProfile.fromMap(profileRows.first);
        // Preserve local photo if imported photo path does not exist on this device
        final importedPhoto = imported.photoPath;
        final hasImportedPhoto =
            importedPhoto != null && File(importedPhoto).existsSync();
        if (!hasImportedPhoto) {
          imported = imported.copyWith(
            photoPath: currentProfile.photoPath,
            clearPhoto: currentProfile.photoPath == null,
          );
        }
        await txn.insert(
          'user_profile',
          imported.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      // Restore card settings if present
      final cardRows = rowsOf('card_settings');
      if (cardRows.isNotEmpty) {
        await txn.delete('card_settings');
        for (final row in cardRows) {
          final key = row['card_key'] as String?;
          if (key != null && MetricCardType.fromKey(key) != null) {
            await txn.insert('card_settings', {
              'card_key': key,
              'visible': row['visible'] ?? 1,
              'sort_order': row['sort_order'] ?? 0,
            });
          }
        }
      }

      Future<void> replaceTable(
        String table,
        List<String> allowedColumns, {
        bool countAsMetric = false,
      }) async {
        final rows = rowsOf(table);
        await txn.delete(table);
        for (final row in rows) {
          final sanitized = <String, dynamic>{};
          for (final col in allowedColumns) {
            if (row.containsKey(col)) {
              sanitized[col] = row[col];
            }
          }
          if (sanitized.isNotEmpty) {
            await txn.insert(table, sanitized);
            if (countAsMetric) restoredRecords++;
          }
        }
      }

      await replaceTable(
        'bmi_records',
        ['id', 'height_cm', 'weight_kg', 'recorded_at', 'notes'],
        countAsMetric: true,
      );
      await replaceTable(
        'blood_pressure_records',
        ['id', 'systolic', 'diastolic', 'heart_rate', 'recorded_at', 'notes'],
        countAsMetric: true,
      );
      await replaceTable(
        'blood_sugar_records',
        ['id', 'value_mg_dl', 'sugar_type', 'recorded_at', 'notes'],
        countAsMetric: true,
      );
      await replaceTable(
        'cholesterol_records',
        [
          'id',
          'total_mg_dl',
          'ldl_mg_dl',
          'hdl_mg_dl',
          'triglycerides_mg_dl',
          'recorded_at',
          'notes',
        ],
        countAsMetric: true,
      );
      await replaceTable(
        'uric_acid_records',
        ['id', 'value_mg_dl', 'recorded_at', 'notes'],
        countAsMetric: true,
      );
      await replaceTable(
        'liver_records',
        ['id', 'sgot', 'sgpt', 'recorded_at', 'notes'],
        countAsMetric: true,
      );
      await replaceTable(
        'kidney_records',
        ['id', 'ureum', 'creatinine', 'recorded_at', 'notes'],
        countAsMetric: true,
      );
      await replaceTable(
        'medication_schedules',
        [
          'id',
          'name',
          'dosage',
          'form',
          'rule',
          'times_csv',
          'notes',
          'active',
          'created_at',
        ],
      );
      await replaceTable(
        'medication_logs',
        [
          'id',
          'schedule_id',
          'medication_name',
          'scheduled_time',
          'date_key',
          'taken_at',
        ],
      );
    });

    return restoredRecords;
  }

  Future<String> saveBackupFile() async {
    final jsonText = await exportBackupJson();
    final dir = await getApplicationDocumentsDirectory();
    final ts = DateTime.now().toIso8601String().replaceAll(':', '-').split('.').first;
    final file = File(p.join(dir.path, 'catat_sehat_backup_$ts.json'));
    await file.writeAsString(jsonText);
    return file.path;
  }
}
