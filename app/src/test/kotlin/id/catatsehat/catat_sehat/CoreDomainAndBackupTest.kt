package id.catatsehat.catat_sehat

import id.catatsehat.catat_sehat.data.BackupException
import id.catatsehat.catat_sehat.data.CatatSehatBackupCodec
import id.catatsehat.catat_sehat.data.UpdateService
import id.catatsehat.catat_sehat.domain.HealthClassifier
import id.catatsehat.catat_sehat.domain.TrendAnalyzer
import id.catatsehat.catat_sehat.models.*
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.*
import org.junit.Test
import java.time.LocalDate

class CoreDomainAndBackupTest {

    @Test
    fun bmiClassificationMatchesAllThreeStandards() {
        assertEquals("Kurus", HealthClassifier.classifyBmi(17.2).label)
        assertEquals("Normal", HealthClassifier.classifyBmi(22.0).label)
        assertEquals("Gemuk", HealthClassifier.classifyBmi(26.1).label)
        assertEquals("Obesitas", HealthClassifier.classifyBmi(33.5).label)

        assertEquals("Gemuk", HealthClassifier.classifyBmi(24.0, BmiStandard.WHO_ASIA).label)
        assertEquals("Obesitas", HealthClassifier.classifyBmi(25.5, BmiStandard.WHO_ASIA).label)
        assertEquals("Gemuk", HealthClassifier.classifyBmi(28.0, BmiStandard.WHO_GLOBAL).label)
        assertEquals("Obesitas", HealthClassifier.classifyBmi(30.5, BmiStandard.WHO_GLOBAL).label)
    }

    @Test
    fun bloodPressureAndHeartRateMatchAllStandards() {
        assertEquals("Rendah", HealthClassifier.classifyBloodPressure(85, 55).label)
        assertEquals("Optimal", HealthClassifier.classifyBloodPressure(115, 75).label)
        assertEquals("Normal", HealthClassifier.classifyBloodPressure(128, 82).label)
        assertEquals("Normal Berisiko", HealthClassifier.classifyBloodPressure(135, 86).label)
        assertEquals("Hipertensi", HealthClassifier.classifyBloodPressure(145, 92).label)

        assertEquals("Meningkat", HealthClassifier.classifyBloodPressure(125, 75, BpStandard.ACC_AHA).label)
        assertEquals("Hipertensi Tahap 1", HealthClassifier.classifyBloodPressure(132, 82, BpStandard.ACC_AHA).label)
        assertEquals("Hipertensi Tahap 2", HealthClassifier.classifyBloodPressure(142, 92, BpStandard.ACC_AHA).label)
        assertEquals("Prehipertensi", HealthClassifier.classifyBloodPressure(125, 82, BpStandard.JNC7).label)

        assertEquals("Nadi Rendah", HealthClassifier.classifyHeartRate(52).label)
        assertEquals("Nadi Normal", HealthClassifier.classifyHeartRate(74).label)
        assertEquals("Nadi Tinggi", HealthClassifier.classifyHeartRate(112).label)
    }

    @Test
    fun bloodSugarCholesterolUricLiverKidneyAndOptionalMetrics() {
        assertEquals("Normal", HealthClassifier.classifyBloodSugar(92.0, BloodSugarType.PUASA).label)
        assertEquals("Normal Berisiko", HealthClassifier.classifyBloodSugar(105.0, BloodSugarType.PUASA).label)
        assertEquals("Normal", HealthClassifier.classifyBloodSugar(105.0, BloodSugarType.PUASA, BloodSugarStandard.WHO_IDF).label)

        assertEquals("Normal", HealthClassifier.classifyCholesterol(195.0).label)
        assertEquals("Batas Tinggi", HealthClassifier.classifyCholesterol(195.0, CholesterolStandard.WHO_ESC).label)
        assertEquals("Tinggi", HealthClassifier.classifyLipidProfile(
            CholesterolRecord(totalMgDl = 185.0, ldlMgDl = 110.0, hdlMgDl = 55.0, triglyceridesMgDl = 220.0, recordedAtMs = 1L),
            Gender.MALE
        ).label)

        assertEquals("Normal", HealthClassifier.classifyUricAcid(6.5, Gender.MALE).label)
        assertEquals("Tinggi", HealthClassifier.classifyUricAcid(6.5, Gender.FEMALE).label)
        assertEquals("Normal", HealthClassifier.classifyUricAcid(6.5, Gender.FEMALE, UricAcidStandard.IRA_ACR).label)

        assertEquals("Normal", HealthClassifier.classifyLiver(35.0, 38.0, Gender.MALE).label)
        assertEquals("Meningkat Ringan", HealthClassifier.classifyLiver(35.0, 38.0, Gender.FEMALE).label)
        assertEquals("Normal", HealthClassifier.classifyKidney(30.0, 1.2, Gender.MALE).label)
        assertEquals("Meningkat Ringan", HealthClassifier.classifyKidney(30.0, 1.2, Gender.FEMALE).label)

        assertEquals("Normal", HealthClassifier.classifyHba1c(5.4).label)
        assertEquals("Pradiabetes", HealthClassifier.classifyHba1c(6.0).label)
        assertEquals("Normal", HealthClassifier.classifySpo2(98.0).label)
        assertEquals("Demam", HealthClassifier.classifyTemperature(38.5).label)
        assertEquals("Optimal", HealthClassifier.classifySleep(450).label)
        assertEquals("Berisiko", HealthClassifier.classifyWaist(85.0, Gender.FEMALE).label)
    }

    @Test
    fun backupCodecRoundtripsPlainEncryptedAndLegacyJson() {
        val sample = JSONObject().apply {
            put("app", "Catat Sehat")
            put("schema_version", 15)
            put("bmi_records", JSONArray().put(JSONObject().apply {
                put("weight_kg", 65.0)
                put("height_cm", 170.0)
                put("recorded_at", 1700000000000L)
            }))
        }

        // Plain gzip .catatsehat
        val plainBytes = CatatSehatBackupCodec.encode(sample)
        assertFalse(CatatSehatBackupCodec.isEncrypted(plainBytes))
        val decodedPlain = CatatSehatBackupCodec.decode(plainBytes)
        assertEquals("Catat Sehat", decodedPlain.getString("app"))
        assertEquals(1, decodedPlain.getJSONArray("bmi_records").length())

        // AES-256-GCM encrypted .catatsehat
        val encBytes = CatatSehatBackupCodec.encode(sample, "rahasia123")
        assertTrue(CatatSehatBackupCodec.isEncrypted(encBytes))
        val decodedEnc = CatatSehatBackupCodec.decode(encBytes, "rahasia123")
        assertEquals("Catat Sehat", decodedEnc.getString("app"))

        assertThrows(BackupException::class.java) {
            CatatSehatBackupCodec.decode(encBytes, "salah")
        }

        // Legacy plain JSON
        val legacyDecoded = CatatSehatBackupCodec.decode(sample.toString().toByteArray())
        assertEquals("Catat Sehat", legacyDecoded.getString("app"))

        // Garbage bytes
        assertThrows(BackupException::class.java) {
            CatatSehatBackupCodec.decode(byteArrayOf(1, 2, 3, 4, 5))
        }
    }

    @Test
    fun trendAnalyzerAndSemverAndLimitedScheduleWork() {
        val now = System.currentTimeMillis()
        val summary = TrendAnalyzer.analyze(
            bpRecords = listOf(BloodPressureRecord(systolic = 120, diastolic = 78, recordedAtMs = now)),
            bsRecords = listOf(BloodSugarRecord(valueMgDl = 95.0, type = BloodSugarType.PUASA, recordedAtMs = now)),
            bmiRecords = listOf(
                BmiRecord(weightKg = 68.0, heightCm = 170.0, recordedAtMs = now - 5 * 86400_000L),
                BmiRecord(weightKg = 66.5, heightCm = 170.0, recordedAtMs = now)
            ),
            schedules = emptyList(),
            medLogs = emptyList(),
            prnLogs = emptyList(),
            checkups = emptyList(),
            nowMs = now
        )
        assertTrue(summary.insights.size >= 3)

        assertTrue(UpdateService.compareVersions("1.5.4", "v2.0.0") > 0)
        assertEquals(0, UpdateService.compareVersions("2.0.0", "v2.0.0"))
        assertTrue(UpdateService.compareVersions("2.0.0", "v1.5.4") < 0)

        val today = LocalDate.now()
        val course = MedicationSchedule(
            name = "Amoxicillin",
            dosage = "500mg",
            times = listOf("08:00", "20:00"),
            startDateIso = today.toString(),
            durationDays = 5
        )
        assertEquals("Hari 1/5", course.dayProgressLabel(today))
        assertTrue(course.isActiveOnDate(today.plusDays(4)))
        assertFalse(course.isActiveOnDate(today.plusDays(5)))
    }

    @Test
    fun thresholdRowsCoverAllMetricsAndStandards() {
        val defaultProfile = UserProfile(name = "Uji", gender = Gender.MALE)
        for (metric in MetricCardType.entries) {
            val rows = HealthClassifier.thresholdRows(metric, defaultProfile)
            assertTrue("Threshold rows empty for $metric", rows.size >= 3)
        }

        val bpKemenkes = HealthClassifier.thresholdRows(MetricCardType.BLOOD_PRESSURE, defaultProfile.copy(bpStandard = BpStandard.KEMENKES_ESC))
        assertTrue(bpKemenkes.any { it.label == "Optimal" && it.range.contains("< 120") })
        assertTrue(bpKemenkes.any { it.label == "Hipertensi" && it.range.contains("140") })

        val bpAcc = HealthClassifier.thresholdRows(MetricCardType.BLOOD_PRESSURE, defaultProfile.copy(bpStandard = BpStandard.ACC_AHA))
        assertTrue(bpAcc.any { it.label.contains("Tahap 1") && it.range.contains("130-139") })

        val bpJnc = HealthClassifier.thresholdRows(MetricCardType.BLOOD_PRESSURE, defaultProfile.copy(bpStandard = BpStandard.JNC7))
        assertTrue(bpJnc.any { it.label == "Prehipertensi" })

        val bsWho = HealthClassifier.thresholdRows(MetricCardType.BLOOD_SUGAR, defaultProfile.copy(bloodSugarStandard = BloodSugarStandard.WHO_IDF))
        assertTrue(bsWho.any { it.label == "Puasa Normal" && it.range.contains("109") })
    }

    @Test
    fun releaseBodyParserCategorizesSectionsAndSkipsChecksums() {
        val body = """
            ### Fitur Baru
            - **Pemilih Jam Interaktif**: tambah jam obat lewat TimePicker.
            - **Penampil Foto Layar Penuh**: zoom dan geser foto lab.

            ### Perbaikan
            - **Perbaikan Tombol Obat**: pindah tombol ke bagian bawah layar.

            ### Optimasi
            - **Ukuran APK Ringan**: tetap di bawah 2 MB.

            ### Integritas (SHA-256)
            - `catat-sehat-v2.0.1-universal.apk`: `abcdef123456`
        """.trimIndent()

        val (features, fixes, optimizations) = UpdateService.parseReleaseBody(body)
        assertEquals(2, features.size)
        assertEquals(1, fixes.size)
        assertEquals(1, optimizations.size)
        assertFalse(features.any { it.contains("abcdef123456") })
        assertFalse(fixes.any { it.contains("abcdef123456") })
        assertFalse(optimizations.any { it.contains("abcdef123456") })
    }

    @Test
    fun checkupReminderLeadTimeCalculationAndLabelsWork() {
        val apptMs = 1_767_060_000_000L
        val sixHoursBefore = CheckupReminder(title = "Poli Gigi", nextDateMs = apptMs, remindBeforeMinutes = 360)
        assertEquals(apptMs - 360 * 60_000L, sixHoursBefore.reminderTriggerAtMs)
        assertEquals("6 jam sebelum", sixHoursBefore.remindBeforeLabel())

        assertEquals("Tepat waktu", CheckupReminder.formatRemindBefore(0))
        assertEquals("30 menit sebelum", CheckupReminder.formatRemindBefore(30))
        assertEquals("1 hari sebelum", CheckupReminder.formatRemindBefore(1440))
        assertEquals("2 jam 30 menit sebelum", CheckupReminder.formatRemindBefore(150))
    }
}
