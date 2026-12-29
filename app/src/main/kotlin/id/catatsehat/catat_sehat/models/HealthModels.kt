package id.catatsehat.catat_sehat.models

import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.temporal.ChronoUnit

enum class Gender(val key: String, val label: String) {
    MALE("male", "Laki-laki"),
    FEMALE("female", "Perempuan");

    companion object {
        fun fromString(value: String?): Gender =
            if (value == "female") FEMALE else MALE
    }
}

enum class BmiStandard(val key: String, val label: String, val citation: String) {
    KEMENKES("kemenkes", "Kemenkes RI (P2PTM)", "Kemenkes RI (P2PTM)"),
    WHO_ASIA(
        "who_asia",
        "WHO Asia-Pasifik (WPRO)",
        "WHO Regional Office for the Western Pacific (WPRO, 2000)"
    ),
    WHO_GLOBAL("who_global", "WHO Global / CDC", "WHO Global & CDC (Dewasa Umum)");

    companion object {
        fun fromKey(key: String?): BmiStandard = entries.firstOrNull { it.key == key } ?: KEMENKES
    }
}

enum class BpStandard(val key: String, val label: String, val citation: String) {
    KEMENKES_ESC(
        "kemenkes_esc",
        "Kemenkes RI / ESC-ESH (2018) / InaSH",
        "Kemenkes RI, InaSH & ESC/ESH Guidelines (2018)"
    ),
    ACC_AHA(
        "acc_aha",
        "ACC / AHA (2017)",
        "ACC/AHA High Blood Pressure Guideline (2017)"
    ),
    JNC7(
        "jnc7",
        "JNC 7 (NHLBI)",
        "Seventh Report of the Joint National Committee (JNC 7)"
    );

    companion object {
        fun fromKey(key: String?): BpStandard = entries.firstOrNull { it.key == key } ?: KEMENKES_ESC
    }
}

enum class BloodSugarStandard(val key: String, val label: String, val citation: String) {
    PERKENI_ADA(
        "perkeni_ada",
        "PERKENI / ADA / Kemenkes RI",
        "PERKENI (2021), ADA Standards of Care & Kemenkes RI"
    ),
    WHO_IDF("who_idf", "WHO / IDF", "WHO & International Diabetes Federation (IDF)");

    companion object {
        fun fromKey(key: String?): BloodSugarStandard =
            entries.firstOrNull { it.key == key } ?: PERKENI_ADA
    }
}

enum class CholesterolStandard(val key: String, val label: String, val citation: String) {
    KEMENKES_ATP3(
        "kemenkes_atp3",
        "Kemenkes RI / NCEP ATP III / AHA / PERKI",
        "Kemenkes RI, PERKI, AHA & NCEP ATP III"
    ),
    WHO_ESC(
        "who_esc",
        "WHO / ESC",
        "WHO & European Society of Cardiology (ESC, batas < 190 mg/dL)"
    );

    companion object {
        fun fromKey(key: String?): CholesterolStandard =
            entries.firstOrNull { it.key == key } ?: KEMENKES_ATP3
    }
}

enum class UricAcidStandard(val key: String, val label: String, val citation: String) {
    KEMENKES_RSUP(
        "kemenkes_rsup",
        "Kemenkes RI (RSUP / Spektrofotometri)",
        "Kemenkes RI (RSUP / Metode Spektrofotometri)"
    ),
    KEMENKES_WHO(
        "kemenkes_who",
        "Kemenkes RI / WHO (POCT)",
        "Kemenkes RI & WHO (Metode POCT / Umum)"
    ),
    IRA_ACR(
        "ira_acr",
        "IRA / ACR (Batas Jenuh Serum)",
        "Perhimpunan Reumatologi Indonesia (IRA 2018/2024) & ACR"
    );

    companion object {
        fun fromKey(key: String?): UricAcidStandard =
            entries.firstOrNull { it.key == key } ?: KEMENKES_RSUP
    }
}

enum class LiverStandard(val key: String, val label: String, val citation: String) {
    IFCC_DIASYS(
        "ifcc_diasys",
        "IFCC Tanpa P-5-P (DiaSys / CDC NHANES)",
        "DiaSys ALAT FS & CDC NHANES (IFCC 37 °C tanpa P-5-P)"
    ),
    ROCHE_NO_P5P(
        "roche_no_p5p",
        "Roche Cobas (IFCC Tanpa P-5-P)",
        "Roche Cobas ASTL/ALTL (IFCC 37 °C tanpa P-5-P)"
    ),
    KEMENKES_2011(
        "kemenkes_2011",
        "Kemenkes RI (2011)",
        "Pedoman Interpretasi Data Klinik Kemenkes RI (2011)"
    ),
    IFCC_P5P(
        "ifcc_p5p",
        "IFCC Dengan P-5-P (Roche / DiaSys)",
        "Roche Cobas ASTP & DiaSys ALAT (IFCC 37 °C dengan P-5-P)"
    );

    companion object {
        fun fromKey(key: String?): LiverStandard =
            entries.firstOrNull { it.key == key } ?: IFCC_DIASYS
    }
}

enum class KidneyStandard(val key: String, val label: String, val citation: String) {
    KEMENKES_RS(
        "kemenkes_rs",
        "Kemenkes RI 2011 / Lab RS Umum (Jaffe)",
        "Pedoman Interpretasi Data Klinik Kemenkes RI (2011) & Lab RS Indonesia"
    ),
    ROCHE_ENZYMATIC(
        "roche_enzymatic",
        "Roche Cobas Enzimatik / CDC NHANES",
        "Roche Cobas UREAL & CREP2 Enzimatik / CDC NHANES"
    ),
    ROCHE_JAFFE(
        "roche_jaffe",
        "Roche Cobas Jaffe Gen.2",
        "Roche Cobas UREAL & Creatinine Jaffe Gen.2"
    );

    companion object {
        fun fromKey(key: String?): KidneyStandard =
            entries.firstOrNull { it.key == key } ?: KEMENKES_RS
    }
}

enum class MetricCardType(
    val key: String,
    val title: String,
    val isOptional: Boolean = false
) {
    BMI("bmi", "Tinggi dan Berat Badan"),
    BLOOD_PRESSURE("blood_pressure", "Tekanan Darah"),
    BLOOD_SUGAR("blood_sugar", "Gula Darah"),
    CHOLESTEROL("cholesterol", "Kolesterol & Lipid"),
    URIC_ACID("uric_acid", "Asam Urat"),
    LIVER("liver", "SGOT & SGPT"),
    KIDNEY("kidney", "Ureum & Kreatinin"),
    HBA1C("hba1c", "HbA1c", isOptional = true),
    SPO2_TEMP("spo2_temp", "SpO2 & Suhu Tubuh", isOptional = true),
    SLEEP("sleep", "Durasi & Pola Tidur", isOptional = true),
    WAIST("waist", "Lingkar Perut", isOptional = true);

    companion object {
        fun fromKey(key: String): MetricCardType? = entries.firstOrNull { it.key == key }
    }
}

enum class BloodSugarType(val key: String, val label: String) {
    SEWAKTU("sewaktu", "Sewaktu"),
    PUASA("puasa", "Puasa"),
    PP2JAM("pp2jam", "2 Jam PP");

    companion object {
        fun fromKey(key: String?): BloodSugarType = entries.firstOrNull { it.key == key } ?: SEWAKTU
    }
}

enum class ChartRange(val label: String, val days: Int) {
    DAY("Hari", 1),
    WEEK("Minggu", 7),
    MONTH("Bulan", 30),
    YEAR("1 Tahun", 365)
}

enum class AppThemeMode(val key: String, val label: String) {
    SYSTEM("system", "Ikuti HP"),
    LIGHT("light", "Terang"),
    DARK("dark", "Gelap");

    companion object {
        fun fromKey(key: String?): AppThemeMode = entries.firstOrNull { it.key == key } ?: SYSTEM
    }
}

enum class RestoreMode { MERGE, OVERWRITE }

enum class CheckupCategory(val key: String, val label: String) {
    DOKTER("dokter", "Kontrol Dokter"),
    LAB("lab", "Cek Lab Berkala"),
    LAINNYA("lainnya", "Lainnya");

    companion object {
        fun fromKey(key: String?): CheckupCategory = entries.firstOrNull { it.key == key } ?: DOKTER
    }
}

enum class BpReminderMode(val key: String, val label: String) {
    HBPM_7D("hbpm_7d", "Mode HBPM (2x/hari: Pagi & Malam)"),
    WEEKLY_3X("weekly_3x", "Stabil (3x/minggu: Sen, Rab, Jum)"),
    WEEKLY_1X("weekly_1x", "Rutin Ringan (1x/minggu: Minggu)");

    companion object {
        fun fromKey(key: String?): BpReminderMode = entries.firstOrNull { it.key == key } ?: HBPM_7D
    }
}

enum class AttachmentCategory(val key: String, val label: String) {
    LAB("lab", "Lembar Lab"),
    RESEP("resep", "Resep Dokter"),
    LAINNYA("lainnya", "Dokumen Lain");

    companion object {
        fun fromKey(key: String?): AttachmentCategory = entries.firstOrNull { it.key == key } ?: LAB
    }
}

enum class StatusLevel { LOW, NORMAL, RISK, HIGH, HEART }

data class HealthStatusResult(
    val label: String,
    val summary: String,
    val level: StatusLevel,
    val position: Float
)

data class RestoreResult(
    val addedRecords: Int,
    val skippedDuplicates: Int,
    val mode: RestoreMode
)

data class BackupReminderConfig(
    val enabled: Boolean = false,
    val intervalDays: Int = 30,
    val lastBackupAtMs: Long? = null
) {
    fun isOverdue(nowMs: Long = System.currentTimeMillis()): Boolean {
        if (!enabled) return false
        val last = lastBackupAtMs ?: return true
        val days = (nowMs - last) / (24L * 60L * 60L * 1000L)
        return days >= intervalDays
    }
}

data class UserProfile(
    val id: Int = 1,
    val name: String = "Pengguna",
    val gender: Gender = Gender.MALE,
    val photoPath: String? = null,
    val appLockEnabled: Boolean = false,
    val onboardingCompleted: Boolean = true,
    val medReminderEnabled: Boolean = true,
    val lowStockAlertEnabled: Boolean = true,
    val themeMode: AppThemeMode = AppThemeMode.SYSTEM,
    val largeTextEnabled: Boolean = false,
    val highContrastEnabled: Boolean = false,
    val preferredRefreshRate: Double = 60.0,
    val bgUpdateCheckEnabled: Boolean = true,
    val bmiStandard: BmiStandard = BmiStandard.KEMENKES,
    val bpStandard: BpStandard = BpStandard.KEMENKES_ESC,
    val bloodSugarStandard: BloodSugarStandard = BloodSugarStandard.PERKENI_ADA,
    val cholesterolStandard: CholesterolStandard = CholesterolStandard.KEMENKES_ATP3,
    val uricAcidStandard: UricAcidStandard = UricAcidStandard.KEMENKES_RSUP,
    val liverStandard: LiverStandard = LiverStandard.IFCC_DIASYS,
    val kidneyStandard: KidneyStandard = KidneyStandard.KEMENKES_RS
)

data class FamilyProfile(
    val id: Int? = null,
    val name: String,
    val gender: Gender,
    val photoPath: String? = null
)

data class ProfileStats(
    val totalRecords: Int = 0,
    val activeMedications: Int = 0,
    val lastRecordedAtMs: Long? = null
)

data class CardSetting(
    val type: MetricCardType,
    val visible: Boolean,
    val sortOrder: Int
)

data class BmiRecord(
    val id: Int? = null,
    val weightKg: Double,
    val heightCm: Double,
    val recordedAtMs: Long,
    val notes: String? = null
) {
    val bmi: Double
        get() {
            val hm = heightCm / 100.0
            return if (hm <= 0.0) 0.0 else weightKg / (hm * hm)
        }
}

data class BloodPressureRecord(
    val id: Int? = null,
    val systolic: Int,
    val diastolic: Int,
    val heartRate: Int? = null,
    val recordedAtMs: Long,
    val notes: String? = null
)

data class BloodSugarRecord(
    val id: Int? = null,
    val valueMgDl: Double,
    val type: BloodSugarType,
    val recordedAtMs: Long,
    val notes: String? = null
)

data class CholesterolRecord(
    val id: Int? = null,
    val totalMgDl: Double,
    val ldlMgDl: Double? = null,
    val hdlMgDl: Double? = null,
    val triglyceridesMgDl: Double? = null,
    val recordedAtMs: Long,
    val notes: String? = null
) {
    val hasLipidPanel: Boolean
        get() = ldlMgDl != null || hdlMgDl != null || triglyceridesMgDl != null
}

data class UricAcidRecord(
    val id: Int? = null,
    val valueMgDl: Double,
    val recordedAtMs: Long,
    val notes: String? = null
)

data class LiverRecord(
    val id: Int? = null,
    val sgot: Double? = null,
    val sgpt: Double? = null,
    val recordedAtMs: Long,
    val notes: String? = null
)

data class KidneyRecord(
    val id: Int? = null,
    val ureum: Double? = null,
    val creatinine: Double? = null,
    val recordedAtMs: Long,
    val notes: String? = null
)

data class Hba1cRecord(
    val id: Int? = null,
    val valuePercent: Double,
    val recordedAtMs: Long,
    val notes: String? = null
)

data class Spo2TempRecord(
    val id: Int? = null,
    val spo2Percent: Double? = null,
    val tempCelsius: Double? = null,
    val recordedAtMs: Long,
    val notes: String? = null
)

data class SleepRecord(
    val id: Int? = null,
    val durationMinutes: Int,
    val quality: Int = 3,
    val bedTime: String? = null,
    val wakeTime: String? = null,
    val recordedAtMs: Long,
    val notes: String? = null
) {
    val formattedDuration: String
        get() {
            val h = durationMinutes / 60
            val m = durationMinutes % 60
            return if (m == 0) "$h jam" else "$h jam $m mnt"
        }
}

data class WaistRecord(
    val id: Int? = null,
    val circumferenceCm: Double,
    val recordedAtMs: Long,
    val notes: String? = null
)

data class MedicationSchedule(
    val id: Int? = null,
    val profileId: Int? = null,
    val name: String,
    val dosage: String,
    val form: String = "Tablet",
    val rule: String = "Sesudah Makan",
    val times: List<String>,
    val active: Boolean = true,
    val notes: String? = null,
    val stockCount: Int? = null,
    val dosePerIntake: Int = 1,
    val lowStockThreshold: Int = 5,
    val startDateIso: String? = null,
    val durationDays: Int? = null,
    val createdAtMs: Long = System.currentTimeMillis()
) {
    val tracksStock: Boolean get() = stockCount != null
    val isOutOfStock: Boolean get() = stockCount != null && stockCount <= 0
    val isLowStock: Boolean get() = stockCount != null && stockCount <= lowStockThreshold
    val isLimitedDuration: Boolean get() = durationDays != null && durationDays > 0

    fun effectiveStartDate(): LocalDate {
        val iso = startDateIso?.trim()
        if (!iso.isNullOrEmpty()) {
            runCatching { return LocalDate.parse(iso) }
        }
        return Instant.ofEpochMilli(createdAtMs).atZone(ZoneId.systemDefault()).toLocalDate()
    }

    fun endDate(): LocalDate? =
        if (isLimitedDuration) effectiveStartDate().plusDays((durationDays!! - 1).toLong()) else null

    fun isActiveOnDate(date: LocalDate = LocalDate.now()): Boolean {
        if (!active) return false
        if (!startDateIso.isNullOrBlank() && date.isBefore(effectiveStartDate())) return false
        val end = endDate()
        if (end != null && date.isAfter(end)) return false
        return true
    }

    fun dayProgressLabel(date: LocalDate = LocalDate.now()): String? {
        if (!isLimitedDuration) return null
        val start = effectiveStartDate()
        val end = endDate()!!
        return when {
            date.isBefore(start) -> "Mulai ${start.dayOfMonth}/${start.monthValue}"
            date.isAfter(end) -> "Selesai ($durationDays/$durationDays hr)"
            else -> {
                val cur = ChronoUnit.DAYS.between(start, date).toInt() + 1
                "Hari $cur/$durationDays"
            }
        }
    }
}

data class MedicationLog(
    val id: Int? = null,
    val scheduleId: Int,
    val medicationName: String,
    val scheduledTime: String,
    val dateKey: String,
    val takenAtMs: Long
)

data class MedicationToggleResult(
    val taken: Boolean,
    val remainingStock: Int? = null,
    val isLowStock: Boolean = false
)

data class PrnMedicationLog(
    val id: Int? = null,
    val medicationName: String,
    val dosage: String = "",
    val form: String = "Tablet",
    val reason: String = "",
    val dateKey: String,
    val takenAtMs: Long,
    val notes: String? = null
)

data class CheckupReminder(
    val id: Int? = null,
    val profileId: Int? = null,
    val title: String,
    val category: CheckupCategory = CheckupCategory.DOKTER,
    val nextDateMs: Long,
    val remindBeforeMinutes: Int = 60,
    val intervalMonths: Int = 0,
    val location: String? = null,
    val notes: String? = null,
    val active: Boolean = true,
    val createdAtMs: Long = System.currentTimeMillis()
) {
    val reminderTriggerAtMs: Long
        get() = nextDateMs - remindBeforeMinutes.coerceAtLeast(0) * 60_000L

    fun remindBeforeLabel(): String = formatRemindBefore(remindBeforeMinutes)

    companion object {
        fun formatRemindBefore(minutes: Int): String {
            val m = minutes.coerceAtLeast(0)
            return when {
                m == 0 -> "Tepat waktu"
                m % 1440 == 0 -> "${m / 1440} hari sebelum"
                m % 60 == 0 -> "${m / 60} jam sebelum"
                m > 60 -> "${m / 60} jam ${m % 60} menit sebelum"
                else -> "$m menit sebelum"
            }
        }
    }
}

data class BpReminderSetting(
    val profileId: Int = 1,
    val enabled: Boolean = false,
    val mode: BpReminderMode = BpReminderMode.HBPM_7D,
    val morningTime: String = "07:00",
    val eveningTime: String = "20:00",
    val hbpmStartAtMs: Long? = null,
    val hbpmDays: Int = 7
)

data class LabAttachment(
    val id: Int? = null,
    val title: String,
    val category: AttachmentCategory = AttachmentCategory.LAB,
    val filePath: String,
    val recordedAtMs: Long,
    val notes: String? = null
)

data class UpdateInfo(
    val currentVersion: String,
    val latestVersion: String,
    val hasUpdate: Boolean,
    val releaseNotes: String,
    val downloadUrl: String?,
    val htmlUrl: String
)
