import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../models/health_models.dart';

class BackupReminderConfig {
  final bool enabled;
  final int intervalDays;
  final DateTime? lastBackupAt;

  const BackupReminderConfig({
    this.enabled = false,
    this.intervalDays = 30,
    this.lastBackupAt,
  });

  bool isOverdue([DateTime? now]) {
    if (!enabled) return false;
    final ref = now ?? DateTime.now();
    if (lastBackupAt == null) return true;
    return ref.difference(lastBackupAt!).inDays >= intervalDays;
  }

  DateTime nextDueDate([DateTime? now]) {
    final ref = now ?? DateTime.now();
    final base = lastBackupAt ?? ref;
    final candidate = base.add(Duration(days: intervalDays));
    if (candidate.isAfter(ref)) return candidate;
    return ref.add(const Duration(days: 1));
  }

  BackupReminderConfig copyWith({
    bool? enabled,
    int? intervalDays,
    DateTime? lastBackupAt,
  }) {
    return BackupReminderConfig(
      enabled: enabled ?? this.enabled,
      intervalDays: intervalDays ?? this.intervalDays,
      lastBackupAt: lastBackupAt ?? this.lastBackupAt,
    );
  }
}

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  DatabaseHelper._();

  Database? _db;
  String? _customDbPath;

  Future<void> useCustomDbPathForTest(String path) async {
    await closeForTest();
    _customDbPath = path;
  }

  Future<void> closeForTest() async {
    if (_db != null) {
      await _db!.close();
      _db = null;
    }
    _activeProfileId = null;
    _customDbPath = null;
  }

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

    final dbPath = _customDbPath ??
        p.join((await getApplicationDocumentsDirectory()).path, 'catat_sehat.db');

    return databaseFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 17,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onOpen: (db) async {
          // WAL speeds up concurrent reads on Android; skipped in desktop tests so temp dirs clean up.
          if (Platform.isAndroid && _customDbPath == null) {
            try {
              await db.rawQuery('PRAGMA journal_mode = WAL');
            } catch (_) {}
          }
        },
      ),
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Seed a family profile first so card_settings rows created below can
      // be attributed to it (card_settings.profile_id is NOT NULL in v11).
      int? pidForCards;
      try {
        final profiles = await db.query('profiles', orderBy: 'id ASC');
        if (profiles.isNotEmpty) {
          pidForCards = (profiles.first['id'] as num).toInt();
        } else {
          final legacy = await db.query('user_profile', where: 'id = 1');
          final name =
              legacy.isNotEmpty ? (legacy.first['name'] as String? ?? 'Pengguna') : 'Pengguna';
          final gender =
              legacy.isNotEmpty ? (legacy.first['gender'] as String? ?? 'male') : 'male';
          pidForCards = await db.insert('profiles', {
            'name': name,
            'gender': gender,
          });
        }
      } catch (_) {
        pidForCards = null;
      }

      await _createV2Tables(db);
    await _createV15Tables(db);
      final existing = await db.query('card_settings');
      final existingKeys =
          existing.map((r) => r['card_key'] as String? ?? '').toSet();
      var nextOrder = existing.length;
      for (final card in [MetricCardType.liver, MetricCardType.kidney]) {
        if (!existingKeys.contains(card.key)) {
          await db.insert('card_settings', {
            'card_key': card.key,
            'profile_id': pidForCards,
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
    if (oldVersion < 8) {
      await db.execute(
        "ALTER TABLE user_profile ADD COLUMN theme_mode TEXT NOT NULL DEFAULT 'system'",
      );
      await db.execute(
        'ALTER TABLE user_profile ADD COLUMN large_text_enabled INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE user_profile ADD COLUMN high_contrast_enabled INTEGER NOT NULL DEFAULT 0',
      );
      await db.execute(
        'ALTER TABLE medication_schedules ADD COLUMN stock_count INTEGER',
      );
      await db.execute(
        'ALTER TABLE medication_schedules ADD COLUMN dose_per_intake INTEGER NOT NULL DEFAULT 1',
      );
      await db.execute(
        'ALTER TABLE medication_schedules ADD COLUMN low_stock_threshold INTEGER NOT NULL DEFAULT 5',
      );
    }
    if (oldVersion < 9) {
      await db.execute(
        'ALTER TABLE user_profile ADD COLUMN onboarding_completed INTEGER NOT NULL DEFAULT 1',
      );
    }
    if (oldVersion < 10) {
      await db.execute(
        'ALTER TABLE user_profile ADD COLUMN med_reminder_enabled INTEGER NOT NULL DEFAULT 1',
      );
      await db.execute(
        'ALTER TABLE user_profile ADD COLUMN low_stock_alert_enabled INTEGER NOT NULL DEFAULT 1',
      );
    }
    if (oldVersion < 11) {
      await _createV11Tables(db);
    }
    if (oldVersion < 12) {
      await db.execute(
        'ALTER TABLE user_profile ADD COLUMN preferred_refresh_rate REAL NOT NULL DEFAULT 60.0',
      );
    }
    if (oldVersion < 13) {
      await db.execute(
        'ALTER TABLE user_profile ADD COLUMN bg_update_check_enabled INTEGER NOT NULL DEFAULT 1',
      );
    }
    if (oldVersion < 14) {
      await _upgradeToV14(db);
    }
    if (oldVersion < 15) {
      await _createV15Tables(db);
      await _createIndexes(db);
    }
    if (oldVersion < 16) {
      await _upgradeToV16(db);
    }
    if (oldVersion < 17) {
      await _upgradeToV17(db);
    }
  }

  Future<void> _upgradeToV17(Database db) async {
    final cols = await db.rawQuery('PRAGMA table_info(medication_schedules)');
    if (cols.isEmpty) return;
    final colNames = cols.map((c) => c['name'] as String?).toSet();
    if (!colNames.contains('start_date')) {
      await db.execute(
        'ALTER TABLE medication_schedules ADD COLUMN start_date TEXT',
      );
    }
    if (!colNames.contains('duration_days')) {
      await db.execute(
        'ALTER TABLE medication_schedules ADD COLUMN duration_days INTEGER',
      );
    }
  }

  Future<void> _upgradeToV16(Database db) async {
    final cols = await db.rawQuery('PRAGMA table_info(app_settings)');
    final colNames = cols.map((c) => c['name'] as String?).toSet();
    if (!colNames.contains('backup_reminder_enabled')) {
      await db.execute(
        'ALTER TABLE app_settings ADD COLUMN backup_reminder_enabled INTEGER NOT NULL DEFAULT 0',
      );
    }
    if (!colNames.contains('backup_reminder_interval_days')) {
      await db.execute(
        'ALTER TABLE app_settings ADD COLUMN backup_reminder_interval_days INTEGER NOT NULL DEFAULT 30',
      );
    }
    if (!colNames.contains('last_backup_at')) {
      await db.execute(
        'ALTER TABLE app_settings ADD COLUMN last_backup_at INTEGER',
      );
    }
    if (!colNames.contains('health_connect_last_sync_at')) {
      await db.execute(
        'ALTER TABLE app_settings ADD COLUMN health_connect_last_sync_at INTEGER',
      );
    }
  }

  Future<void> _createV15Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS prn_medication_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        medication_name TEXT NOT NULL,
        dosage TEXT NOT NULL,
        form TEXT NOT NULL,
        reason TEXT NOT NULL,
        date_key TEXT NOT NULL,
        taken_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS checkup_reminders (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        next_date INTEGER NOT NULL,
        interval_months INTEGER NOT NULL DEFAULT 0,
        location TEXT,
        notes TEXT,
        active INTEGER NOT NULL DEFAULT 1,
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS bp_reminder_settings (
        profile_id INTEGER PRIMARY KEY,
        enabled INTEGER NOT NULL DEFAULT 0,
        mode TEXT NOT NULL DEFAULT 'hbpm_7d',
        morning_time TEXT NOT NULL DEFAULT '07:00',
        evening_time TEXT NOT NULL DEFAULT '20:00',
        hbpm_start_at INTEGER,
        hbpm_days INTEGER NOT NULL DEFAULT 7
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS lab_attachments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        category TEXT NOT NULL,
        file_path TEXT NOT NULL,
        recorded_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS hba1c_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        value_percent REAL NOT NULL,
        recorded_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS spo2_temp_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        spo2_percent REAL,
        temp_celsius REAL,
        recorded_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS sleep_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        duration_minutes INTEGER NOT NULL,
        quality INTEGER NOT NULL DEFAULT 3,
        bed_time TEXT,
        wake_time TEXT,
        recorded_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS waist_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        circumference_cm REAL NOT NULL,
        recorded_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');
  }

  Future<void> _upgradeToV14(Database db) async {
    final existingTables = <String>{};
    final tableRows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    for (final r in tableRows) {
      existingTables.add((r['name'] as String?) ?? '');
    }

    if (existingTables.contains('app_settings')) {
      final appCols = await db.rawQuery('PRAGMA table_info(app_settings)');
      final hasLastNotified = appCols
          .any((c) => (c['name'] as String?) == 'last_notified_update_version');
      if (!hasLastNotified) {
        await db.execute(
          'ALTER TABLE app_settings ADD COLUMN last_notified_update_version TEXT',
        );
      }
    }

    int defaultPid = 1;
    if (existingTables.contains('app_settings')) {
      final settingsRows = await db.query('app_settings', where: 'id = 1');
      if (settingsRows.isNotEmpty &&
          settingsRows.first['active_profile_id'] != null) {
        defaultPid = (settingsRows.first['active_profile_id'] as num).toInt();
      }
    }
    if (defaultPid == 1 && existingTables.contains('profiles')) {
      final profiles = await db.query('profiles', orderBy: 'id ASC', limit: 1);
      if (profiles.isNotEmpty) {
        defaultPid = (profiles.first['id'] as num).toInt();
      }
    }

    if (existingTables.contains('card_settings')) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS card_settings_v14 (
          profile_id INTEGER NOT NULL,
          card_key TEXT NOT NULL,
          visible INTEGER NOT NULL,
          sort_order INTEGER NOT NULL,
          PRIMARY KEY (profile_id, card_key)
        )
      ''');
      await db.rawInsert(
        '''
        INSERT OR REPLACE INTO card_settings_v14 (profile_id, card_key, visible, sort_order)
        SELECT COALESCE(profile_id, ?), card_key, visible, sort_order FROM card_settings
        ''',
        [defaultPid],
      );
      await db.execute('DROP TABLE card_settings');
      await db.execute('ALTER TABLE card_settings_v14 RENAME TO card_settings');
    } else {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS card_settings (
          profile_id INTEGER NOT NULL,
          card_key TEXT NOT NULL,
          visible INTEGER NOT NULL,
          sort_order INTEGER NOT NULL,
          PRIMARY KEY (profile_id, card_key)
        )
      ''');
    }

    await _createIndexes(db);
  }

  Future<void> _createIndexes(Database db) async {
    final existingTables = <String>{};
    final tableRows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    for (final r in tableRows) {
      existingTables.add((r['name'] as String?) ?? '');
    }

    const metricTables = [
      'bmi_records',
      'blood_pressure_records',
      'blood_sugar_records',
      'cholesterol_records',
      'uric_acid_records',
      'liver_records',
      'kidney_records',
      'hba1c_records',
      'spo2_temp_records',
      'sleep_records',
      'waist_records',
      'lab_attachments',
    ];
    for (final t in metricTables) {
      if (!existingTables.contains(t)) continue;
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_${t}_profile_date ON $t (profile_id, recorded_at DESC)',
      );
    }
    if (existingTables.contains('medication_schedules')) {
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_med_schedules_profile_active ON medication_schedules (profile_id, active)',
      );
    }
    if (existingTables.contains('medication_logs')) {
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_med_logs_profile_date ON medication_logs (profile_id, date_key)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_med_logs_sched_date ON medication_logs (schedule_id, date_key)',
      );
    }
    if (existingTables.contains('prn_medication_logs')) {
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_prn_med_logs_profile_date ON prn_medication_logs (profile_id, date_key)',
      );
    }
    if (existingTables.contains('checkup_reminders')) {
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_checkup_reminders_profile_date ON checkup_reminders (profile_id, next_date ASC)',
      );
    }
  }

  /// v11: Multi-Profil Keluarga. Adds a `profiles` table, a
  /// `profile_id` foreign key on every metric/medication table, and a
  /// `active_profile_id` pointer on the single-row app_settings table.
  Future<void> _createV11Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS profiles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        gender TEXT NOT NULL,
        photo_path TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        active_profile_id INTEGER
      )
    ''');

    // Seed a single profile from the existing (legacy) user_profile row so
    // existing data is attributed to that profile and never lost.
    final legacyProfile = await db.query('user_profile', where: 'id = 1');
    int newProfileId = 1;
    if (legacyProfile.isNotEmpty) {
      final lp = legacyProfile.first;
      newProfileId = await db.insert('profiles', {
        'name': lp['name'] ?? 'Pengguna',
        'gender': lp['gender'] ?? 'male',
        'photo_path': lp['photo_path'],
      });
    } else {
      newProfileId = await db.insert('profiles', {
        'name': 'Pengguna',
        'gender': 'male',
      });
    }
    await db.insert('app_settings', {'id': 1, 'active_profile_id': newProfileId},
        conflictAlgorithm: ConflictAlgorithm.replace);

    // Add profile_id column + backfill to the seeded profile on every table.
    const tables = [
      'bmi_records',
      'blood_pressure_records',
      'blood_sugar_records',
      'cholesterol_records',
      'uric_acid_records',
      'liver_records',
      'kidney_records',
      'medication_schedules',
      'card_settings',
    ];
    final existingTables = <String>{};
    final tableRows = await db.rawQuery(
      "SELECT name FROM sqlite_master WHERE type = 'table'",
    );
    for (final r in tableRows) {
      existingTables.add((r['name'] as String?) ?? '');
    }

    Future<void> ensureProfileIdColumn(String t) async {
      if (!existingTables.contains(t)) return;
      final colInfo = await db.rawQuery('PRAGMA table_info($t)');
      final hasProfileId =
          colInfo.any((c) => (c['name'] as String?) == 'profile_id');
      if (!hasProfileId) {
        await db.execute('ALTER TABLE $t ADD COLUMN profile_id INTEGER');
      }
      await db.update(t, {'profile_id': newProfileId});
    }

    for (final t in tables) {
      await ensureProfileIdColumn(t);
    }
    // medication_logs references medication_schedules (which now has profile_id)
    await ensureProfileIdColumn('medication_logs');

    // Per-profile clinical reference standards (moved out of the single-row
    // user_profile so each family member can pick their own lab standard).
    await db.execute('''
      CREATE TABLE IF NOT EXISTS profile_settings (
        profile_id INTEGER PRIMARY KEY,
        bmi_standard TEXT NOT NULL DEFAULT 'kemenkes',
        bp_standard TEXT NOT NULL DEFAULT 'kemenkes_esc',
        bs_standard TEXT NOT NULL DEFAULT 'perkeni_ada',
        chol_standard TEXT NOT NULL DEFAULT 'kemenkes_atp3',
        uric_standard TEXT NOT NULL DEFAULT 'kemenkes_rsup',
        liver_standard TEXT NOT NULL DEFAULT 'ifcc_diasys',
        kidney_standard TEXT NOT NULL DEFAULT 'kemenkes_rs',
        FOREIGN KEY (profile_id) REFERENCES profiles (id) ON DELETE CASCADE
      )
    ''');
    if (legacyProfile.isNotEmpty) {
      final lp = legacyProfile.first;
      await db.insert('profile_settings', {
        'profile_id': newProfileId,
        'bmi_standard': lp['bmi_standard'] ?? 'kemenkes',
        'bp_standard': lp['bp_standard'] ?? 'kemenkes_esc',
        'bs_standard': lp['bs_standard'] ?? 'perkeni_ada',
        'chol_standard': lp['chol_standard'] ?? 'kemenkes_atp3',
        'uric_standard': lp['uric_standard'] ?? 'kemenkes_rsup',
        'liver_standard': lp['liver_standard'] ?? 'ifcc_diasys',
        'kidney_standard': lp['kidney_standard'] ?? 'kemenkes_rs',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  Future<void> _createV2Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS liver_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER,
        sgot REAL,
        sgpt REAL,
        recorded_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS kidney_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER,
        ureum REAL,
        creatinine REAL,
        recorded_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE profiles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        gender TEXT NOT NULL,
        photo_path TEXT
      )
    ''');
    await db.execute('''
      CREATE TABLE app_settings (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        active_profile_id INTEGER,
        last_notified_update_version TEXT,
        backup_reminder_enabled INTEGER NOT NULL DEFAULT 0,
        backup_reminder_interval_days INTEGER NOT NULL DEFAULT 30,
        last_backup_at INTEGER,
        health_connect_last_sync_at INTEGER
      )
    ''');
    await db.execute('''
      CREATE TABLE profile_settings (
        profile_id INTEGER PRIMARY KEY,
        bmi_standard TEXT NOT NULL DEFAULT 'kemenkes',
        bp_standard TEXT NOT NULL DEFAULT 'kemenkes_esc',
        bs_standard TEXT NOT NULL DEFAULT 'perkeni_ada',
        chol_standard TEXT NOT NULL DEFAULT 'kemenkes_atp3',
        uric_standard TEXT NOT NULL DEFAULT 'kemenkes_rsup',
        liver_standard TEXT NOT NULL DEFAULT 'ifcc_diasys',
        kidney_standard TEXT NOT NULL DEFAULT 'kemenkes_rs',
        FOREIGN KEY (profile_id) REFERENCES profiles (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE user_profile (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        gender TEXT NOT NULL,
        photo_path TEXT,
        app_lock_enabled INTEGER NOT NULL DEFAULT 0,
        onboarding_completed INTEGER NOT NULL DEFAULT 0,
        med_reminder_enabled INTEGER NOT NULL DEFAULT 1,
        low_stock_alert_enabled INTEGER NOT NULL DEFAULT 1,
        theme_mode TEXT NOT NULL DEFAULT 'system',
        large_text_enabled INTEGER NOT NULL DEFAULT 0,
        high_contrast_enabled INTEGER NOT NULL DEFAULT 0,
        preferred_refresh_rate REAL NOT NULL DEFAULT 60.0,
        bg_update_check_enabled INTEGER NOT NULL DEFAULT 1,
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
        profile_id INTEGER NOT NULL,
        card_key TEXT NOT NULL,
        visible INTEGER NOT NULL,
        sort_order INTEGER NOT NULL,
        PRIMARY KEY (profile_id, card_key)
      )
    ''');

    await db.execute('''
      CREATE TABLE bmi_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        weight_kg REAL NOT NULL,
        height_cm REAL NOT NULL,
        recorded_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE blood_pressure_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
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
        profile_id INTEGER NOT NULL,
        value_mg_dl REAL NOT NULL,
        sugar_type TEXT NOT NULL,
        recorded_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE cholesterol_records (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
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
        profile_id INTEGER NOT NULL,
        value_mg_dl REAL NOT NULL,
        recorded_at INTEGER NOT NULL,
        notes TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE medication_schedules (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        dosage TEXT NOT NULL,
        form TEXT NOT NULL,
        rule TEXT NOT NULL,
        times_csv TEXT NOT NULL,
        active INTEGER NOT NULL DEFAULT 1,
        notes TEXT,
        stock_count INTEGER,
        dose_per_intake INTEGER NOT NULL DEFAULT 1,
        low_stock_threshold INTEGER NOT NULL DEFAULT 5,
        start_date TEXT,
        duration_days INTEGER,
        created_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE medication_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_id INTEGER NOT NULL,
        schedule_id INTEGER NOT NULL,
        medication_name TEXT NOT NULL,
        scheduled_time TEXT NOT NULL,
        date_key TEXT NOT NULL,
        taken_at INTEGER NOT NULL
      )
    ''');

    await _createV2Tables(db);
    await _createV15Tables(db);

    await db.insert('user_profile', {
      'id': 1,
      'name': 'Pengguna',
      'gender': Gender.male.name,
      'onboarding_completed': 0,
      'theme_mode': AppThemeMode.system.key,
      'large_text_enabled': 0,
      'high_contrast_enabled': 0,
      'preferred_refresh_rate': 60.0,
      'bg_update_check_enabled': 1,
      'bmi_standard': BmiStandard.kemenkes.key,
      'bp_standard': BpStandard.kemenkesEsc.key,
      'bs_standard': BloodSugarStandard.perkeniAda.key,
      'chol_standard': CholesterolStandard.kemenkesAtp3.key,
      'uric_standard': UricAcidStandard.kemenkesRsup.key,
      'liver_standard': LiverStandard.ifccDiasys.key,
      'kidney_standard': KidneyStandard.kemenkesRs.key,
    });

    // v1.2.0 Multi-Profil: seed one family profile and make it active.
    final seededProfileId = await db.insert('profiles', {
      'name': 'Pengguna',
      'gender': Gender.male.name,
    });
    await db.insert('app_settings', {
      'id': 1,
      'active_profile_id': seededProfileId,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await db.insert('profile_settings', {
      'profile_id': seededProfileId,
      'bmi_standard': BmiStandard.kemenkes.key,
      'bp_standard': BpStandard.kemenkesEsc.key,
      'bs_standard': BloodSugarStandard.perkeniAda.key,
      'chol_standard': CholesterolStandard.kemenkesAtp3.key,
      'uric_standard': UricAcidStandard.kemenkesRsup.key,
      'liver_standard': LiverStandard.ifccDiasys.key,
      'kidney_standard': KidneyStandard.kemenkesRs.key,
    }, conflictAlgorithm: ConflictAlgorithm.replace);

    for (var i = 0; i < MetricCardType.values.length; i++) {
      final t = MetricCardType.values[i];
      await db.insert('card_settings', {
        'card_key': t.key,
        'profile_id': seededProfileId,
        'visible': t.isOptional ? 0 : 1,
        'sort_order': i,
      });
    }
    await _createIndexes(db);
  }

  // --- Active profile (Multi-Profil Keluarga, v1.2.0) ---
  int? _activeProfileId;

  int? get activeProfileId => _activeProfileId;

  Future<int> _resolveActiveProfileId(Database db) async {
    if (_activeProfileId != null) return _activeProfileId!;
    try {
      final rows = await db.query('app_settings', where: 'id = 1');
      if (rows.isNotEmpty && rows.first['active_profile_id'] != null) {
        _activeProfileId = (rows.first['active_profile_id'] as num).toInt();
        return _activeProfileId!;
      }
      // Fallback: pick (or create) the first profile.
      final profiles = await db.query('profiles', orderBy: 'id ASC');
      int pid;
      if (profiles.isEmpty) {
        pid = await db.insert('profiles', {
          'name': 'Pengguna',
          'gender': Gender.male.name,
        });
        await db.insert('profile_settings', {'profile_id': pid},
            conflictAlgorithm: ConflictAlgorithm.replace);
      } else {
        pid = (profiles.first['id'] as num).toInt();
      }
      await _updateAppSettingsActiveProfile(db, pid);
      _activeProfileId = pid;
      return pid;
    } catch (_) {
      // DB without v11 multi-profile tables (legacy schema); return sentinel.
      return 1;
    }
  }

  Future<void> _updateAppSettingsActiveProfile(DatabaseExecutor db, int? id) async {
    final updated = await db.update(
      'app_settings',
      {'active_profile_id': id},
      where: 'id = 1',
    );
    if (updated == 0) {
      await db.insert('app_settings', {'id': 1, 'active_profile_id': id});
    }
  }

  Future<String?> getLastNotifiedUpdateVersion() async {
    final db = await database;
    final rows = await db.query(
      'app_settings',
      columns: ['last_notified_update_version'],
      where: 'id = 1',
    );
    if (rows.isEmpty) return null;
    return rows.first['last_notified_update_version'] as String?;
  }

  Future<void> setLastNotifiedUpdateVersion(String version) async {
    final db = await database;
    final updated = await db.update(
      'app_settings',
      {'last_notified_update_version': version},
      where: 'id = 1',
    );
    if (updated == 0) {
      final pid = await _resolveActiveProfileId(db);
      final retry = await db.update(
        'app_settings',
        {'last_notified_update_version': version},
        where: 'id = 1',
      );
      if (retry == 0) {
        await db.insert('app_settings', {
          'id': 1,
          'active_profile_id': pid,
          'last_notified_update_version': version,
        });
      }
    }
  }

  Future<BackupReminderConfig> getBackupReminderConfig() async {
    final db = await database;
    final rows = await db.query(
      'app_settings',
      columns: [
        'backup_reminder_enabled',
        'backup_reminder_interval_days',
        'last_backup_at',
      ],
      where: 'id = 1',
    );
    if (rows.isEmpty) return const BackupReminderConfig();
    final r = rows.first;
    final lastMs = r['last_backup_at'] as int?;
    return BackupReminderConfig(
      enabled: ((r['backup_reminder_enabled'] as int?) ?? 0) == 1,
      intervalDays: (r['backup_reminder_interval_days'] as int?) ?? 30,
      lastBackupAt: lastMs != null
          ? DateTime.fromMillisecondsSinceEpoch(lastMs)
          : null,
    );
  }

  Future<void> _updateAppSettingsFields(Map<String, Object?> fields) async {
    final db = await database;
    final updated = await db.update('app_settings', fields, where: 'id = 1');
    if (updated == 0) {
      final pid = await _resolveActiveProfileId(db);
      final retry = await db.update('app_settings', fields, where: 'id = 1');
      if (retry == 0) {
        await db.insert('app_settings', {
          'id': 1,
          'active_profile_id': pid,
          ...fields,
        });
      }
    }
  }

  Future<void> saveBackupReminderConfig({
    required bool enabled,
    required int intervalDays,
  }) async {
    await _updateAppSettingsFields({
      'backup_reminder_enabled': enabled ? 1 : 0,
      'backup_reminder_interval_days': intervalDays,
    });
  }

  Future<void> recordBackupCompleted([DateTime? at]) async {
    final ts = (at ?? DateTime.now()).millisecondsSinceEpoch;
    await _updateAppSettingsFields({'last_backup_at': ts});
  }

  Future<DateTime?> getHealthConnectLastSyncAt() async {
    final db = await database;
    final rows = await db.query(
      'app_settings',
      columns: ['health_connect_last_sync_at'],
      where: 'id = 1',
    );
    if (rows.isEmpty) return null;
    final ms = rows.first['health_connect_last_sync_at'] as int?;
    return ms != null ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
  }

  Future<void> setHealthConnectLastSyncAt(DateTime at) async {
    await _updateAppSettingsFields({
      'health_connect_last_sync_at': at.millisecondsSinceEpoch,
    });
  }

  Future<int> ensureActiveProfileId() async {
    final db = await database;
    return _resolveActiveProfileId(db);
  }

  /// Deletes the given family profile and activates the next available one.
  /// Returns the new active profile id, or null when no profile remains.
  Future<int?> deleteProfileAndSwitch(int profileId) async {
    await deleteProfile(profileId);
    final db = await database;
    final rest = await db.query('profiles', orderBy: 'id ASC');
    if (rest.isEmpty) {
      _activeProfileId = null;
      await _updateAppSettingsActiveProfile(db, null);
      return null;
    }
    final nextId = (rest.first['id'] as num).toInt();
    await setActiveProfileId(nextId);
    return nextId;
  }

  Future<void> setActiveProfileId(int id) async {
    final db = await database;
    await _updateAppSettingsActiveProfile(db, id);
    _activeProfileId = id;
  }

  // --- Family profiles (Multi-Profil) ---
  Future<List<FamilyProfile>> getProfiles() async {
    final db = await database;
    final rows = await db.query('profiles', orderBy: 'id ASC');
    return rows.map(FamilyProfile.fromMap).toList();
  }

  Future<int> insertProfile(FamilyProfile profile) async {
    final db = await database;
    final id = await db.insert('profiles', profile.toMap());
    await db.insert('profile_settings', {'profile_id': id},
        conflictAlgorithm: ConflictAlgorithm.replace);
    return id;
  }

  Future<void> updateProfile(FamilyProfile profile) async {
    if (profile.id == null) return;
    final db = await database;
    await db.update('profiles', profile.toMap(),
        where: 'id = ?', whereArgs: [profile.id]);
  }

  /// Deletes a family profile and every record belonging to it.
  /// All other profiles' records remain untouched.
  /// Number of health records + medication schedules owned by [profileId].
  /// Used to warn before a destructive delete.
  Future<int> countProfileRecords(int profileId) async {
    final db = await database;
    const tables = [
      'bmi_records',
      'blood_pressure_records',
      'blood_sugar_records',
      'cholesterol_records',
      'uric_acid_records',
      'liver_records',
      'kidney_records',
      'hba1c_records',
      'spo2_temp_records',
      'sleep_records',
      'waist_records',
      'medication_schedules',
      'medication_logs',
      'prn_medication_logs',
      'checkup_reminders',
      'lab_attachments',
    ];
    final union = tables
        .map((t) => 'SELECT COUNT(*) AS cnt FROM $t WHERE profile_id = ?')
        .join(' UNION ALL ');
    final res = await db.rawQuery(
      'SELECT COALESCE(SUM(cnt), 0) AS total FROM ($union)',
      List<Object?>.filled(tables.length, profileId),
    );
    return res.isNotEmpty ? ((res.first['total'] as num?)?.toInt() ?? 0) : 0;
  }

  Future<void> deleteProfile(int profileId) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('profile_settings',
          where: 'profile_id = ?', whereArgs: [profileId]);
      await txn.delete('card_settings',
          where: 'profile_id = ?', whereArgs: [profileId]);
      for (final t in [
        'bmi_records',
        'blood_pressure_records',
        'blood_sugar_records',
        'cholesterol_records',
        'uric_acid_records',
        'liver_records',
        'kidney_records',
        'hba1c_records',
        'spo2_temp_records',
        'sleep_records',
        'waist_records',
        'prn_medication_logs',
        'checkup_reminders',
        'bp_reminder_settings',
        'lab_attachments',
      ]) {
        await txn.delete(t, where: 'profile_id = ?', whereArgs: [profileId]);
      }
      final meds = await txn.query('medication_schedules',
          where: 'profile_id = ?', whereArgs: [profileId]);
      for (final m in meds) {
        final id = m['id'] as int?;
        if (id != null) {
          await txn.delete('medication_logs',
              where: 'schedule_id = ?', whereArgs: [id]);
        }
      }
      await txn.delete('medication_schedules',
          where: 'profile_id = ?', whereArgs: [profileId]);
      await txn.delete('medication_logs',
          where: 'profile_id = ?', whereArgs: [profileId]);
      await txn.delete('profiles', where: 'id = ?', whereArgs: [profileId]);
    });
    if (_activeProfileId == profileId) {
      _activeProfileId = null;
    }
  }

  Future<FamilyProfile> getActiveProfile() async {
    final db = await database;
    final pid = await _resolveActiveProfileId(db);
    final rows = await db.query('profiles', where: 'id = ?', whereArgs: [pid]);
    if (rows.isEmpty) {
      return const FamilyProfile(name: 'Pengguna', gender: Gender.male);
    }
    return FamilyProfile.fromMap(rows.first);
  }

  // --- Per-profile reference standards (profile_settings) ---
  Future<Map<String, dynamic>> _getProfileSettingsRow(Database db, int pid) async {
    final rows = await db.query('profile_settings',
        where: 'profile_id = ?', whereArgs: [pid]);
    if (rows.isEmpty) {
      await db.insert('profile_settings', {'profile_id': pid},
          conflictAlgorithm: ConflictAlgorithm.replace);
      return {'profile_id': pid};
    }
    return rows.first;
  }

  Future<void> saveProfileSettings(int profileId, Map<String, dynamic> values) async {
    final db = await database;
    await db.insert(
      'profile_settings',
      {...values, 'profile_id': profileId},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // --- Profile (legacy single-user entry point, now backed by the active family profile) ---
  Future<UserProfile> getProfile() async {
    final db = await database;
    final profile = await getActiveProfile();
    final settings = await _getProfileSettingsRow(db, profile.id ?? 1);
    final appRows = await db.query('user_profile', where: 'id = 1');
    final appRow = appRows.isNotEmpty ? appRows.first : const <String, Object?>{};

    return UserProfile(
      id: profile.id ?? 1,
      name: profile.name,
      gender: profile.gender,
      photoPath: profile.photoPath,
      appLockEnabled: (appRow['app_lock_enabled'] as int? ?? 0) == 1,
      onboardingCompleted: (appRow['onboarding_completed'] as int? ?? 1) == 1,
      medReminderEnabled: (appRow['med_reminder_enabled'] as int? ?? 1) == 1,
      lowStockAlertEnabled: (appRow['low_stock_alert_enabled'] as int? ?? 1) == 1,
      themeMode: AppThemeMode.fromKey(appRow['theme_mode'] as String?),
      largeTextEnabled: (appRow['large_text_enabled'] as int? ?? 0) == 1,
      highContrastEnabled: (appRow['high_contrast_enabled'] as int? ?? 0) == 1,
      preferredRefreshRate: (appRow['preferred_refresh_rate'] as num?)?.toDouble() ?? 60.0,
      bgUpdateCheckEnabled: (appRow['bg_update_check_enabled'] as int? ?? 1) == 1,
      bmiStandard: BmiStandard.fromKey(settings['bmi_standard'] as String?),
      bpStandard: BpStandard.fromKey(settings['bp_standard'] as String?),
      bloodSugarStandard:
          BloodSugarStandard.fromKey(settings['bs_standard'] as String?),
      cholesterolStandard:
          CholesterolStandard.fromKey(settings['chol_standard'] as String?),
      uricAcidStandard:
          UricAcidStandard.fromKey(settings['uric_standard'] as String?),
      liverStandard: LiverStandard.fromKey(settings['liver_standard'] as String?),
      kidneyStandard:
          KidneyStandard.fromKey(settings['kidney_standard'] as String?),
    );
  }

  Future<void> saveProfile(UserProfile profile) async {
    final db = await database;
    // Ensure the active family profile exists (brand-new DBs bootstrap it in
    // _onCreate, but custom test DBs opened at older versions may not).
    final pid = await ensureActiveProfileId();
    await db.update(
      'profiles',
      {
        'name': profile.name,
        'gender': profile.gender.name,
        'photo_path': profile.photoPath,
      },
      where: 'id = ?',
      whereArgs: [pid],
    );
    await saveProfileSettings(pid, {
      'bmi_standard': profile.bmiStandard.key,
      'bp_standard': profile.bpStandard.key,
      'bs_standard': profile.bloodSugarStandard.key,
      'chol_standard': profile.cholesterolStandard.key,
      'uric_standard': profile.uricAcidStandard.key,
      'liver_standard': profile.liverStandard.key,
      'kidney_standard': profile.kidneyStandard.key,
    });
    // The legacy single-row user_profile table still stores global app
    // settings (name/gender live on the multi-profile tables now), so it is
    // updated in place rather than replaced to keep its NOT NULL columns.
    await db.insert(
      'user_profile',
      {
        'id': 1,
        'name': profile.name,
        'gender': profile.gender.name,
        'photo_path': profile.photoPath,
        'app_lock_enabled': profile.appLockEnabled ? 1 : 0,
        'onboarding_completed': profile.onboardingCompleted ? 1 : 0,
        'med_reminder_enabled': profile.medReminderEnabled ? 1 : 0,
        'low_stock_alert_enabled': profile.lowStockAlertEnabled ? 1 : 0,
        'theme_mode': profile.themeMode.key,
        'large_text_enabled': profile.largeTextEnabled ? 1 : 0,
        'high_contrast_enabled': profile.highContrastEnabled ? 1 : 0,
        'preferred_refresh_rate': profile.preferredRefreshRate,
        'bg_update_check_enabled': profile.bgUpdateCheckEnabled ? 1 : 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // --- Card Settings ---
  Future<List<CardSetting>> getCardSettings({int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    final rows = await db.query('card_settings',
        where: 'profile_id = ?', whereArgs: [pid], orderBy: 'sort_order ASC');
    final parsed = rows.map(CardSetting.fromMap).whereType<CardSetting>().toList();
    final existingTypes = parsed.map((e) => e.type).toSet();
    for (final t in MetricCardType.values) {
      if (!existingTypes.contains(t)) {
        parsed.add(
          CardSetting(
            type: t,
            visible: !t.isOptional,
            sortOrder: parsed.length,
          ),
        );
      }
    }
    return parsed;
  }

  Future<void> saveCardSettings(List<CardSetting> settings) async {
    final db = await database;
    final pid = await _resolveActiveProfileId(db);
    final batch = db.batch();
    for (var i = 0; i < settings.length; i++) {
      batch.insert(
        'card_settings',
        {...settings[i].copyWith(sortOrder: i).toMap(), 'profile_id': pid},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  // --- BMI ---
  Future<List<BmiRecord>> getBmiRecords({int? profileId, int? limit}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    final rows = await db.query('bmi_records',
        where: 'profile_id = ?',
        whereArgs: [pid],
        orderBy: 'recorded_at DESC',
        limit: limit);
    return rows.map(BmiRecord.fromMap).toList();
  }

  Future<int> insertBmi(BmiRecord record, {int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    return db.insert('bmi_records', {...record.toMap(), 'profile_id': pid});
  }

  Future<void> updateBmi(BmiRecord record) async {
    if (record.id == null) return;
    final db = await database;
    await db.update(
      'bmi_records',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<void> deleteBmi(int id) async {
    final db = await database;
    await db.delete('bmi_records', where: 'id = ?', whereArgs: [id]);
  }

  // --- Blood Pressure + Heart Rate ---
  Future<List<BloodPressureRecord>> getBloodPressureRecords({int? profileId, int? limit}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    final rows = await db.query('blood_pressure_records',
        where: 'profile_id = ?',
        whereArgs: [pid],
        orderBy: 'recorded_at DESC',
        limit: limit);
    return rows.map(BloodPressureRecord.fromMap).toList();
  }

  Future<int> insertBloodPressure(BloodPressureRecord record, {int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    return db.insert('blood_pressure_records', {...record.toMap(), 'profile_id': pid});
  }

  Future<void> updateBloodPressure(BloodPressureRecord record) async {
    if (record.id == null) return;
    final db = await database;
    await db.update(
      'blood_pressure_records',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<void> deleteBloodPressure(int id) async {
    final db = await database;
    await db.delete('blood_pressure_records', where: 'id = ?', whereArgs: [id]);
  }

  // --- Blood Sugar ---
  Future<List<BloodSugarRecord>> getBloodSugarRecords({
    BloodSugarType? type,
    int? profileId,
    int? limit,
  }) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    final whereClauses = <String>['profile_id = ?'];
    final whereArgs = <Object?>[pid];
    if (type != null) {
      whereClauses.add('sugar_type = ?');
      whereArgs.add(type.key);
    }
    final rows = await db.query(
      'blood_sugar_records',
      where: whereClauses.join(' AND '),
      whereArgs: whereArgs,
      orderBy: 'recorded_at DESC',
      limit: limit,
    );
    return rows.map(BloodSugarRecord.fromMap).toList();
  }

  Future<int> insertBloodSugar(BloodSugarRecord record, {int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    return db.insert('blood_sugar_records', {...record.toMap(), 'profile_id': pid});
  }

  Future<void> updateBloodSugar(BloodSugarRecord record) async {
    if (record.id == null) return;
    final db = await database;
    await db.update(
      'blood_sugar_records',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<void> deleteBloodSugar(int id) async {
    final db = await database;
    await db.delete('blood_sugar_records', where: 'id = ?', whereArgs: [id]);
  }

  // --- Cholesterol ---
  Future<List<CholesterolRecord>> getCholesterolRecords({int? profileId, int? limit}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    final rows = await db.query('cholesterol_records',
        where: 'profile_id = ?',
        whereArgs: [pid],
        orderBy: 'recorded_at DESC',
        limit: limit);
    return rows.map(CholesterolRecord.fromMap).toList();
  }

  Future<int> insertCholesterol(CholesterolRecord record, {int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    return db.insert('cholesterol_records', {...record.toMap(), 'profile_id': pid});
  }

  Future<void> updateCholesterol(CholesterolRecord record) async {
    if (record.id == null) return;
    final db = await database;
    await db.update(
      'cholesterol_records',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<void> deleteCholesterol(int id) async {
    final db = await database;
    await db.delete('cholesterol_records', where: 'id = ?', whereArgs: [id]);
  }

  // --- Uric Acid ---
  Future<List<UricAcidRecord>> getUricAcidRecords({int? profileId, int? limit}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    final rows = await db.query('uric_acid_records',
        where: 'profile_id = ?',
        whereArgs: [pid],
        orderBy: 'recorded_at DESC',
        limit: limit);
    return rows.map(UricAcidRecord.fromMap).toList();
  }

  Future<int> insertUricAcid(UricAcidRecord record, {int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    return db.insert('uric_acid_records', {...record.toMap(), 'profile_id': pid});
  }

  Future<void> updateUricAcid(UricAcidRecord record) async {
    if (record.id == null) return;
    final db = await database;
    await db.update(
      'uric_acid_records',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<void> deleteUricAcid(int id) async {
    final db = await database;
    await db.delete('uric_acid_records', where: 'id = ?', whereArgs: [id]);
  }

  // --- Liver (SGOT / SGPT) ---
  Future<List<LiverRecord>> getLiverRecords({int? profileId, int? limit}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    final rows = await db.query('liver_records',
        where: 'profile_id = ?',
        whereArgs: [pid],
        orderBy: 'recorded_at DESC',
        limit: limit);
    return rows.map(LiverRecord.fromMap).toList();
  }

  Future<int> insertLiver(LiverRecord record, {int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    return db.insert('liver_records', {...record.toMap(), 'profile_id': pid});
  }

  Future<void> updateLiver(LiverRecord record) async {
    if (record.id == null) return;
    final db = await database;
    await db.update(
      'liver_records',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<void> deleteLiver(int id) async {
    final db = await database;
    await db.delete('liver_records', where: 'id = ?', whereArgs: [id]);
  }

  // --- Kidney (Ureum / Kreatinin) ---
  Future<List<KidneyRecord>> getKidneyRecords({int? profileId, int? limit}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    final rows = await db.query('kidney_records',
        where: 'profile_id = ?',
        whereArgs: [pid],
        orderBy: 'recorded_at DESC',
        limit: limit);
    return rows.map(KidneyRecord.fromMap).toList();
  }

  Future<int> insertKidney(KidneyRecord record, {int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    return db.insert('kidney_records', {...record.toMap(), 'profile_id': pid});
  }

  Future<void> updateKidney(KidneyRecord record) async {
    if (record.id == null) return;
    final db = await database;
    await db.update(
      'kidney_records',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<void> deleteKidney(int id) async {
    final db = await database;
    await db.delete('kidney_records', where: 'id = ?', whereArgs: [id]);
  }

  // --- Medications ---
  Future<List<MedicationSchedule>> getMedicationSchedules({int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    final rows = await db.query('medication_schedules',
        where: 'profile_id = ?', whereArgs: [pid], orderBy: 'created_at DESC');
    return rows.map(MedicationSchedule.fromMap).toList();
  }

  Future<List<MedicationSchedule>> getAllMedicationSchedules() async {
    final db = await database;
    final rows = await db.query('medication_schedules', orderBy: 'created_at DESC');
    return rows.map(MedicationSchedule.fromMap).toList();
  }

  Future<int> insertMedicationSchedule(MedicationSchedule schedule, {int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    return db.insert('medication_schedules', {...schedule.toMap(), 'profile_id': pid});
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

  Future<void> refillMedicationStock(int id, int addAmount) async {
    if (addAmount <= 0) return;
    final db = await database;
    final rows = await db.query(
      'medication_schedules',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isEmpty) return;
    final current = (rows.first['stock_count'] as num?)?.toInt() ?? 0;
    await db.update(
      'medication_schedules',
      {'stock_count': current + addAmount},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> deleteMedicationSchedule(
    int id, {
    bool deleteLogs = false,
  }) async {
    final db = await database;
    await db.delete('medication_schedules', where: 'id = ?', whereArgs: [id]);
    if (deleteLogs) {
      await db.delete('medication_logs', where: 'schedule_id = ?', whereArgs: [id]);
    }
  }

  Future<List<MedicationLog>> getMedicationLogs({String? dateKey, int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    final whereClauses = <String>['profile_id = ?'];
    final whereArgs = <Object?>[pid];
    if (dateKey != null) {
      whereClauses.add('date_key = ?');
      whereArgs.add(dateKey);
    }
    final rows = await db.query(
      'medication_logs',
      where: whereClauses.join(' AND '),
      whereArgs: whereArgs,
      orderBy: 'taken_at DESC',
    );
    return rows.map(MedicationLog.fromMap).toList();
  }

  Future<List<MedicationLog>> getMedicationLogsForDateAllProfiles(
    String dateKey,
  ) async {
    final db = await database;
    final rows = await db.query(
      'medication_logs',
      where: 'date_key = ?',
      whereArgs: [dateKey],
      orderBy: 'taken_at DESC',
    );
    return rows.map(MedicationLog.fromMap).toList();
  }

  Future<List<PrnMedicationLog>> getPrnMedicationLogs({
    String? dateKey,
    int? profileId,
  }) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    final whereClauses = <String>['profile_id = ?'];
    final whereArgs = <Object?>[pid];
    if (dateKey != null) {
      whereClauses.add('date_key = ?');
      whereArgs.add(dateKey);
    }
    final rows = await db.query(
      'prn_medication_logs',
      where: whereClauses.join(' AND '),
      whereArgs: whereArgs,
      orderBy: 'taken_at DESC',
    );
    return rows.map(PrnMedicationLog.fromMap).toList();
  }

  Future<int> insertPrnMedicationLog(
    PrnMedicationLog log, {
    int? profileId,
  }) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    return db.insert('prn_medication_logs', {...log.toMap(), 'profile_id': pid});
  }

  Future<void> deletePrnMedicationLog(int id) async {
    final db = await database;
    await db.delete('prn_medication_logs', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<CheckupReminder>> getCheckupReminders({int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    final rows = await db.query(
      'checkup_reminders',
      where: 'profile_id = ?',
      whereArgs: [pid],
      orderBy: 'next_date ASC',
    );
    return rows.map(CheckupReminder.fromMap).toList();
  }

  Future<List<CheckupReminder>> getAllCheckupReminders() async {
    final db = await database;
    final rows = await db.query('checkup_reminders', orderBy: 'next_date ASC');
    return rows.map(CheckupReminder.fromMap).toList();
  }

  Future<int> insertCheckupReminder(
    CheckupReminder reminder, {
    int? profileId,
  }) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    return db.insert('checkup_reminders', {...reminder.toMap(), 'profile_id': pid});
  }

  Future<void> updateCheckupReminder(CheckupReminder reminder) async {
    if (reminder.id == null) return;
    final db = await database;
    await db.update(
      'checkup_reminders',
      reminder.toMap(),
      where: 'id = ?',
      whereArgs: [reminder.id],
    );
  }

  Future<void> deleteCheckupReminder(int id) async {
    final db = await database;
    await db.delete('checkup_reminders', where: 'id = ?', whereArgs: [id]);
  }

  Future<BpReminderSetting> getBpReminderSetting({int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    final rows = await db.query(
      'bp_reminder_settings',
      where: 'profile_id = ?',
      whereArgs: [pid],
    );
    if (rows.isEmpty) return BpReminderSetting(profileId: pid);
    return BpReminderSetting.fromMap(rows.first);
  }

  Future<List<BpReminderSetting>> getAllBpReminderSettings() async {
    final db = await database;
    final rows = await db.query('bp_reminder_settings');
    return rows.map(BpReminderSetting.fromMap).toList();
  }

  Future<void> saveBpReminderSetting(BpReminderSetting setting) async {
    final db = await database;
    final pid = setting.profileId > 0
        ? setting.profileId
        : await _resolveActiveProfileId(db);
    await db.insert(
      'bp_reminder_settings',
      setting.copyWith(profileId: pid).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<LabAttachment>> getLabAttachments({int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    final rows = await db.query(
      'lab_attachments',
      where: 'profile_id = ?',
      whereArgs: [pid],
      orderBy: 'recorded_at DESC',
    );
    return rows.map(LabAttachment.fromMap).toList();
  }

  Future<int> insertLabAttachment(
    LabAttachment attachment, {
    int? profileId,
  }) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    return db.insert('lab_attachments', {...attachment.toMap(), 'profile_id': pid});
  }

  Future<void> deleteLabAttachment(int id) async {
    final db = await database;
    await db.delete('lab_attachments', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Hba1cRecord>> getHba1cRecords({int? profileId, int? limit}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    final rows = await db.query(
      'hba1c_records',
      where: 'profile_id = ?',
      whereArgs: [pid],
      orderBy: 'recorded_at DESC',
      limit: limit,
    );
    return rows.map(Hba1cRecord.fromMap).toList();
  }

  Future<int> insertHba1c(Hba1cRecord record, {int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    return db.insert('hba1c_records', {...record.toMap(), 'profile_id': pid});
  }

  Future<void> updateHba1c(Hba1cRecord record) async {
    if (record.id == null) return;
    final db = await database;
    await db.update(
      'hba1c_records',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<void> deleteHba1c(int id) async {
    final db = await database;
    await db.delete('hba1c_records', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Spo2TempRecord>> getSpo2TempRecords({
    int? profileId,
    int? limit,
  }) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    final rows = await db.query(
      'spo2_temp_records',
      where: 'profile_id = ?',
      whereArgs: [pid],
      orderBy: 'recorded_at DESC',
      limit: limit,
    );
    return rows.map(Spo2TempRecord.fromMap).toList();
  }

  Future<int> insertSpo2Temp(Spo2TempRecord record, {int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    return db.insert('spo2_temp_records', {...record.toMap(), 'profile_id': pid});
  }

  Future<void> updateSpo2Temp(Spo2TempRecord record) async {
    if (record.id == null) return;
    final db = await database;
    await db.update(
      'spo2_temp_records',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<void> deleteSpo2Temp(int id) async {
    final db = await database;
    await db.delete('spo2_temp_records', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<SleepRecord>> getSleepRecords({int? profileId, int? limit}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    final rows = await db.query(
      'sleep_records',
      where: 'profile_id = ?',
      whereArgs: [pid],
      orderBy: 'recorded_at DESC',
      limit: limit,
    );
    return rows.map(SleepRecord.fromMap).toList();
  }

  Future<int> insertSleep(SleepRecord record, {int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    return db.insert('sleep_records', {...record.toMap(), 'profile_id': pid});
  }

  Future<void> updateSleep(SleepRecord record) async {
    if (record.id == null) return;
    final db = await database;
    await db.update(
      'sleep_records',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<void> deleteSleep(int id) async {
    final db = await database;
    await db.delete('sleep_records', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<WaistRecord>> getWaistRecords({int? profileId, int? limit}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    final rows = await db.query(
      'waist_records',
      where: 'profile_id = ?',
      whereArgs: [pid],
      orderBy: 'recorded_at DESC',
      limit: limit,
    );
    return rows.map(WaistRecord.fromMap).toList();
  }

  Future<int> insertWaist(WaistRecord record, {int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    return db.insert('waist_records', {...record.toMap(), 'profile_id': pid});
  }

  Future<void> updateWaist(WaistRecord record) async {
    if (record.id == null) return;
    final db = await database;
    await db.update(
      'waist_records',
      record.toMap(),
      where: 'id = ?',
      whereArgs: [record.id],
    );
  }

  Future<void> deleteWaist(int id) async {
    final db = await database;
    await db.delete('waist_records', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> updateMedicationLogTakenAt(int id, DateTime takenAt) async {
    final db = await database;
    await db.update(
      'medication_logs',
      {'taken_at': takenAt.millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<({bool taken, int? remainingStock, bool isLowStock})>
      toggleMedicationTaken({
    required MedicationSchedule schedule,
    required String scheduledTime,
    required String dateKey,
  }) async {
    final db = await database;
    // Resolve outside the transaction to avoid nested DB access inside sqflite txn.
    final logProfileId = schedule.profileId ?? await ensureActiveProfileId();
    late bool nowTaken;
    int? remainingStock;
    bool isLowStock = false;

    await db.transaction((txn) async {
      final existing = await txn.query(
        'medication_logs',
        where: 'schedule_id = ? AND scheduled_time = ? AND date_key = ?',
        whereArgs: [schedule.id, scheduledTime, dateKey],
      );
      final schedRows = await txn.query(
        'medication_schedules',
        where: 'id = ?',
        whereArgs: [schedule.id],
      );
      final currentStock = schedRows.isNotEmpty
          ? (schedRows.first['stock_count'] as num?)?.toInt()
          : schedule.stockCount;
      final dose = schedRows.isNotEmpty
          ? ((schedRows.first['dose_per_intake'] as num?)?.toInt() ?? 1)
          : schedule.dosePerIntake;
      final threshold = schedRows.isNotEmpty
          ? ((schedRows.first['low_stock_threshold'] as num?)?.toInt() ?? 5)
          : schedule.lowStockThreshold;

      if (existing.isNotEmpty) {
        await txn.delete(
          'medication_logs',
          where: 'id = ?',
          whereArgs: [existing.first['id']],
        );
        nowTaken = false;
        if (currentStock != null) {
          remainingStock = currentStock + dose;
          await txn.update(
            'medication_schedules',
            {'stock_count': remainingStock},
            where: 'id = ?',
            whereArgs: [schedule.id],
          );
          isLowStock = remainingStock! <= threshold;
        }
      } else {
        await txn.insert(
          'medication_logs',
          MedicationLog(
            scheduleId: schedule.id!,
            medicationName: schedule.name,
            scheduledTime: scheduledTime,
            dateKey: dateKey,
            takenAt: DateTime.now(),
          ).toMap()
            ..['profile_id'] = logProfileId,
        );
        nowTaken = true;
        if (currentStock != null) {
          final next = currentStock - dose;
          remainingStock = next < 0 ? 0 : next;
          await txn.update(
            'medication_schedules',
            {'stock_count': remainingStock},
            where: 'id = ?',
            whereArgs: [schedule.id],
          );
          isLowStock = remainingStock! <= threshold;
        }
      }
    });

    return (
      taken: nowTaken,
      remainingStock: remainingStock,
      isLowStock: isLowStock,
    );
  }

  // --- Profile Stats ---
  Future<ProfileStats> getProfileStats({int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    const metricTables = [
      'bmi_records',
      'blood_pressure_records',
      'blood_sugar_records',
      'cholesterol_records',
      'uric_acid_records',
      'liver_records',
      'kidney_records',
      'hba1c_records',
      'spo2_temp_records',
      'sleep_records',
      'waist_records',
    ];
    final union = metricTables
        .map(
          (t) =>
              'SELECT COUNT(*) AS cnt, MAX(recorded_at) AS latest FROM $t WHERE profile_id = ?',
        )
        .join(' UNION ALL ');
    final res = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(cnt), 0) AS total,
        MAX(latest) AS latest,
        (SELECT COUNT(*) FROM medication_schedules WHERE active = 1 AND profile_id = ?) AS active_meds
      FROM ($union)
      ''',
      [pid, ...List<Object?>.filled(metricTables.length, pid)],
    );

    final row = res.isNotEmpty ? res.first : const <String, Object?>{};
    final total = (row['total'] as num?)?.toInt() ?? 0;
    final latestMs = (row['latest'] as num?)?.toInt();
    final activeMeds = (row['active_meds'] as num?)?.toInt() ?? 0;

    return ProfileStats(
      totalRecords: total,
      activeMedications: activeMeds,
      lastRecordedAt: latestMs != null
          ? DateTime.fromMillisecondsSinceEpoch(latestMs)
          : null,
    );
  }

  // --- Backup & Restore ---
  Future<Map<String, dynamic>> exportBackupMap({int? profileId}) async {
    final db = await database;
    final pid = profileId ?? await _resolveActiveProfileId(db);
    return {
      'app': 'Catat Sehat',
      'format': 'catatsehat',
      'schema_version': 15,
      'exported_at': DateTime.now().toIso8601String(),
      'user_profile': await db.query('user_profile'),
      'card_settings': await db.query('card_settings',
          where: 'profile_id = ?', whereArgs: [pid]),
      'profiles': await db.query('profiles',
          where: 'id = ?', whereArgs: [pid]),
      'profile_settings': await db.query('profile_settings',
          where: 'profile_id = ?', whereArgs: [pid]),
      'bmi_records': await db.query('bmi_records',
          where: 'profile_id = ?', whereArgs: [pid]),
      'blood_pressure_records': await db.query('blood_pressure_records',
          where: 'profile_id = ?', whereArgs: [pid]),
      'blood_sugar_records': await db.query('blood_sugar_records',
          where: 'profile_id = ?', whereArgs: [pid]),
      'cholesterol_records': await db.query('cholesterol_records',
          where: 'profile_id = ?', whereArgs: [pid]),
      'uric_acid_records': await db.query('uric_acid_records',
          where: 'profile_id = ?', whereArgs: [pid]),
      'liver_records': await db.query('liver_records',
          where: 'profile_id = ?', whereArgs: [pid]),
      'kidney_records': await db.query('kidney_records',
          where: 'profile_id = ?', whereArgs: [pid]),
      'hba1c_records': await db.query('hba1c_records',
          where: 'profile_id = ?', whereArgs: [pid]),
      'spo2_temp_records': await db.query('spo2_temp_records',
          where: 'profile_id = ?', whereArgs: [pid]),
      'sleep_records': await db.query('sleep_records',
          where: 'profile_id = ?', whereArgs: [pid]),
      'waist_records': await db.query('waist_records',
          where: 'profile_id = ?', whereArgs: [pid]),
      'medication_schedules': await db.query('medication_schedules',
          where: 'profile_id = ?', whereArgs: [pid]),
      'medication_logs': await db.query('medication_logs',
          where: 'profile_id = ?', whereArgs: [pid]),
      'prn_medication_logs': await db.query('prn_medication_logs',
          where: 'profile_id = ?', whereArgs: [pid]),
      'checkup_reminders': await db.query('checkup_reminders',
          where: 'profile_id = ?', whereArgs: [pid]),
      'bp_reminder_settings': await db.query('bp_reminder_settings',
          where: 'profile_id = ?', whereArgs: [pid]),
    };
  }

  Future<Map<String, dynamic>> exportAllProfilesBackupMap() async {
    final db = await database;
    return {
      'app': 'Catat Sehat',
      'format': 'catatsehat',
      'schema_version': 15,
      'exported_at': DateTime.now().toIso8601String(),
      'export_mode': 'all_profiles',
      'user_profile': await db.query('user_profile'),
      'profiles': await db.query('profiles'),
      'profile_settings': await db.query('profile_settings'),
      'card_settings': await db.query('card_settings'),
      'bmi_records': await db.query('bmi_records'),
      'blood_pressure_records': await db.query('blood_pressure_records'),
      'blood_sugar_records': await db.query('blood_sugar_records'),
      'cholesterol_records': await db.query('cholesterol_records'),
      'uric_acid_records': await db.query('uric_acid_records'),
      'liver_records': await db.query('liver_records'),
      'kidney_records': await db.query('kidney_records'),
      'hba1c_records': await db.query('hba1c_records'),
      'spo2_temp_records': await db.query('spo2_temp_records'),
      'sleep_records': await db.query('sleep_records'),
      'waist_records': await db.query('waist_records'),
      'medication_schedules': await db.query('medication_schedules'),
      'medication_logs': await db.query('medication_logs'),
      'prn_medication_logs': await db.query('prn_medication_logs'),
      'checkup_reminders': await db.query('checkup_reminders'),
      'bp_reminder_settings': await db.query('bp_reminder_settings'),
    };
  }

  Future<String> exportBackupJson() async {
    final data = await exportBackupMap();
    return const JsonEncoder.withIndent('  ').convert(data);
  }

  String _numKey(Object? v) {
    if (v == null) return '-';
    if (v is num) return v.toDouble().toStringAsFixed(2);
    return v.toString();
  }

  String _metricDedupKey(String table, Map<String, dynamic> r) {
    final ts = r['recorded_at']?.toString() ?? '0';
    return switch (table) {
      'bmi_records' =>
        '$ts|${_numKey(r['weight_kg'])}|${_numKey(r['height_cm'])}',
      'blood_pressure_records' =>
        '$ts|${r['systolic']}|${r['diastolic']}|${r['heart_rate'] ?? '-'}',
      'blood_sugar_records' =>
        '$ts|${_numKey(r['value_mg_dl'])}|${r['sugar_type'] ?? 'sewaktu'}',
      'cholesterol_records' =>
        '$ts|${_numKey(r['total_mg_dl'])}|${_numKey(r['ldl_mg_dl'])}|${_numKey(r['hdl_mg_dl'])}|${_numKey(r['triglycerides_mg_dl'])}',
      'uric_acid_records' => '$ts|${_numKey(r['value_mg_dl'])}',
      'liver_records' => '$ts|${_numKey(r['sgot'])}|${_numKey(r['sgpt'])}',
      'kidney_records' =>
        '$ts|${_numKey(r['ureum'])}|${_numKey(r['creatinine'])}',
      'hba1c_records' => '$ts|${_numKey(r['value_percent'])}',
      'spo2_temp_records' =>
        '$ts|${_numKey(r['spo2_percent'])}|${_numKey(r['temp_celsius'])}',
      'sleep_records' =>
        '$ts|${r['duration_minutes']}|${r['quality'] ?? 3}',
      'waist_records' => '$ts|${_numKey(r['circumference_cm'])}',
      'prn_medication_logs' =>
        '${r['taken_at']}|${(r['medication_name'] ?? '').toString().trim().toLowerCase()}|${r['dosage'] ?? ''}',
      'checkup_reminders' =>
        '${r['next_date']}|${(r['title'] ?? '').toString().trim().toLowerCase()}|${r['category'] ?? ''}',
      _ => '$ts|${jsonEncode(r)}',
    };
  }

  Future<RestoreResult> importBackupMap(
    Map<String, dynamic> data, {
    RestoreMode mode = RestoreMode.overwrite,
  }) async {
    if (data['app'] != 'Catat Sehat') {
      throw const FormatException('File bukan cadangan resmi Catat Sehat.');
    }

    final db = await database;
    final currentProfile = await getProfile();
    int addedRecords = 0;
    int skippedDuplicates = 0;
    int? nextActiveProfileId;

    List<Map<String, dynamic>> rowsOf(String key) {
      final raw = data[key];
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    }

    String? existingPhotoOrNull(Object? raw) {
      if (raw is! String) return null;
      final trimmed = raw.trim();
      if (trimmed.isEmpty) return null;
      return File(trimmed).existsSync() ? trimmed : null;
    }

    final importedProfiles = rowsOf('profiles');
    final isAllProfiles =
        data['export_mode'] == 'all_profiles' && importedProfiles.isNotEmpty;

    const psCols = [
      'bmi_standard',
      'bp_standard',
      'bs_standard',
      'chol_standard',
      'uric_standard',
      'liver_standard',
      'kidney_standard',
    ];

    await db.transaction((txn) async {
      final profileRows = rowsOf('user_profile');
      final importedProfileSettings = rowsOf('profile_settings');
      final oldToNewProfileId = <int, int>{};
      final newlyCreatedProfileIds = <int>{};

      if (isAllProfiles) {
        if (mode == RestoreMode.overwrite) {
          for (final t in const [
            'medication_logs',
            'medication_schedules',
            'prn_medication_logs',
            'checkup_reminders',
            'bp_reminder_settings',
            'bmi_records',
            'blood_pressure_records',
            'blood_sugar_records',
            'cholesterol_records',
            'uric_acid_records',
            'liver_records',
            'kidney_records',
            'hba1c_records',
            'spo2_temp_records',
            'sleep_records',
            'waist_records',
            'card_settings',
            'profile_settings',
            'profiles',
          ]) {
            await txn.delete(t);
          }

          for (final row in importedProfiles) {
            final oldId = (row['id'] as num?)?.toInt();
            final newId = await txn.insert('profiles', {
              'name': row['name'] ?? 'Pengguna',
              'gender': row['gender'] ?? 'male',
              'photo_path': existingPhotoOrNull(row['photo_path']),
            });
            if (oldId != null) oldToNewProfileId[oldId] = newId;
            newlyCreatedProfileIds.add(newId);
            nextActiveProfileId ??= newId;
          }

          if (profileRows.isNotEmpty) {
            var imported = UserProfile.fromMap(profileRows.first).copyWith(
              onboardingCompleted: true,
            );
            final validPhoto = existingPhotoOrNull(imported.photoPath);
            if (validPhoto == null) {
              imported = imported.copyWith(clearPhoto: true);
            }
            await txn.insert(
              'user_profile',
              imported.toMap(),
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
          if (nextActiveProfileId != null) {
            await _updateAppSettingsActiveProfile(txn, nextActiveProfileId);
          }
        } else {
          final existingProfiles = await txn.query('profiles');
          String profileKey(Map<String, dynamic> p) =>
              '${(p['name'] ?? '').toString().trim().toLowerCase()}|${p['gender'] ?? 'male'}';
          final existingByKey = <String, int>{};
          for (final p in existingProfiles) {
            final id = (p['id'] as num?)?.toInt();
            if (id != null) existingByKey[profileKey(p)] = id;
          }
          for (final row in importedProfiles) {
            final oldId = (row['id'] as num?)?.toInt();
            final key = profileKey(row);
            if (existingByKey.containsKey(key)) {
              if (oldId != null) oldToNewProfileId[oldId] = existingByKey[key]!;
              continue;
            }
            final newId = await txn.insert('profiles', {
              'name': row['name'] ?? 'Pengguna',
              'gender': row['gender'] ?? 'male',
              'photo_path': existingPhotoOrNull(row['photo_path']),
            });
            existingByKey[key] = newId;
            if (oldId != null) oldToNewProfileId[oldId] = newId;
            newlyCreatedProfileIds.add(newId);
          }
        }

        final fallbackPid = nextActiveProfileId ?? currentProfile.id;
        final configuredPs = <int>{};
        for (final ps in importedProfileSettings) {
          final oldPid = (ps['profile_id'] as num?)?.toInt();
          final targetPid = oldPid != null ? oldToNewProfileId[oldPid] : null;
          if (targetPid == null) continue;
          if (mode != RestoreMode.overwrite &&
              !newlyCreatedProfileIds.contains(targetPid)) {
            continue;
          }
          await txn.insert(
            'profile_settings',
            {
              'profile_id': targetPid,
              for (final col in psCols)
                if (ps[col] != null) col: ps[col],
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
          configuredPs.add(targetPid);
        }
        for (final pid in newlyCreatedProfileIds) {
          if (!configuredPs.contains(pid)) {
            await txn.insert(
              'profile_settings',
              {'profile_id': pid},
              conflictAlgorithm: ConflictAlgorithm.ignore,
            );
          }
        }

        for (final row in rowsOf('card_settings')) {
          final key = row['card_key'] as String?;
          if (key == null || MetricCardType.fromKey(key) == null) continue;
          final oldPid = (row['profile_id'] as num?)?.toInt();
          final targetPid =
              (oldPid != null ? oldToNewProfileId[oldPid] : null) ?? fallbackPid;
          if (mode != RestoreMode.overwrite &&
              !newlyCreatedProfileIds.contains(targetPid)) {
            continue;
          }
          await txn.insert(
            'card_settings',
            {
              'profile_id': targetPid,
              'card_key': key,
              'visible': row['visible'] ?? 1,
              'sort_order': row['sort_order'] ?? 0,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      } else {
        final targetProfileId = currentProfile.id;
        if (mode == RestoreMode.overwrite) {
          UserProfile? imported;
          if (profileRows.isNotEmpty) {
            imported = UserProfile.fromMap(profileRows.first).copyWith(
              onboardingCompleted: true,
            );
            final validPhoto = existingPhotoOrNull(imported.photoPath);
            if (validPhoto == null) {
              imported = imported.copyWith(
                photoPath: currentProfile.photoPath,
                clearPhoto: currentProfile.photoPath == null,
              );
            }
            await txn.update(
              'profiles',
              {
                'name': imported.name,
                'gender': imported.gender.name,
                'photo_path': imported.photoPath,
              },
              where: 'id = ?',
              whereArgs: [targetProfileId],
            );
            await txn.insert(
              'user_profile',
              imported.toMap(),
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          } else if (!currentProfile.onboardingCompleted) {
            await txn.insert(
              'user_profile',
              currentProfile.copyWith(onboardingCompleted: true).toMap(),
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }

          if (importedProfileSettings.isNotEmpty) {
            final ps = importedProfileSettings.first;
            await txn.insert(
              'profile_settings',
              {
                'profile_id': targetProfileId,
                for (final col in psCols)
                  if (ps[col] != null) col: ps[col],
              },
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          } else if (imported != null) {
            await txn.insert(
              'profile_settings',
              {
                'profile_id': targetProfileId,
                'bmi_standard': imported.bmiStandard.key,
                'bp_standard': imported.bpStandard.key,
                'bs_standard': imported.bloodSugarStandard.key,
                'chol_standard': imported.cholesterolStandard.key,
                'uric_standard': imported.uricAcidStandard.key,
                'liver_standard': imported.liverStandard.key,
                'kidney_standard': imported.kidneyStandard.key,
              },
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }

          final cardRows = rowsOf('card_settings');
          if (cardRows.isNotEmpty) {
            await txn.delete(
              'card_settings',
              where: 'profile_id = ?',
              whereArgs: [targetProfileId],
            );
            for (final row in cardRows) {
              final key = row['card_key'] as String?;
              if (key != null && MetricCardType.fromKey(key) != null) {
                await txn.insert(
                  'card_settings',
                  {
                    'profile_id': targetProfileId,
                    'card_key': key,
                    'visible': row['visible'] ?? 1,
                    'sort_order': row['sort_order'] ?? 0,
                  },
                  conflictAlgorithm: ConflictAlgorithm.replace,
                );
              }
            }
          }
        } else {
          // Merge mode preserves local settings; adopt imported name only if still default.
          UserProfile updatedProfile = currentProfile;
          bool shouldUpdateProfile = !currentProfile.onboardingCompleted;
          if (profileRows.isNotEmpty &&
              currentProfile.name.trim().toLowerCase() == 'pengguna') {
            final imported = UserProfile.fromMap(profileRows.first);
            if (imported.name.trim().toLowerCase() != 'pengguna') {
              updatedProfile = updatedProfile.copyWith(name: imported.name);
              shouldUpdateProfile = true;
            }
          }
          if (shouldUpdateProfile) {
            await txn.update(
              'profiles',
              {
                'name': updatedProfile.name,
                'gender': updatedProfile.gender.name,
              },
              where: 'id = ?',
              whereArgs: [targetProfileId],
            );
            await txn.insert(
              'user_profile',
              updatedProfile.copyWith(onboardingCompleted: true).toMap(),
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
      }

      final fallbackPid = nextActiveProfileId ?? currentProfile.id;

      int resolveTargetPid(Map<String, dynamic> row) {
        if (!isAllProfiles) return fallbackPid;
        final oldPid = (row['profile_id'] as num?)?.toInt();
        return (oldPid != null ? oldToNewProfileId[oldPid] : null) ?? fallbackPid;
      }

      Future<void> importMetricTable(
        String table,
        List<String> allowedColumns,
      ) async {
        final rows = rowsOf(table);
        if (mode == RestoreMode.overwrite) {
          if (isAllProfiles) {
            await txn.delete(table);
          } else {
            await txn.delete(
              table,
              where: 'profile_id = ?',
              whereArgs: [fallbackPid],
            );
          }
          for (final row in rows) {
            final sanitized = <String, dynamic>{};
            for (final col in allowedColumns) {
              if (col == 'id') continue;
              if (row.containsKey(col)) {
                sanitized[col] = row[col];
              }
            }
            if (sanitized.isEmpty) continue;
            sanitized['profile_id'] = resolveTargetPid(row);
            await txn.insert(table, sanitized);
            addedRecords++;
          }
          return;
        }

        final existingRows = isAllProfiles
            ? await txn.query(table)
            : await txn.query(
                table,
                where: 'profile_id = ?',
                whereArgs: [fallbackPid],
              );
        final seenKeys = existingRows
            .map((r) =>
                '${r['profile_id'] ?? fallbackPid}|${_metricDedupKey(table, r)}')
            .toSet();

        for (final row in rows) {
          final sanitized = <String, dynamic>{};
          for (final col in allowedColumns) {
            if (col == 'id') continue;
            if (row.containsKey(col)) {
              sanitized[col] = row[col];
            }
          }
          if (sanitized.isEmpty) continue;
          final targetPid = resolveTargetPid(row);
          sanitized['profile_id'] = targetPid;
          final key = '$targetPid|${_metricDedupKey(table, sanitized)}';
          if (seenKeys.contains(key)) {
            skippedDuplicates++;
            continue;
          }
          seenKeys.add(key);
          await txn.insert(table, sanitized);
          addedRecords++;
        }
      }

      await importMetricTable(
        'bmi_records',
        ['id', 'height_cm', 'weight_kg', 'recorded_at', 'notes'],
      );
      await importMetricTable(
        'blood_pressure_records',
        ['id', 'systolic', 'diastolic', 'heart_rate', 'recorded_at', 'notes'],
      );
      await importMetricTable(
        'blood_sugar_records',
        ['id', 'value_mg_dl', 'sugar_type', 'recorded_at', 'notes'],
      );
      await importMetricTable(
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
      );
      await importMetricTable(
        'uric_acid_records',
        ['id', 'value_mg_dl', 'recorded_at', 'notes'],
      );
      await importMetricTable(
        'liver_records',
        ['id', 'sgot', 'sgpt', 'recorded_at', 'notes'],
      );
      await importMetricTable(
        'kidney_records',
        ['id', 'ureum', 'creatinine', 'recorded_at', 'notes'],
      );
      await importMetricTable(
        'hba1c_records',
        ['id', 'value_percent', 'recorded_at', 'notes'],
      );
      await importMetricTable(
        'spo2_temp_records',
        ['id', 'spo2_percent', 'temp_celsius', 'recorded_at', 'notes'],
      );
      await importMetricTable(
        'sleep_records',
        ['id', 'duration_minutes', 'quality', 'bed_time', 'wake_time', 'recorded_at', 'notes'],
      );
      await importMetricTable(
        'waist_records',
        ['id', 'circumference_cm', 'recorded_at', 'notes'],
      );
      await importMetricTable(
        'prn_medication_logs',
        ['id', 'medication_name', 'dosage', 'form', 'reason', 'date_key', 'taken_at', 'notes'],
      );
      await importMetricTable(
        'checkup_reminders',
        ['id', 'title', 'category', 'next_date', 'interval_months', 'location', 'notes', 'active', 'created_at'],
      );

      for (final row in rowsOf('bp_reminder_settings')) {
        final targetPid = resolveTargetPid(row);
        if (mode == RestoreMode.overwrite || newlyCreatedProfileIds.contains(targetPid)) {
          await txn.insert(
            'bp_reminder_settings',
            {
              'profile_id': targetPid,
              'enabled': row['enabled'] ?? 0,
              'mode': row['mode'] ?? 'hbpm_7d',
              'morning_time': row['morning_time'] ?? '07:00',
              'evening_time': row['evening_time'] ?? '20:00',
              'hbpm_start_at': row['hbpm_start_at'],
              'hbpm_days': row['hbpm_days'] ?? 7,
            },
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      }

      const medScheduleCols = [
        'id',
        'name',
        'dosage',
        'form',
        'rule',
        'times_csv',
        'notes',
        'active',
        'stock_count',
        'dose_per_intake',
        'low_stock_threshold',
        'start_date',
        'duration_days',
        'created_at',
      ];

      final medRows = rowsOf('medication_schedules');
      final logRows = rowsOf('medication_logs');
      final oldToNewSchedId = <int, int>{};

      if (mode == RestoreMode.overwrite) {
        if (isAllProfiles) {
          await txn.delete('medication_logs');
          await txn.delete('medication_schedules');
        } else {
          await txn.delete(
            'medication_logs',
            where: 'profile_id = ?',
            whereArgs: [fallbackPid],
          );
          await txn.delete(
            'medication_schedules',
            where: 'profile_id = ?',
            whereArgs: [fallbackPid],
          );
        }

        for (final row in medRows) {
          final oldId = (row['id'] as num?)?.toInt();
          final sanitized = <String, dynamic>{};
          for (final col in medScheduleCols) {
            if (col == 'id') continue;
            if (row.containsKey(col)) sanitized[col] = row[col];
          }
          if (sanitized.isEmpty) continue;
          sanitized['profile_id'] = resolveTargetPid(row);
          final newId = await txn.insert('medication_schedules', sanitized);
          if (oldId != null) oldToNewSchedId[oldId] = newId;
        }
        for (final row in logRows) {
          final oldSchedId = (row['schedule_id'] as num?)?.toInt();
          final mappedId =
              oldSchedId != null ? oldToNewSchedId[oldSchedId] : null;
          if (mappedId == null) continue;
          await txn.insert('medication_logs', {
            'schedule_id': mappedId,
            'profile_id': resolveTargetPid(row),
            'medication_name': row['medication_name'] ?? '',
            'scheduled_time': row['scheduled_time'] ?? '',
            'date_key': row['date_key'] ?? '',
            'taken_at': row['taken_at'] ?? DateTime.now().millisecondsSinceEpoch,
          });
        }
      } else {
        final existingMeds = isAllProfiles
            ? await txn.query('medication_schedules')
            : await txn.query(
                'medication_schedules',
                where: 'profile_id = ?',
                whereArgs: [fallbackPid],
              );
        String schedKey(int pid, Map<String, dynamic> r) =>
            '$pid|${(r['name'] ?? '').toString().trim().toLowerCase()}|${(r['dosage'] ?? '').toString().trim().toLowerCase()}|${(r['times_csv'] ?? '').toString().trim()}';

        final keyToLocalId = <String, int>{};
        for (final m in existingMeds) {
          final id = (m['id'] as num?)?.toInt();
          final pid = (m['profile_id'] as num?)?.toInt() ?? fallbackPid;
          if (id != null) keyToLocalId[schedKey(pid, m)] = id;
        }

        for (final row in medRows) {
          final oldId = (row['id'] as num?)?.toInt();
          final targetPid = resolveTargetPid(row);
          final k = schedKey(targetPid, row);
          if (keyToLocalId.containsKey(k)) {
            if (oldId != null) oldToNewSchedId[oldId] = keyToLocalId[k]!;
            continue;
          }
          final sanitized = <String, dynamic>{};
          for (final col in medScheduleCols) {
            if (col == 'id') continue;
            if (row.containsKey(col)) sanitized[col] = row[col];
          }
          if (sanitized.isEmpty) continue;
          sanitized['profile_id'] = targetPid;
          final newId = await txn.insert('medication_schedules', sanitized);
          keyToLocalId[k] = newId;
          if (oldId != null) oldToNewSchedId[oldId] = newId;
        }

        final existingLogs = isAllProfiles
            ? await txn.query('medication_logs')
            : await txn.query(
                'medication_logs',
                where: 'profile_id = ?',
                whereArgs: [fallbackPid],
              );
        final seenLogs = existingLogs
            .map((l) =>
                '${l['profile_id'] ?? fallbackPid}|${l['schedule_id']}|${l['scheduled_time']}|${l['date_key']}')
            .toSet();
        for (final row in logRows) {
          final oldSchedId = (row['schedule_id'] as num?)?.toInt();
          if (oldSchedId == null) continue;
          final mappedId = oldToNewSchedId[oldSchedId];
          if (mappedId == null) continue;
          final targetPid = resolveTargetPid(row);
          final lk = '$targetPid|$mappedId|${row['scheduled_time']}|${row['date_key']}';
          if (seenLogs.contains(lk)) continue;
          seenLogs.add(lk);
          await txn.insert('medication_logs', {
            'schedule_id': mappedId,
            'profile_id': targetPid,
            'medication_name': row['medication_name'] ?? '',
            'scheduled_time': row['scheduled_time'] ?? '',
            'date_key': row['date_key'] ?? '',
            'taken_at': row['taken_at'] ?? DateTime.now().millisecondsSinceEpoch,
          });
        }
      }
    });

    if (nextActiveProfileId != null) {
      _activeProfileId = nextActiveProfileId;
    }

    return RestoreResult(
      addedRecords: addedRecords,
      skippedDuplicates: skippedDuplicates,
      mode: mode,
    );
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
