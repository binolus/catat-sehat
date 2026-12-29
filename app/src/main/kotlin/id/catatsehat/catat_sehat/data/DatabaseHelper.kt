package id.catatsehat.catat_sehat.data

import android.content.ContentValues
import android.content.Context
import android.database.Cursor
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper
import id.catatsehat.catat_sehat.models.*
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter

/**
 * Native Android SQLiteOpenHelper opening the exact v1.5.4 database path
 * (`app_flutter/catat_sehat.db`, schema v17) for seamless in-place upgrade.
 */
class DatabaseHelper private constructor(context: Context) : SQLiteOpenHelper(
    context.applicationContext,
    File(context.applicationContext.getDir("flutter", Context.MODE_PRIVATE), "catat_sehat.db").absolutePath,
    null,
    DB_VERSION
) {
    companion object {
        const val DB_VERSION = 18
        @Volatile
        private var INSTANCE: DatabaseHelper? = null

        fun getInstance(context: Context): DatabaseHelper {
            return INSTANCE ?: synchronized(this) {
                INSTANCE ?: DatabaseHelper(context.applicationContext).also { INSTANCE = it }
            }
        }

        fun formatDateKey(date: LocalDate = LocalDate.now()): String =
            date.format(DateTimeFormatter.ISO_LOCAL_DATE)
    }

    @Volatile
    private var cachedActiveProfileId: Int? = null

    val activeProfileId: Int
        get() = resolveActiveProfileId(writableDatabase)

    override fun onConfigure(db: SQLiteDatabase) {
        super.onConfigure(db)
        db.setForeignKeyConstraintsEnabled(true)
    }

    override fun onOpen(db: SQLiteDatabase) {
        super.onOpen(db)
        runCatching { db.enableWriteAheadLogging() }
    }

    override fun onCreate(db: SQLiteDatabase) {
        createAllTables(db)
        seedInitialData(db)
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {
        // Ensure all tables exist safely on upgrade from any earlier schema
        createAllTables(db)
        if (oldVersion < 18) {
            runCatching {
                db.execSQL("ALTER TABLE checkup_reminders ADD COLUMN remind_before_minutes INTEGER NOT NULL DEFAULT 60")
            }
        }
    }

    private fun createAllTables(db: SQLiteDatabase) {
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS profiles (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT NOT NULL,
                gender TEXT NOT NULL,
                photo_path TEXT
            )
        """)
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS app_settings (
                id INTEGER PRIMARY KEY CHECK (id = 1),
                active_profile_id INTEGER,
                last_notified_update_version TEXT,
                backup_reminder_enabled INTEGER NOT NULL DEFAULT 0,
                backup_reminder_interval_days INTEGER NOT NULL DEFAULT 30,
                last_backup_at INTEGER,
                health_connect_last_sync_at INTEGER
            )
        """)
        db.execSQL("""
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
        """)
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS user_profile (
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
        """)
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS card_settings (
                profile_id INTEGER NOT NULL,
                card_key TEXT NOT NULL,
                visible INTEGER NOT NULL,
                sort_order INTEGER NOT NULL,
                PRIMARY KEY (profile_id, card_key)
            )
        """)
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS bmi_records (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                profile_id INTEGER NOT NULL,
                weight_kg REAL NOT NULL,
                height_cm REAL NOT NULL,
                recorded_at INTEGER NOT NULL,
                notes TEXT
            )
        """)
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS blood_pressure_records (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                profile_id INTEGER NOT NULL,
                systolic INTEGER NOT NULL,
                diastolic INTEGER NOT NULL,
                heart_rate INTEGER,
                recorded_at INTEGER NOT NULL,
                notes TEXT
            )
        """)
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS blood_sugar_records (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                profile_id INTEGER NOT NULL,
                value_mg_dl REAL NOT NULL,
                sugar_type TEXT NOT NULL,
                recorded_at INTEGER NOT NULL,
                notes TEXT
            )
        """)
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS cholesterol_records (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                profile_id INTEGER NOT NULL,
                total_mg_dl REAL NOT NULL,
                ldl_mg_dl REAL,
                hdl_mg_dl REAL,
                triglycerides_mg_dl REAL,
                recorded_at INTEGER NOT NULL,
                notes TEXT
            )
        """)
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS uric_acid_records (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                profile_id INTEGER NOT NULL,
                value_mg_dl REAL NOT NULL,
                recorded_at INTEGER NOT NULL,
                notes TEXT
            )
        """)
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS liver_records (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                profile_id INTEGER,
                sgot REAL,
                sgpt REAL,
                recorded_at INTEGER NOT NULL,
                notes TEXT
            )
        """)
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS kidney_records (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                profile_id INTEGER,
                ureum REAL,
                creatinine REAL,
                recorded_at INTEGER NOT NULL,
                notes TEXT
            )
        """)
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS hba1c_records (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                profile_id INTEGER NOT NULL,
                value_percent REAL NOT NULL,
                recorded_at INTEGER NOT NULL,
                notes TEXT
            )
        """)
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS spo2_temp_records (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                profile_id INTEGER NOT NULL,
                spo2_percent REAL,
                temp_celsius REAL,
                recorded_at INTEGER NOT NULL,
                notes TEXT
            )
        """)
        db.execSQL("""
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
        """)
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS waist_records (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                profile_id INTEGER NOT NULL,
                circumference_cm REAL NOT NULL,
                recorded_at INTEGER NOT NULL,
                notes TEXT
            )
        """)
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS medication_schedules (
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
        """)
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS medication_logs (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                profile_id INTEGER NOT NULL,
                schedule_id INTEGER NOT NULL,
                medication_name TEXT NOT NULL,
                scheduled_time TEXT NOT NULL,
                date_key TEXT NOT NULL,
                taken_at INTEGER NOT NULL
            )
        """)
        db.execSQL("""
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
        """)
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS checkup_reminders (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                profile_id INTEGER NOT NULL,
                title TEXT NOT NULL,
                category TEXT NOT NULL,
                next_date INTEGER NOT NULL,
                remind_before_minutes INTEGER NOT NULL DEFAULT 60,
                interval_months INTEGER NOT NULL DEFAULT 0,
                location TEXT,
                notes TEXT,
                active INTEGER NOT NULL DEFAULT 1,
                created_at INTEGER NOT NULL
            )
        """)
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS bp_reminder_settings (
                profile_id INTEGER PRIMARY KEY,
                enabled INTEGER NOT NULL DEFAULT 0,
                mode TEXT NOT NULL DEFAULT 'hbpm_7d',
                morning_time TEXT NOT NULL DEFAULT '07:00',
                evening_time TEXT NOT NULL DEFAULT '20:00',
                hbpm_start_at INTEGER,
                hbpm_days INTEGER NOT NULL DEFAULT 7
            )
        """)
        db.execSQL("""
            CREATE TABLE IF NOT EXISTS lab_attachments (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                profile_id INTEGER NOT NULL,
                title TEXT NOT NULL,
                category TEXT NOT NULL,
                file_path TEXT NOT NULL,
                recorded_at INTEGER NOT NULL,
                notes TEXT
            )
        """)
    }

    private fun seedInitialData(db: SQLiteDatabase) {
        db.insertWithOnConflict("user_profile", null, ContentValues().apply {
            put("id", 1)
            put("name", "Pengguna")
            put("gender", Gender.MALE.key)
            put("onboarding_completed", 0)
            put("theme_mode", AppThemeMode.SYSTEM.key)
        }, SQLiteDatabase.CONFLICT_IGNORE)

        val seededId = db.insert("profiles", null, ContentValues().apply {
            put("name", "Pengguna")
            put("gender", Gender.MALE.key)
        }).toInt()

        db.insertWithOnConflict("app_settings", null, ContentValues().apply {
            put("id", 1)
            put("active_profile_id", seededId)
        }, SQLiteDatabase.CONFLICT_REPLACE)

        db.insertWithOnConflict("profile_settings", null, ContentValues().apply {
            put("profile_id", seededId)
        }, SQLiteDatabase.CONFLICT_REPLACE)

        MetricCardType.entries.forEachIndexed { idx, type ->
            db.insertWithOnConflict("card_settings", null, ContentValues().apply {
                put("profile_id", seededId)
                put("card_key", type.key)
                put("visible", if (type.isOptional) 0 else 1)
                put("sort_order", idx)
            }, SQLiteDatabase.CONFLICT_IGNORE)
        }
    }

    private fun resolveActiveProfileId(db: SQLiteDatabase): Int {
        cachedActiveProfileId?.let { return it }
        db.rawQuery("SELECT active_profile_id FROM app_settings WHERE id = 1", null).use { c ->
            if (c.moveToFirst() && !c.isNull(0)) {
                val id = c.getInt(0)
                cachedActiveProfileId = id
                return id
            }
        }
        db.rawQuery("SELECT id FROM profiles ORDER BY id ASC LIMIT 1", null).use { c ->
            if (c.moveToFirst()) {
                val id = c.getInt(0)
                setActiveProfileIdInternal(db, id)
                return id
            }
        }
        val newId = db.insert("profiles", null, ContentValues().apply {
            put("name", "Pengguna")
            put("gender", Gender.MALE.key)
        }).toInt()
        db.insertWithOnConflict("profile_settings", null, ContentValues().apply {
            put("profile_id", newId)
        }, SQLiteDatabase.CONFLICT_IGNORE)
        setActiveProfileIdInternal(db, newId)
        return newId
    }

    private fun setActiveProfileIdInternal(db: SQLiteDatabase, profileId: Int) {
        val updated = db.update("app_settings", ContentValues().apply {
            put("active_profile_id", profileId)
        }, "id = 1", null)
        if (updated == 0) {
            db.insertWithOnConflict("app_settings", null, ContentValues().apply {
                put("id", 1)
                put("active_profile_id", profileId)
            }, SQLiteDatabase.CONFLICT_REPLACE)
        }
        cachedActiveProfileId = profileId
    }

    // ─── Profile & Family Profiles ───
    fun getProfile(): UserProfile {
        val db = writableDatabase
        val pid = resolveActiveProfileId(db)

        var base = UserProfile()
        db.rawQuery("SELECT * FROM user_profile WHERE id = 1", null).use { c ->
            if (c.moveToFirst()) {
                base = UserProfile(
                    id = pid,
                    name = c.str("name")?.takeIf { it.isNotBlank() } ?: "Pengguna",
                    gender = Gender.fromString(c.str("gender")),
                    photoPath = c.str("photo_path")?.takeIf { it.isNotBlank() },
                    appLockEnabled = c.int("app_lock_enabled", 0) == 1,
                    onboardingCompleted = c.int("onboarding_completed", 1) == 1,
                    medReminderEnabled = c.int("med_reminder_enabled", 1) == 1,
                    lowStockAlertEnabled = c.int("low_stock_alert_enabled", 1) == 1,
                    themeMode = AppThemeMode.fromKey(c.str("theme_mode")),
                    largeTextEnabled = c.int("large_text_enabled", 0) == 1,
                    highContrastEnabled = c.int("high_contrast_enabled", 0) == 1,
                    preferredRefreshRate = c.dbl("preferred_refresh_rate", 60.0),
                    bgUpdateCheckEnabled = c.int("bg_update_check_enabled", 1) == 1,
                    bmiStandard = BmiStandard.fromKey(c.str("bmi_standard")),
                    bpStandard = BpStandard.fromKey(c.str("bp_standard")),
                    bloodSugarStandard = BloodSugarStandard.fromKey(c.str("bs_standard")),
                    cholesterolStandard = CholesterolStandard.fromKey(c.str("chol_standard")),
                    uricAcidStandard = UricAcidStandard.fromKey(c.str("uric_standard")),
                    liverStandard = LiverStandard.fromKey(c.str("liver_standard")),
                    kidneyStandard = KidneyStandard.fromKey(c.str("kidney_standard"))
                )
            }
        }

        // Overlay active family profile identity & standards
        db.rawQuery("SELECT name, gender, photo_path FROM profiles WHERE id = ?", arrayOf(pid.toString())).use { c ->
            if (c.moveToFirst()) {
                base = base.copy(
                    id = pid,
                    name = c.str("name")?.takeIf { it.isNotBlank() } ?: base.name,
                    gender = Gender.fromString(c.str("gender")),
                    photoPath = c.str("photo_path")?.takeIf { it.isNotBlank() }
                )
            }
        }
        db.rawQuery("SELECT * FROM profile_settings WHERE profile_id = ?", arrayOf(pid.toString())).use { c ->
            if (c.moveToFirst()) {
                base = base.copy(
                    bmiStandard = BmiStandard.fromKey(c.str("bmi_standard")),
                    bpStandard = BpStandard.fromKey(c.str("bp_standard")),
                    bloodSugarStandard = BloodSugarStandard.fromKey(c.str("bs_standard")),
                    cholesterolStandard = CholesterolStandard.fromKey(c.str("chol_standard")),
                    uricAcidStandard = UricAcidStandard.fromKey(c.str("uric_standard")),
                    liverStandard = LiverStandard.fromKey(c.str("liver_standard")),
                    kidneyStandard = KidneyStandard.fromKey(c.str("kidney_standard"))
                )
            }
        }
        return base
    }

    fun saveProfile(profile: UserProfile) {
        val db = writableDatabase
        val pid = resolveActiveProfileId(db)
        db.insertWithOnConflict("user_profile", null, ContentValues().apply {
            put("id", 1)
            put("name", profile.name)
            put("gender", profile.gender.key)
            put("photo_path", profile.photoPath)
            put("app_lock_enabled", if (profile.appLockEnabled) 1 else 0)
            put("onboarding_completed", if (profile.onboardingCompleted) 1 else 0)
            put("med_reminder_enabled", if (profile.medReminderEnabled) 1 else 0)
            put("low_stock_alert_enabled", if (profile.lowStockAlertEnabled) 1 else 0)
            put("theme_mode", profile.themeMode.key)
            put("large_text_enabled", if (profile.largeTextEnabled) 1 else 0)
            put("high_contrast_enabled", if (profile.highContrastEnabled) 1 else 0)
            put("preferred_refresh_rate", profile.preferredRefreshRate)
            put("bg_update_check_enabled", if (profile.bgUpdateCheckEnabled) 1 else 0)
            put("bmi_standard", profile.bmiStandard.key)
            put("bp_standard", profile.bpStandard.key)
            put("bs_standard", profile.bloodSugarStandard.key)
            put("chol_standard", profile.cholesterolStandard.key)
            put("uric_standard", profile.uricAcidStandard.key)
            put("liver_standard", profile.liverStandard.key)
            put("kidney_standard", profile.kidneyStandard.key)
        }, SQLiteDatabase.CONFLICT_REPLACE)

        db.update("profiles", ContentValues().apply {
            put("name", profile.name)
            put("gender", profile.gender.key)
            put("photo_path", profile.photoPath)
        }, "id = ?", arrayOf(pid.toString()))

        db.insertWithOnConflict("profile_settings", null, ContentValues().apply {
            put("profile_id", pid)
            put("bmi_standard", profile.bmiStandard.key)
            put("bp_standard", profile.bpStandard.key)
            put("bs_standard", profile.bloodSugarStandard.key)
            put("chol_standard", profile.cholesterolStandard.key)
            put("uric_standard", profile.uricAcidStandard.key)
            put("liver_standard", profile.liverStandard.key)
            put("kidney_standard", profile.kidneyStandard.key)
        }, SQLiteDatabase.CONFLICT_REPLACE)
    }

    fun getFamilyProfiles(): List<FamilyProfile> {
        val list = mutableListOf<FamilyProfile>()
        readableDatabase.rawQuery("SELECT id, name, gender, photo_path FROM profiles ORDER BY id ASC", null).use { c ->
            while (c.moveToNext()) {
                list += FamilyProfile(
                    id = c.getInt(0),
                    name = c.getString(1)?.takeIf { it.isNotBlank() } ?: "Pengguna",
                    gender = Gender.fromString(c.getString(2)),
                    photoPath = c.getString(3)?.takeIf { it.isNotBlank() }
                )
            }
        }
        return list
    }

    fun addFamilyProfile(name: String, gender: Gender, photoPath: String? = null): Int {
        val db = writableDatabase
        val id = db.insert("profiles", null, ContentValues().apply {
            put("name", name.trim().ifEmpty { "Anggota Keluarga" })
            put("gender", gender.key)
            put("photo_path", photoPath)
        }).toInt()
        db.insertWithOnConflict("profile_settings", null, ContentValues().apply {
            put("profile_id", id)
        }, SQLiteDatabase.CONFLICT_REPLACE)
        MetricCardType.entries.forEachIndexed { idx, type ->
            db.insertWithOnConflict("card_settings", null, ContentValues().apply {
                put("profile_id", id)
                put("card_key", type.key)
                put("visible", if (type.isOptional) 0 else 1)
                put("sort_order", idx)
            }, SQLiteDatabase.CONFLICT_IGNORE)
        }
        return id
    }

    fun switchProfile(profileId: Int) {
        setActiveProfileIdInternal(writableDatabase, profileId)
    }

    fun deleteFamilyProfile(profileId: Int): Boolean {
        val all = getFamilyProfiles()
        if (all.size <= 1) return false
        val db = writableDatabase
        db.beginTransaction()
        try {
            val args = arrayOf(profileId.toString())
            val tables = listOf(
                "bmi_records", "blood_pressure_records", "blood_sugar_records",
                "cholesterol_records", "uric_acid_records", "liver_records",
                "kidney_records", "hba1c_records", "spo2_temp_records",
                "sleep_records", "waist_records", "medication_logs",
                "medication_schedules", "prn_medication_logs", "checkup_reminders",
                "bp_reminder_settings", "lab_attachments", "card_settings", "profile_settings"
            )
            for (t in tables) db.delete(t, "profile_id = ?", args)
            db.delete("profiles", "id = ?", args)
            if (cachedActiveProfileId == profileId) {
                val fallback = all.first { it.id != profileId }.id!!
                setActiveProfileIdInternal(db, fallback)
            }
            db.setTransactionSuccessful()
            return true
        } finally {
            db.endTransaction()
        }
    }

    fun getProfileStats(): ProfileStats {
        val db = readableDatabase
        val pid = resolveActiveProfileId(writableDatabase).toString()
        val metricTables = listOf(
            "bmi_records", "blood_pressure_records", "blood_sugar_records",
            "cholesterol_records", "uric_acid_records", "liver_records",
            "kidney_records", "hba1c_records", "spo2_temp_records",
            "sleep_records", "waist_records"
        )
        var total = 0
        var lastMs: Long? = null
        for (t in metricTables) {
            db.rawQuery("SELECT COUNT(*), MAX(recorded_at) FROM $t WHERE profile_id = ?", arrayOf(pid)).use { c ->
                if (c.moveToFirst()) {
                    total += c.getInt(0)
                    if (!c.isNull(1)) {
                        val m = c.getLong(1)
                        if (lastMs == null || m > lastMs!!) lastMs = m
                    }
                }
            }
        }
        var activeMeds = 0
        db.rawQuery("SELECT COUNT(*) FROM medication_schedules WHERE profile_id = ? AND active = 1", arrayOf(pid)).use { c ->
            if (c.moveToFirst()) activeMeds = c.getInt(0)
        }
        return ProfileStats(total, activeMeds, lastMs)
    }

    // ─── Card Settings ───
    fun getCardSettings(): List<CardSetting> {
        val db = writableDatabase
        val pid = resolveActiveProfileId(db)
        val existing = mutableMapOf<MetricCardType, CardSetting>()
        db.rawQuery(
            "SELECT card_key, visible, sort_order FROM card_settings WHERE profile_id = ? ORDER BY sort_order ASC",
            arrayOf(pid.toString())
        ).use { c ->
            while (c.moveToNext()) {
                val type = MetricCardType.fromKey(c.getString(0)) ?: continue
                existing[type] = CardSetting(type, c.getInt(1) == 1, c.getInt(2))
            }
        }
        val result = mutableListOf<CardSetting>()
        var nextOrder = existing.values.maxOfOrNull { it.sortOrder }?.plus(1) ?: 0
        for (t in MetricCardType.entries) {
            val found = existing[t]
            if (found != null) {
                result += found
            } else {
                val cs = CardSetting(t, !t.isOptional, nextOrder++)
                db.insertWithOnConflict("card_settings", null, ContentValues().apply {
                    put("profile_id", pid)
                    put("card_key", cs.type.key)
                    put("visible", if (cs.visible) 1 else 0)
                    put("sort_order", cs.sortOrder)
                }, SQLiteDatabase.CONFLICT_IGNORE)
                result += cs
            }
        }
        return result.sortedBy { it.sortOrder }
    }

    fun saveCardSettings(settings: List<CardSetting>) {
        val db = writableDatabase
        val pid = resolveActiveProfileId(db)
        db.beginTransaction()
        try {
            settings.forEachIndexed { idx, cs ->
                db.insertWithOnConflict("card_settings", null, ContentValues().apply {
                    put("profile_id", pid)
                    put("card_key", cs.type.key)
                    put("visible", if (cs.visible) 1 else 0)
                    put("sort_order", idx)
                }, SQLiteDatabase.CONFLICT_REPLACE)
            }
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
    }

    // ─── Metric Records CRUD (11 metrics) ───
    fun getBmiRecords(limit: Int? = null): List<BmiRecord> = queryMetric("bmi_records", limit) { c ->
        BmiRecord(c.int("id"), c.dbl("weight_kg"), c.dbl("height_cm"), c.lng("recorded_at"), c.str("notes"))
    }
    fun saveBmiRecord(r: BmiRecord): Int = upsertMetric("bmi_records", r.id, ContentValues().apply {
        put("weight_kg", r.weightKg); put("height_cm", r.heightCm); put("recorded_at", r.recordedAtMs); put("notes", r.notes)
    })
    fun deleteBmiRecord(id: Int) = deleteById("bmi_records", id)

    fun getBloodPressureRecords(limit: Int? = null): List<BloodPressureRecord> = queryMetric("blood_pressure_records", limit) { c ->
        BloodPressureRecord(c.int("id"), c.int("systolic"), c.int("diastolic"), c.intOrNull("heart_rate"), c.lng("recorded_at"), c.str("notes"))
    }
    fun saveBloodPressureRecord(r: BloodPressureRecord): Int = upsertMetric("blood_pressure_records", r.id, ContentValues().apply {
        put("systolic", r.systolic); put("diastolic", r.diastolic)
        if (r.heartRate != null) put("heart_rate", r.heartRate) else putNull("heart_rate")
        put("recorded_at", r.recordedAtMs); put("notes", r.notes)
    })
    fun deleteBloodPressureRecord(id: Int) = deleteById("blood_pressure_records", id)

    fun getBloodSugarRecords(limit: Int? = null): List<BloodSugarRecord> = queryMetric("blood_sugar_records", limit) { c ->
        BloodSugarRecord(c.int("id"), c.dbl("value_mg_dl"), BloodSugarType.fromKey(c.str("sugar_type")), c.lng("recorded_at"), c.str("notes"))
    }
    fun saveBloodSugarRecord(r: BloodSugarRecord): Int = upsertMetric("blood_sugar_records", r.id, ContentValues().apply {
        put("value_mg_dl", r.valueMgDl); put("sugar_type", r.type.key); put("recorded_at", r.recordedAtMs); put("notes", r.notes)
    })
    fun deleteBloodSugarRecord(id: Int) = deleteById("blood_sugar_records", id)

    fun getCholesterolRecords(limit: Int? = null): List<CholesterolRecord> = queryMetric("cholesterol_records", limit) { c ->
        CholesterolRecord(c.int("id"), c.dbl("total_mg_dl"), c.dblOrNull("ldl_mg_dl"), c.dblOrNull("hdl_mg_dl"), c.dblOrNull("triglycerides_mg_dl"), c.lng("recorded_at"), c.str("notes"))
    }
    fun saveCholesterolRecord(r: CholesterolRecord): Int = upsertMetric("cholesterol_records", r.id, ContentValues().apply {
        put("total_mg_dl", r.totalMgDl)
        if (r.ldlMgDl != null) put("ldl_mg_dl", r.ldlMgDl) else putNull("ldl_mg_dl")
        if (r.hdlMgDl != null) put("hdl_mg_dl", r.hdlMgDl) else putNull("hdl_mg_dl")
        if (r.triglyceridesMgDl != null) put("triglycerides_mg_dl", r.triglyceridesMgDl) else putNull("triglycerides_mg_dl")
        put("recorded_at", r.recordedAtMs); put("notes", r.notes)
    })
    fun deleteCholesterolRecord(id: Int) = deleteById("cholesterol_records", id)

    fun getUricAcidRecords(limit: Int? = null): List<UricAcidRecord> = queryMetric("uric_acid_records", limit) { c ->
        UricAcidRecord(c.int("id"), c.dbl("value_mg_dl"), c.lng("recorded_at"), c.str("notes"))
    }
    fun saveUricAcidRecord(r: UricAcidRecord): Int = upsertMetric("uric_acid_records", r.id, ContentValues().apply {
        put("value_mg_dl", r.valueMgDl); put("recorded_at", r.recordedAtMs); put("notes", r.notes)
    })
    fun deleteUricAcidRecord(id: Int) = deleteById("uric_acid_records", id)

    fun getLiverRecords(limit: Int? = null): List<LiverRecord> = queryMetric("liver_records", limit) { c ->
        LiverRecord(c.int("id"), c.dblOrNull("sgot"), c.dblOrNull("sgpt"), c.lng("recorded_at"), c.str("notes"))
    }
    fun saveLiverRecord(r: LiverRecord): Int = upsertMetric("liver_records", r.id, ContentValues().apply {
        if (r.sgot != null) put("sgot", r.sgot) else putNull("sgot")
        if (r.sgpt != null) put("sgpt", r.sgpt) else putNull("sgpt")
        put("recorded_at", r.recordedAtMs); put("notes", r.notes)
    })
    fun deleteLiverRecord(id: Int) = deleteById("liver_records", id)

    fun getKidneyRecords(limit: Int? = null): List<KidneyRecord> = queryMetric("kidney_records", limit) { c ->
        KidneyRecord(c.int("id"), c.dblOrNull("ureum"), c.dblOrNull("creatinine"), c.lng("recorded_at"), c.str("notes"))
    }
    fun saveKidneyRecord(r: KidneyRecord): Int = upsertMetric("kidney_records", r.id, ContentValues().apply {
        if (r.ureum != null) put("ureum", r.ureum) else putNull("ureum")
        if (r.creatinine != null) put("creatinine", r.creatinine) else putNull("creatinine")
        put("recorded_at", r.recordedAtMs); put("notes", r.notes)
    })
    fun deleteKidneyRecord(id: Int) = deleteById("kidney_records", id)

    fun getHba1cRecords(limit: Int? = null): List<Hba1cRecord> = queryMetric("hba1c_records", limit) { c ->
        Hba1cRecord(c.int("id"), c.dbl("value_percent"), c.lng("recorded_at"), c.str("notes"))
    }
    fun saveHba1cRecord(r: Hba1cRecord): Int = upsertMetric("hba1c_records", r.id, ContentValues().apply {
        put("value_percent", r.valuePercent); put("recorded_at", r.recordedAtMs); put("notes", r.notes)
    })
    fun deleteHba1cRecord(id: Int) = deleteById("hba1c_records", id)

    fun getSpo2TempRecords(limit: Int? = null): List<Spo2TempRecord> = queryMetric("spo2_temp_records", limit) { c ->
        Spo2TempRecord(c.int("id"), c.dblOrNull("spo2_percent"), c.dblOrNull("temp_celsius"), c.lng("recorded_at"), c.str("notes"))
    }
    fun saveSpo2TempRecord(r: Spo2TempRecord): Int = upsertMetric("spo2_temp_records", r.id, ContentValues().apply {
        if (r.spo2Percent != null) put("spo2_percent", r.spo2Percent) else putNull("spo2_percent")
        if (r.tempCelsius != null) put("temp_celsius", r.tempCelsius) else putNull("temp_celsius")
        put("recorded_at", r.recordedAtMs); put("notes", r.notes)
    })
    fun deleteSpo2TempRecord(id: Int) = deleteById("spo2_temp_records", id)

    fun getSleepRecords(limit: Int? = null): List<SleepRecord> = queryMetric("sleep_records", limit) { c ->
        SleepRecord(c.int("id"), c.int("duration_minutes"), c.int("quality", 3), c.str("bed_time"), c.str("wake_time"), c.lng("recorded_at"), c.str("notes"))
    }
    fun saveSleepRecord(r: SleepRecord): Int = upsertMetric("sleep_records", r.id, ContentValues().apply {
        put("duration_minutes", r.durationMinutes); put("quality", r.quality)
        put("bed_time", r.bedTime); put("wake_time", r.wakeTime); put("recorded_at", r.recordedAtMs); put("notes", r.notes)
    })
    fun deleteSleepRecord(id: Int) = deleteById("sleep_records", id)

    fun getWaistRecords(limit: Int? = null): List<WaistRecord> = queryMetric("waist_records", limit) { c ->
        WaistRecord(c.int("id"), c.dbl("circumference_cm"), c.lng("recorded_at"), c.str("notes"))
    }
    fun saveWaistRecord(r: WaistRecord): Int = upsertMetric("waist_records", r.id, ContentValues().apply {
        put("circumference_cm", r.circumferenceCm); put("recorded_at", r.recordedAtMs); put("notes", r.notes)
    })
    fun deleteWaistRecord(id: Int) = deleteById("waist_records", id)

    // ─── Medications & PRN Logs ───
    fun getMedicationSchedules(allProfiles: Boolean = false): List<MedicationSchedule> {
        val db = readableDatabase
        val pid = resolveActiveProfileId(writableDatabase)
        val sql = if (allProfiles) {
            "SELECT * FROM medication_schedules ORDER BY active DESC, created_at DESC"
        } else {
            "SELECT * FROM medication_schedules WHERE profile_id = ? ORDER BY active DESC, created_at DESC"
        }
        val args = if (allProfiles) null else arrayOf(pid.toString())
        val out = mutableListOf<MedicationSchedule>()
        db.rawQuery(sql, args).use { c ->
            while (c.moveToNext()) {
                val csv = c.str("times_csv").orEmpty().trim()
                val times = if (csv.isEmpty()) emptyList() else csv.split(",").map { it.trim() }.filter { it.isNotEmpty() }
                out += MedicationSchedule(
                    id = c.int("id"),
                    profileId = c.intOrNull("profile_id"),
                    name = c.str("name").orEmpty(),
                    dosage = c.str("dosage").orEmpty(),
                    form = c.str("form") ?: "Tablet",
                    rule = c.str("rule") ?: "Sesudah Makan",
                    times = times,
                    active = c.int("active", 1) == 1,
                    notes = c.str("notes"),
                    stockCount = c.intOrNull("stock_count"),
                    dosePerIntake = c.int("dose_per_intake", 1),
                    lowStockThreshold = c.int("low_stock_threshold", 5),
                    startDateIso = c.str("start_date"),
                    durationDays = c.intOrNull("duration_days"),
                    createdAtMs = c.lng("created_at")
                )
            }
        }
        return out
    }

    fun saveMedicationSchedule(s: MedicationSchedule): Int {
        val db = writableDatabase
        val pid = s.profileId ?: resolveActiveProfileId(db)
        val cv = ContentValues().apply {
            put("profile_id", pid)
            put("name", s.name.trim())
            put("dosage", s.dosage.trim())
            put("form", s.form)
            put("rule", s.rule)
            put("times_csv", s.times.joinToString(","))
            put("active", if (s.active) 1 else 0)
            put("notes", s.notes)
            if (s.stockCount != null) put("stock_count", s.stockCount) else putNull("stock_count")
            put("dose_per_intake", s.dosePerIntake)
            put("low_stock_threshold", s.lowStockThreshold)
            put("start_date", s.startDateIso)
            if (s.durationDays != null) put("duration_days", s.durationDays) else putNull("duration_days")
            put("created_at", s.createdAtMs)
        }
        return if (s.id == null) {
            db.insert("medication_schedules", null, cv).toInt()
        } else {
            db.update("medication_schedules", cv, "id = ?", arrayOf(s.id.toString()))
            s.id
        }
    }

    fun deleteMedicationSchedule(id: Int, deleteLogs: Boolean = false) {
        val db = writableDatabase
        if (deleteLogs) db.delete("medication_logs", "schedule_id = ?", arrayOf(id.toString()))
        db.delete("medication_schedules", "id = ?", arrayOf(id.toString()))
    }

    fun getMedicationLogs(dateKey: String? = null, limit: Int = 200): List<MedicationLog> {
        val pid = resolveActiveProfileId(writableDatabase).toString()
        val sql = if (dateKey != null) {
            "SELECT * FROM medication_logs WHERE profile_id = ? AND date_key = ? ORDER BY taken_at DESC LIMIT $limit"
        } else {
            "SELECT * FROM medication_logs WHERE profile_id = ? ORDER BY taken_at DESC LIMIT $limit"
        }
        val args = if (dateKey != null) arrayOf(pid, dateKey) else arrayOf(pid)
        val out = mutableListOf<MedicationLog>()
        readableDatabase.rawQuery(sql, args).use { c ->
            while (c.moveToNext()) {
                out += MedicationLog(
                    id = c.int("id"),
                    scheduleId = c.int("schedule_id"),
                    medicationName = c.str("medication_name").orEmpty(),
                    scheduledTime = c.str("scheduled_time").orEmpty(),
                    dateKey = c.str("date_key").orEmpty(),
                    takenAtMs = c.lng("taken_at")
                )
            }
        }
        return out
    }

    fun toggleMedicationTaken(
        schedule: MedicationSchedule,
        scheduledTime: String,
        dateKey: String = formatDateKey(),
        takenAtMs: Long = System.currentTimeMillis()
    ): MedicationToggleResult {
        val db = writableDatabase
        val pid = resolveActiveProfileId(db)
        val sid = schedule.id ?: return MedicationToggleResult(false)
        var existingId: Int? = null
        db.rawQuery(
            "SELECT id FROM medication_logs WHERE profile_id = ? AND schedule_id = ? AND scheduled_time = ? AND date_key = ? LIMIT 1",
            arrayOf(pid.toString(), sid.toString(), scheduledTime, dateKey)
        ).use { c ->
            if (c.moveToFirst()) existingId = c.getInt(0)
        }
        return if (existingId != null) {
            db.delete("medication_logs", "id = ?", arrayOf(existingId.toString()))
            var newStock = schedule.stockCount
            if (newStock != null) {
                newStock += schedule.dosePerIntake
                db.update("medication_schedules", ContentValues().apply { put("stock_count", newStock) }, "id = ?", arrayOf(sid.toString()))
            }
            MedicationToggleResult(false, newStock, false)
        } else {
            db.insert("medication_logs", null, ContentValues().apply {
                put("profile_id", pid)
                put("schedule_id", sid)
                put("medication_name", schedule.name)
                put("scheduled_time", scheduledTime)
                put("date_key", dateKey)
                put("taken_at", takenAtMs)
            })
            var newStock = schedule.stockCount
            var low = false
            if (newStock != null) {
                newStock = (newStock - schedule.dosePerIntake).coerceAtLeast(0)
                low = newStock <= schedule.lowStockThreshold
                db.update("medication_schedules", ContentValues().apply { put("stock_count", newStock) }, "id = ?", arrayOf(sid.toString()))
            }
            MedicationToggleResult(true, newStock, low)
        }
    }

    fun getPrnMedicationLogs(limit: Int = 200): List<PrnMedicationLog> {
        val pid = resolveActiveProfileId(writableDatabase).toString()
        val out = mutableListOf<PrnMedicationLog>()
        readableDatabase.rawQuery(
            "SELECT * FROM prn_medication_logs WHERE profile_id = ? ORDER BY taken_at DESC LIMIT $limit",
            arrayOf(pid)
        ).use { c ->
            while (c.moveToNext()) {
                out += PrnMedicationLog(
                    id = c.int("id"),
                    medicationName = c.str("medication_name").orEmpty(),
                    dosage = c.str("dosage").orEmpty(),
                    form = c.str("form") ?: "Tablet",
                    reason = c.str("reason").orEmpty(),
                    dateKey = c.str("date_key").orEmpty(),
                    takenAtMs = c.lng("taken_at"),
                    notes = c.str("notes")
                )
            }
        }
        return out
    }

    fun savePrnMedicationLog(log: PrnMedicationLog): Int {
        val db = writableDatabase
        val pid = resolveActiveProfileId(db)
        val cv = ContentValues().apply {
            put("profile_id", pid)
            put("medication_name", log.medicationName.trim())
            put("dosage", log.dosage.trim())
            put("form", log.form)
            put("reason", log.reason.trim())
            put("date_key", log.dateKey)
            put("taken_at", log.takenAtMs)
            put("notes", log.notes)
        }
        return if (log.id == null) db.insert("prn_medication_logs", null, cv).toInt()
        else { db.update("prn_medication_logs", cv, "id = ?", arrayOf(log.id.toString())); log.id }
    }

    fun deletePrnMedicationLog(id: Int) = deleteById("prn_medication_logs", id)

    fun updateMedicationLogTime(id: Int, takenAtMs: Long) {
        writableDatabase.update(
            "medication_logs",
            ContentValues().apply { put("taken_at", takenAtMs) },
            "id = ?",
            arrayOf(id.toString())
        )
    }

    fun deleteMedicationLog(id: Int) = deleteById("medication_logs", id)

    fun updatePrnMedicationLogTime(id: Int, takenAtMs: Long) {
        writableDatabase.update(
            "prn_medication_logs",
            ContentValues().apply { put("taken_at", takenAtMs) },
            "id = ?",
            arrayOf(id.toString())
        )
    }

    // ─── Checkup Reminders, BP Reminder Settings & Lab Attachments ───
    fun getCheckupReminders(allProfiles: Boolean = false): List<CheckupReminder> {
        val pid = resolveActiveProfileId(writableDatabase).toString()
        val sql = if (allProfiles) "SELECT * FROM checkup_reminders ORDER BY active DESC, next_date ASC"
        else "SELECT * FROM checkup_reminders WHERE profile_id = ? ORDER BY active DESC, next_date ASC"
        val out = mutableListOf<CheckupReminder>()
        readableDatabase.rawQuery(sql, if (allProfiles) null else arrayOf(pid)).use { c ->
            while (c.moveToNext()) {
                out += CheckupReminder(
                    id = c.int("id"),
                    profileId = c.intOrNull("profile_id"),
                    title = c.str("title").orEmpty(),
                    category = CheckupCategory.fromKey(c.str("category")),
                    nextDateMs = c.lng("next_date"),
                    remindBeforeMinutes = c.int("remind_before_minutes", 60),
                    intervalMonths = c.int("interval_months", 0),
                    location = c.str("location"),
                    notes = c.str("notes"),
                    active = c.int("active", 1) == 1,
                    createdAtMs = c.lng("created_at")
                )
            }
        }
        return out
    }

    fun saveCheckupReminder(r: CheckupReminder): Int {
        val db = writableDatabase
        val pid = r.profileId ?: resolveActiveProfileId(db)
        val cv = ContentValues().apply {
            put("profile_id", pid)
            put("title", r.title.trim())
            put("category", r.category.key)
            put("next_date", r.nextDateMs)
            put("remind_before_minutes", r.remindBeforeMinutes.coerceAtLeast(0))
            put("interval_months", r.intervalMonths)
            put("location", r.location)
            put("notes", r.notes)
            put("active", if (r.active) 1 else 0)
            put("created_at", r.createdAtMs)
        }
        return if (r.id == null) db.insert("checkup_reminders", null, cv).toInt()
        else { db.update("checkup_reminders", cv, "id = ?", arrayOf(r.id.toString())); r.id }
    }

    fun deleteCheckupReminder(id: Int) = deleteById("checkup_reminders", id)

    fun getBpReminderSetting(): BpReminderSetting {
        val pid = resolveActiveProfileId(writableDatabase)
        readableDatabase.rawQuery("SELECT * FROM bp_reminder_settings WHERE profile_id = ?", arrayOf(pid.toString())).use { c ->
            if (c.moveToFirst()) {
                return BpReminderSetting(
                    profileId = pid,
                    enabled = c.int("enabled", 0) == 1,
                    mode = BpReminderMode.fromKey(c.str("mode")),
                    morningTime = c.str("morning_time") ?: "07:00",
                    eveningTime = c.str("evening_time") ?: "20:00",
                    hbpmStartAtMs = c.lngOrNull("hbpm_start_at"),
                    hbpmDays = c.int("hbpm_days", 7)
                )
            }
        }
        return BpReminderSetting(profileId = pid)
    }

    fun saveBpReminderSetting(s: BpReminderSetting) {
        val pid = resolveActiveProfileId(writableDatabase)
        writableDatabase.insertWithOnConflict("bp_reminder_settings", null, ContentValues().apply {
            put("profile_id", pid)
            put("enabled", if (s.enabled) 1 else 0)
            put("mode", s.mode.key)
            put("morning_time", s.morningTime)
            put("evening_time", s.eveningTime)
            if (s.hbpmStartAtMs != null) put("hbpm_start_at", s.hbpmStartAtMs) else putNull("hbpm_start_at")
            put("hbpm_days", s.hbpmDays)
        }, SQLiteDatabase.CONFLICT_REPLACE)
    }

    fun getLabAttachments(): List<LabAttachment> = queryMetric("lab_attachments", null) { c ->
        LabAttachment(c.int("id"), c.str("title").orEmpty(), AttachmentCategory.fromKey(c.str("category")), c.str("file_path").orEmpty(), c.lng("recorded_at"), c.str("notes"))
    }

    fun saveLabAttachment(a: LabAttachment): Int = upsertMetric("lab_attachments", a.id, ContentValues().apply {
        put("title", a.title.trim()); put("category", a.category.key); put("file_path", a.filePath)
        put("recorded_at", a.recordedAtMs); put("notes", a.notes)
    })

    fun deleteLabAttachment(id: Int) = deleteById("lab_attachments", id)

    // ─── App Settings (Backup Reminder & Health Connect Sync) ───
    fun getBackupReminderConfig(): BackupReminderConfig {
        readableDatabase.rawQuery(
            "SELECT backup_reminder_enabled, backup_reminder_interval_days, last_backup_at FROM app_settings WHERE id = 1",
            null
        ).use { c ->
            if (c.moveToFirst()) {
                return BackupReminderConfig(
                    enabled = c.int("backup_reminder_enabled", 0) == 1,
                    intervalDays = c.int("backup_reminder_interval_days", 30),
                    lastBackupAtMs = c.lngOrNull("last_backup_at")
                )
            }
        }
        return BackupReminderConfig()
    }

    fun saveBackupReminderConfig(enabled: Boolean, intervalDays: Int, lastBackupAtMs: Long? = null) {
        val cv = ContentValues().apply {
            put("backup_reminder_enabled", if (enabled) 1 else 0)
            put("backup_reminder_interval_days", intervalDays)
            if (lastBackupAtMs != null) put("last_backup_at", lastBackupAtMs)
        }
        val db = writableDatabase
        if (db.update("app_settings", cv, "id = 1", null) == 0) {
            cv.put("id", 1)
            cv.put("active_profile_id", resolveActiveProfileId(db))
            db.insert("app_settings", null, cv)
        }
    }

    fun markBackupCompleted(nowMs: Long = System.currentTimeMillis()) {
        val cfg = getBackupReminderConfig()
        saveBackupReminderConfig(cfg.enabled, cfg.intervalDays, nowMs)
    }

    fun getHealthConnectLastSyncMs(): Long? {
        readableDatabase.rawQuery("SELECT health_connect_last_sync_at FROM app_settings WHERE id = 1", null).use { c ->
            if (c.moveToFirst() && !c.isNull(0)) return c.getLong(0)
        }
        return null
    }

    fun setHealthConnectLastSyncMs(ms: Long) {
        writableDatabase.update("app_settings", ContentValues().apply {
            put("health_connect_last_sync_at", ms)
        }, "id = 1", null)
    }

    // ─── Backup Export / Import (100% compatible with v1.5.4 JSON schema) ───
    fun exportBackupJson(allProfiles: Boolean = false): JSONObject {
        val db = readableDatabase
        val pid = resolveActiveProfileId(writableDatabase).toString()
        val root = JSONObject().apply {
            put("app", "Catat Sehat")
            put("format", "catatsehat")
            put("schema_version", 15)
            put("exported_at", Instant.now().toString())
            if (allProfiles) put("export_mode", "all_profiles")
        }

        fun dump(table: String, where: String? = null, args: Array<String>? = null): JSONArray {
            val arr = JSONArray()
            val sql = if (where != null) "SELECT * FROM $table WHERE $where" else "SELECT * FROM $table"
            db.rawQuery(sql, args).use { c ->
                while (c.moveToNext()) {
                    val obj = JSONObject()
                    for (i in 0 until c.columnCount) {
                        val col = c.getColumnName(i)
                        when (c.getType(i)) {
                            Cursor.FIELD_TYPE_NULL -> obj.put(col, JSONObject.NULL)
                            Cursor.FIELD_TYPE_INTEGER -> obj.put(col, c.getLong(i))
                            Cursor.FIELD_TYPE_FLOAT -> obj.put(col, c.getDouble(i))
                            Cursor.FIELD_TYPE_STRING -> obj.put(col, c.getString(i))
                        }
                    }
                    arr.put(obj)
                }
            }
            return arr
        }

        val wherePid = if (allProfiles) null else "profile_id = ?"
        val pidArgs = if (allProfiles) null else arrayOf(pid)

        root.put("user_profile", dump("user_profile"))
        root.put("profiles", dump("profiles", if (allProfiles) null else "id = ?", pidArgs))
        root.put("profile_settings", dump("profile_settings", wherePid, pidArgs))
        root.put("card_settings", dump("card_settings", wherePid, pidArgs))
        for (t in listOf(
            "bmi_records", "blood_pressure_records", "blood_sugar_records",
            "cholesterol_records", "uric_acid_records", "liver_records",
            "kidney_records", "hba1c_records", "spo2_temp_records",
            "sleep_records", "waist_records", "medication_schedules",
            "medication_logs", "prn_medication_logs", "checkup_reminders",
            "bp_reminder_settings"
        )) {
            root.put(t, dump(t, wherePid, pidArgs))
        }
        return root
    }

    fun importBackupJson(data: JSONObject, mode: RestoreMode = RestoreMode.MERGE): RestoreResult {
        if (data.optString("app") != "Catat Sehat") {
            throw BackupException("File bukan cadangan resmi Catat Sehat.")
        }
        val db = writableDatabase
        var added = 0
        var skipped = 0
        val currentPid = resolveActiveProfileId(db)

        val metricTables = listOf(
            "bmi_records", "blood_pressure_records", "blood_sugar_records",
            "cholesterol_records", "uric_acid_records", "liver_records",
            "kidney_records", "hba1c_records", "spo2_temp_records",
            "sleep_records", "waist_records", "prn_medication_logs", "checkup_reminders"
        )

        db.beginTransaction()
        try {
            if (mode == RestoreMode.OVERWRITE) {
                val pArg = arrayOf(currentPid.toString())
                for (t in metricTables + listOf("medication_logs", "medication_schedules", "bp_reminder_settings")) {
                    db.delete(t, "profile_id = ?", pArg)
                }
            }

            // Restore schedules & map old -> new schedule IDs
            val schedIdMap = mutableMapOf<Int, Int>()
            val schedulesArr = data.optJSONArray("medication_schedules")
            if (schedulesArr != null) {
                for (i in 0 until schedulesArr.length()) {
                    val obj = schedulesArr.optJSONObject(i) ?: continue
                    val oldId = obj.optInt("id", -1)
                    val cv = jsonToContentValues(obj, exclude = setOf("id", "profile_id")).apply {
                        put("profile_id", currentPid)
                    }
                    val newId = db.insert("medication_schedules", null, cv).toInt()
                    if (oldId > 0) schedIdMap[oldId] = newId
                    added++
                }
            }

            val logsArr = data.optJSONArray("medication_logs")
            if (logsArr != null) {
                for (i in 0 until logsArr.length()) {
                    val obj = logsArr.optJSONObject(i) ?: continue
                    val mappedSchedId = schedIdMap[obj.optInt("schedule_id", -1)] ?: obj.optInt("schedule_id", -1)
                    val cv = jsonToContentValues(obj, exclude = setOf("id", "profile_id", "schedule_id")).apply {
                        put("profile_id", currentPid)
                        put("schedule_id", mappedSchedId)
                    }
                    db.insert("medication_logs", null, cv)
                    added++
                }
            }

            for (table in metricTables) {
                val arr = data.optJSONArray(table) ?: continue
                val existingTs = mutableSetOf<Long>()
                if (mode == RestoreMode.MERGE) {
                    val tsCol = when (table) {
                        "prn_medication_logs" -> "taken_at"
                        "checkup_reminders" -> "next_date"
                        else -> "recorded_at"
                    }
                    db.rawQuery("SELECT $tsCol FROM $table WHERE profile_id = ?", arrayOf(currentPid.toString())).use { c ->
                        while (c.moveToNext()) existingTs += c.getLong(0)
                    }
                }
                for (i in 0 until arr.length()) {
                    val obj = arr.optJSONObject(i) ?: continue
                    val ts = obj.optLong("recorded_at", obj.optLong("taken_at", obj.optLong("next_date", 0L)))
                    if (mode == RestoreMode.MERGE && ts > 0 && ts in existingTs) {
                        skipped++
                        continue
                    }
                    val cv = jsonToContentValues(obj, exclude = setOf("id", "profile_id")).apply {
                        put("profile_id", currentPid)
                    }
                    db.insert(table, null, cv)
                    existingTs += ts
                    added++
                }
            }

            // Restore user profile name/gender/standards if overwrite
            val profArr = data.optJSONArray("profiles")
            if (mode == RestoreMode.OVERWRITE && profArr != null && profArr.length() > 0) {
                val p0 = profArr.optJSONObject(0)
                if (p0 != null) {
                    db.update("profiles", ContentValues().apply {
                        put("name", p0.optString("name", "Pengguna"))
                        put("gender", p0.optString("gender", "male"))
                    }, "id = ?", arrayOf(currentPid.toString()))
                }
            }

            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
        return RestoreResult(added, skipped, mode)
    }

    private fun jsonToContentValues(obj: JSONObject, exclude: Set<String>): ContentValues {
        val cv = ContentValues()
        val keys = obj.keys()
        while (keys.hasNext()) {
            val k = keys.next()
            if (k in exclude) continue
            if (obj.isNull(k)) {
                cv.putNull(k)
            } else {
                when (val v = obj.get(k)) {
                    is Int -> cv.put(k, v)
                    is Long -> cv.put(k, v)
                    is Double -> cv.put(k, v)
                    is Boolean -> cv.put(k, if (v) 1 else 0)
                    else -> cv.put(k, v.toString())
                }
            }
        }
        return cv
    }

    // ─── Internal Helpers ───
    private fun <T> queryMetric(table: String, limit: Int?, mapper: (Cursor) -> T): List<T> {
        val pid = resolveActiveProfileId(writableDatabase).toString()
        val limClause = if (limit != null) " LIMIT $limit" else ""
        val out = mutableListOf<T>()
        readableDatabase.rawQuery(
            "SELECT * FROM $table WHERE profile_id = ? ORDER BY recorded_at DESC$limClause",
            arrayOf(pid)
        ).use { c ->
            while (c.moveToNext()) out += mapper(c)
        }
        return out
    }

    private fun upsertMetric(table: String, id: Int?, cv: ContentValues): Int {
        val db = writableDatabase
        val pid = resolveActiveProfileId(db)
        cv.put("profile_id", pid)
        return if (id == null) {
            db.insert(table, null, cv).toInt()
        } else {
            db.update(table, cv, "id = ?", arrayOf(id.toString()))
            id
        }
    }

    private fun deleteById(table: String, id: Int) {
        writableDatabase.delete(table, "id = ?", arrayOf(id.toString()))
    }

    private fun Cursor.str(col: String): String? {
        val idx = getColumnIndex(col)
        return if (idx < 0 || isNull(idx)) null else getString(idx)
    }

    private fun Cursor.int(col: String, fallback: Int = 0): Int {
        val idx = getColumnIndex(col)
        return if (idx < 0 || isNull(idx)) fallback else getInt(idx)
    }

    private fun Cursor.intOrNull(col: String): Int? {
        val idx = getColumnIndex(col)
        return if (idx < 0 || isNull(idx)) null else getInt(idx)
    }

    private fun Cursor.lng(col: String, fallback: Long = 0L): Long {
        val idx = getColumnIndex(col)
        return if (idx < 0 || isNull(idx)) fallback else getLong(idx)
    }

    private fun Cursor.lngOrNull(col: String): Long? {
        val idx = getColumnIndex(col)
        return if (idx < 0 || isNull(idx)) null else getLong(idx)
    }

    private fun Cursor.dbl(col: String, fallback: Double = 0.0): Double {
        val idx = getColumnIndex(col)
        return if (idx < 0 || isNull(idx)) fallback else getDouble(idx)
    }

    private fun Cursor.dblOrNull(col: String): Double? {
        val idx = getColumnIndex(col)
        return if (idx < 0 || isNull(idx)) null else getDouble(idx)
    }
}
