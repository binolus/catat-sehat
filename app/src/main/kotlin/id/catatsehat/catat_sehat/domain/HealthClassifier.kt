package id.catatsehat.catat_sehat.domain

import id.catatsehat.catat_sehat.models.*
import java.util.Locale
import kotlin.math.roundToInt

object HealthClassifier {

    private fun fmt1(v: Double): String = String.format(Locale.US, "%.1f", v).replace('.', ',')
    private fun fmt2(v: Double): String = String.format(Locale.US, "%.2f", v).replace('.', ',')

    private fun severityRank(level: StatusLevel): Int = when (level) {
        StatusLevel.HIGH -> 3
        StatusLevel.RISK -> 2
        StatusLevel.LOW -> 1
        StatusLevel.NORMAL, StatusLevel.HEART -> 0
    }

    // ─── 1. BMI (IMT) ───
    fun bmiNormalBand(standard: BmiStandard = BmiStandard.KEMENKES): Pair<Double, Double> =
        when (standard) {
            BmiStandard.KEMENKES -> 18.5 to 25.0
            BmiStandard.WHO_ASIA -> 18.5 to 22.9
            BmiStandard.WHO_GLOBAL -> 18.5 to 24.9
        }

    fun bmiOverweightMax(standard: BmiStandard = BmiStandard.KEMENKES): Double =
        when (standard) {
            BmiStandard.KEMENKES -> 27.0
            BmiStandard.WHO_ASIA -> 24.9
            BmiStandard.WHO_GLOBAL -> 29.9
        }

    fun classifyBmi(bmi: Double, standard: BmiStandard = BmiStandard.KEMENKES): HealthStatusResult {
        val (minN, maxN) = bmiNormalBand(standard)
        val maxOver = bmiOverweightMax(standard)
        val maxNStr = fmt1(maxN)
        val maxOverStr = fmt1(maxOver)

        if (bmi < minN) {
            val t = ((bmi - 13.0) / (minN - 13.0)).coerceIn(0.05, 0.95)
            return HealthStatusResult(
                label = "Kurus",
                summary = "IMT di bawah batas normal (< 18,5). Perhatikan asupan gizi seimbang.",
                level = StatusLevel.LOW,
                position = (t * 0.25).toFloat()
            )
        }
        val isNormal = if (standard == BmiStandard.KEMENKES) bmi <= maxN else bmi < (maxN + 0.1)
        if (isNormal) {
            val t = ((bmi - minN) / (maxN - minN)).coerceIn(0.05, 0.95)
            return HealthStatusResult(
                label = "Normal",
                summary = "IMT dalam rentang ideal (18,5 - $maxNStr). Pertahankan pola hidup sehat.",
                level = StatusLevel.NORMAL,
                position = (0.25 + t * 0.25).toFloat()
            )
        }
        val isOverweight =
            if (standard == BmiStandard.KEMENKES) bmi <= maxOver else bmi < (maxOver + 0.1)
        if (isOverweight) {
            val t = ((bmi - maxN) / (maxOver - maxN)).coerceIn(0.05, 0.95)
            return HealthStatusResult(
                label = "Gemuk",
                summary = "IMT berlebih (${fmt1(maxN + 0.1)} - $maxOverStr). Tingkatkan aktivitas fisik & atur pola makan.",
                level = StatusLevel.RISK,
                position = (0.50 + t * 0.25).toFloat()
            )
        }
        val t = ((bmi - maxOver) / (38.0 - maxOver)).coerceIn(0.1, 0.95)
        val obeseOp = if (standard == BmiStandard.KEMENKES) "> $maxOverStr" else ">= ${fmt1(maxOver + 0.1)}"
        return HealthStatusResult(
            label = "Obesitas",
            summary = "IMT di kategori obesitas ($obeseOp). Disarankan evaluasi pola makan, olahraga teratur, atau konsultasi dokter.",
            level = StatusLevel.HIGH,
            position = (0.75 + t * 0.25).toFloat()
        )
    }

    // ─── 2. Blood Pressure & Heart Rate ───
    fun bpNormalMaxSystolic(standard: BpStandard = BpStandard.KEMENKES_ESC): Double =
        when (standard) {
            BpStandard.KEMENKES_ESC -> 129.0
            BpStandard.ACC_AHA, BpStandard.JNC7 -> 119.0
        }

    fun classifyBloodPressure(
        systolic: Int,
        diastolic: Int,
        standard: BpStandard = BpStandard.KEMENKES_ESC
    ): HealthStatusResult {
        if (systolic < 90 || diastolic < 60) {
            return HealthStatusResult(
                label = "Rendah",
                summary = "Tekanan darah di bawah 90/60 mmHg (hipotensi). Pantau gejala pusing atau lemas.",
                level = StatusLevel.LOW,
                position = 0.08f
            )
        }
        return when (standard) {
            BpStandard.KEMENKES_ESC -> when {
                systolic >= 140 || diastolic >= 90 -> {
                    val t = ((systolic - 140) / 40.0).coerceIn(0.15, 0.92)
                    HealthStatusResult(
                        "Hipertensi",
                        "Tekanan darah tinggi (>= 140/90 mmHg). Pantau rutin dan konsultasikan dengan dokter.",
                        StatusLevel.HIGH,
                        (0.67 + t * 0.33).toFloat()
                    )
                }
                systolic >= 130 || diastolic >= 85 -> {
                    val t = ((systolic - 130) / 10.0).coerceIn(0.15, 0.85)
                    HealthStatusResult(
                        "Normal Berisiko",
                        "Tekanan darah normal tinggi (130-139 / 85-89 mmHg). Kurangi garam dan kelola stres.",
                        StatusLevel.RISK,
                        (0.34 + t * 0.32).toFloat()
                    )
                }
                systolic < 120 && diastolic < 80 -> HealthStatusResult(
                    "Optimal",
                    "Tekanan darah optimal (< 120/80 mmHg). Pertahankan gaya hidup sehat.",
                    StatusLevel.NORMAL,
                    0.14f
                )
                else -> HealthStatusResult(
                    "Normal",
                    "Tekanan darah normal (120-129 / 80-84 mmHg). Tetap pantau secara berkala.",
                    StatusLevel.NORMAL,
                    0.24f
                )
            }

            BpStandard.ACC_AHA -> when {
                systolic >= 140 || diastolic >= 90 -> {
                    val t = ((systolic - 140) / 40.0).coerceIn(0.45, 0.95)
                    HealthStatusResult(
                        "Hipertensi Tahap 2",
                        "Tekanan darah >= 140/90 mmHg (ACC/AHA Tahap 2). Konsultasikan dengan dokter.",
                        StatusLevel.HIGH,
                        (0.67 + t * 0.33).toFloat()
                    )
                }
                systolic >= 130 || diastolic >= 80 -> {
                    val t = ((systolic - 130) / 10.0).coerceIn(0.15, 0.45)
                    HealthStatusResult(
                        "Hipertensi Tahap 1",
                        "Tekanan darah 130-139 / 80-89 mmHg (ACC/AHA Tahap 1). Perbaiki gaya hidup & pantau rutin.",
                        StatusLevel.HIGH,
                        (0.67 + t * 0.33).toFloat()
                    )
                }
                systolic >= 120 && diastolic < 80 -> {
                    val t = ((systolic - 120) / 10.0).coerceIn(0.2, 0.85)
                    HealthStatusResult(
                        "Meningkat",
                        "Tekanan darah meningkat (120-129 / < 80 mmHg). Kurangi natrium dan rutin olahraga.",
                        StatusLevel.RISK,
                        (0.34 + t * 0.32).toFloat()
                    )
                }
                else -> HealthStatusResult(
                    "Normal",
                    "Tekanan darah normal (< 120/80 mmHg). Pertahankan pola hidup sehat.",
                    StatusLevel.NORMAL,
                    0.16f
                )
            }

            BpStandard.JNC7 -> when {
                systolic >= 140 || diastolic >= 90 -> {
                    val t = ((systolic - 140) / 40.0).coerceIn(0.15, 0.92)
                    HealthStatusResult(
                        "Hipertensi",
                        "Tekanan darah tinggi (>= 140/90 mmHg, JNC 7). Pantau rutin & konsultasikan dengan dokter.",
                        StatusLevel.HIGH,
                        (0.67 + t * 0.33).toFloat()
                    )
                }
                systolic >= 120 || diastolic >= 80 -> {
                    val t = ((systolic - 120) / 20.0).coerceIn(0.15, 0.88)
                    HealthStatusResult(
                        "Prehipertensi",
                        "Prehipertensi (120-139 / 80-89 mmHg, JNC 7). Kurangi garam & perbaiki gaya hidup.",
                        StatusLevel.RISK,
                        (0.34 + t * 0.32).toFloat()
                    )
                }
                else -> HealthStatusResult(
                    "Normal",
                    "Tekanan darah normal (< 120/80 mmHg, JNC 7). Pertahankan pola hidup sehat.",
                    StatusLevel.NORMAL,
                    0.16f
                )
            }
        }
    }

    fun classifyHeartRate(bpm: Int): HealthStatusResult = when {
        bpm < 60 -> HealthStatusResult(
            "Nadi Rendah",
            "Detak jantung istirahat < 60 bpm. Bisa normal pada atlet, perhatikan bila disertai pusing.",
            StatusLevel.LOW,
            0.15f
        )
        bpm <= 100 -> HealthStatusResult(
            "Nadi Normal",
            "Detak jantung istirahat dalam rentang normal dewasa (60 - 100 bpm).",
            StatusLevel.NORMAL,
            0.50f
        )
        else -> HealthStatusResult(
            "Nadi Tinggi",
            "Detak jantung istirahat > 100 bpm. Istirahat sejenak lalu ukur ulang jika perlu.",
            StatusLevel.HIGH,
            0.85f
        )
    }

    // ─── 3. Blood Sugar ───
    fun bloodSugarNormalBand(
        type: BloodSugarType,
        standard: BloodSugarStandard = BloodSugarStandard.PERKENI_ADA
    ): Pair<Double, Double> = if (type == BloodSugarType.PUASA) {
        if (standard == BloodSugarStandard.WHO_IDF) 70.0 to 109.0 else 70.0 to 99.0
    } else {
        70.0 to 139.0
    }

    fun classifyBloodSugar(
        value: Double,
        type: BloodSugarType,
        standard: BloodSugarStandard = BloodSugarStandard.PERKENI_ADA
    ): HealthStatusResult {
        val (_, normalMax) = bloodSugarNormalBand(type, standard)
        val riskMax = if (type == BloodSugarType.PUASA) 125.0 else 199.0
        if (value < 70.0) {
            val t = (value / 70.0).coerceIn(0.1, 0.9)
            return HealthStatusResult(
                "Rendah",
                "Kadar gula darah < 70 mg/dL (hipoglikemia). Waspadai lemas atau gemetar.",
                StatusLevel.LOW,
                (t * 0.25).toFloat()
            )
        }
        if (value <= normalMax) {
            val t = ((value - 70.0) / (normalMax - 70.0)).coerceIn(0.08, 0.92)
            return HealthStatusResult(
                "Normal",
                "Kadar gula darah ${type.label.lowercase()} dalam batas normal (70 - ${normalMax.toInt()} mg/dL).",
                StatusLevel.NORMAL,
                (0.25 + t * 0.25).toFloat()
            )
        }
        if (value <= riskMax) {
            val t = ((value - normalMax) / (riskMax - normalMax)).coerceIn(0.08, 0.92)
            return HealthStatusResult(
                "Normal Berisiko",
                "Kadar gula darah di zona waspada (${(normalMax + 1).toInt()} - ${riskMax.toInt()} mg/dL). Batasi gula & karbohidrat sederhana.",
                StatusLevel.RISK,
                (0.50 + t * 0.25).toFloat()
            )
        }
        val t = ((value - riskMax) / 100.0).coerceIn(0.1, 0.92)
        return HealthStatusResult(
            "Tinggi",
            "Kadar gula darah tinggi (>= ${(riskMax + 1).toInt()} mg/dL). Disarankan konsultasi ke tenaga medis.",
            StatusLevel.HIGH,
            (0.75 + t * 0.25).toFloat()
        )
    }

    // ─── 4. Cholesterol & Lipid Profile ───
    fun cholesterolNormalMax(standard: CholesterolStandard = CholesterolStandard.KEMENKES_ATP3): Double =
        if (standard == CholesterolStandard.WHO_ESC) 189.0 else 199.0

    fun hdlNormalMin(
        gender: Gender,
        standard: CholesterolStandard = CholesterolStandard.KEMENKES_ATP3
    ): Double = if (gender == Gender.MALE) 40.0 else if (standard == CholesterolStandard.WHO_ESC) 45.0 else 50.0

    fun classifyCholesterol(
        total: Double,
        standard: CholesterolStandard = CholesterolStandard.KEMENKES_ATP3
    ): HealthStatusResult {
        val limit = if (standard == CholesterolStandard.WHO_ESC) 190.0 else 200.0
        if (total < limit) {
            val t = ((total - 100.0) / (limit - 100.0)).coerceIn(0.1, 0.92)
            return HealthStatusResult(
                "Normal",
                "Kolesterol total optimal (< ${limit.toInt()} mg/dL).",
                StatusLevel.NORMAL,
                (t * 0.33).toFloat()
            )
        }
        if (total < 240.0) {
            val t = ((total - limit) / (240.0 - limit)).coerceIn(0.1, 0.92)
            return HealthStatusResult(
                "Batas Tinggi",
                "Kolesterol total di ambang batas (${limit.toInt()} - 239 mg/dL). Kurangi lemak jenuh & gorengan.",
                StatusLevel.RISK,
                (0.34 + t * 0.32).toFloat()
            )
        }
        val t = ((total - 240.0) / 80.0).coerceIn(0.15, 0.92)
        return HealthStatusResult(
            "Tinggi",
            "Kolesterol total tinggi (>= 240 mg/dL). Evaluasi pola makan & konsultasi dokter.",
            StatusLevel.HIGH,
            (0.67 + t * 0.33).toFloat()
        )
    }

    fun classifyLdl(
        ldl: Double,
        standard: CholesterolStandard = CholesterolStandard.KEMENKES_ATP3
    ): HealthStatusResult {
        val borderlineMin = if (standard == CholesterolStandard.WHO_ESC) 116.0 else 130.0
        if (ldl < 100.0) {
            val t = (ldl / 100.0).coerceIn(0.1, 0.7)
            return HealthStatusResult("Optimal", "Kolesterol LDL optimal (< 100 mg/dL).", StatusLevel.NORMAL, (t * 0.33).toFloat())
        }
        if (ldl < borderlineMin) {
            val t = ((ldl - 100.0) / (borderlineMin - 100.0)).coerceIn(0.1, 0.95)
            return HealthStatusResult(
                "Normal",
                "Kolesterol LDL mendekati optimal (100 - ${(borderlineMin - 1).toInt()} mg/dL).",
                StatusLevel.NORMAL,
                (0.22 + t * 0.11).toFloat()
            )
        }
        if (ldl < 160.0) {
            val t = ((ldl - borderlineMin) / (160.0 - borderlineMin)).coerceIn(0.1, 0.92)
            return HealthStatusResult(
                "Batas Tinggi",
                "Kolesterol LDL di ambang tinggi (${borderlineMin.toInt()} - 159 mg/dL). Kurangi lemak jenuh & trans.",
                StatusLevel.RISK,
                (0.34 + t * 0.32).toFloat()
            )
        }
        val t = ((ldl - 160.0) / 80.0).coerceIn(0.15, 0.92)
        return HealthStatusResult(
            "Tinggi",
            "Kolesterol LDL tinggi (>= 160 mg/dL). Evaluasi gaya hidup & konsultasikan dengan dokter.",
            StatusLevel.HIGH,
            (0.67 + t * 0.33).toFloat()
        )
    }

    fun classifyHdl(
        hdl: Double,
        gender: Gender,
        standard: CholesterolStandard = CholesterolStandard.KEMENKES_ATP3
    ): HealthStatusResult {
        val minGood = hdlNormalMin(gender, standard)
        if (hdl < minGood) {
            val t = (hdl / minGood).coerceIn(0.15, 0.9)
            return HealthStatusResult(
                "Rendah",
                "HDL rendah (< ${minGood.toInt()} mg/dL untuk ${gender.label.lowercase()}). Tingkatkan aktivitas fisik & lemak sehat.",
                StatusLevel.RISK,
                (0.34 + (1.0 - t) * 0.32).toFloat()
            )
        }
        if (hdl < 60.0) {
            val t = ((hdl - minGood) / (60.0 - minGood)).coerceIn(0.1, 0.9)
            return HealthStatusResult(
                "Normal",
                "HDL dalam rentang cukup (${minGood.toInt()} - 59 mg/dL).",
                StatusLevel.NORMAL,
                (0.18 + (1.0 - t) * 0.14).toFloat()
            )
        }
        return HealthStatusResult(
            "Optimal",
            "HDL tinggi / protektif (>= 60 mg/dL). Baik untuk kesehatan pembuluh darah.",
            StatusLevel.NORMAL,
            0.10f
        )
    }

    fun classifyTriglycerides(tg: Double): HealthStatusResult {
        if (tg < 150.0) {
            val t = (tg / 150.0).coerceIn(0.1, 0.92)
            return HealthStatusResult("Normal", "Trigliserida normal (< 150 mg/dL).", StatusLevel.NORMAL, (t * 0.33).toFloat())
        }
        if (tg < 200.0) {
            val t = ((tg - 150.0) / 50.0).coerceIn(0.1, 0.92)
            return HealthStatusResult(
                "Batas Tinggi",
                "Trigliserida batas tinggi (150 - 199 mg/dL). Kurangi gula, tepung olahan & minuman manis.",
                StatusLevel.RISK,
                (0.34 + t * 0.32).toFloat()
            )
        }
        val t = ((tg - 200.0) / 200.0).coerceIn(0.15, 0.92)
        return HealthStatusResult(
            "Tinggi",
            "Trigliserida tinggi (>= 200 mg/dL). Batasi gula/lemak & konsultasikan dengan dokter.",
            StatusLevel.HIGH,
            (0.67 + t * 0.33).toFloat()
        )
    }

    fun classifyLipidProfile(
        rec: CholesterolRecord,
        gender: Gender,
        standard: CholesterolStandard = CholesterolStandard.KEMENKES_ATP3
    ): HealthStatusResult {
        val results = buildList {
            add(classifyCholesterol(rec.totalMgDl, standard))
            rec.ldlMgDl?.let { add(classifyLdl(it, standard)) }
            rec.hdlMgDl?.let { add(classifyHdl(it, gender, standard)) }
            rec.triglyceridesMgDl?.let { add(classifyTriglycerides(it)) }
        }
        return results.reduce { worst, r ->
            val rw = severityRank(worst.level)
            val rr = severityRank(r.level)
            if (rr > rw || (rr == rw && r.position > worst.position)) r else worst
        }
    }

    // ─── 5. Uric Acid ───
    fun uricAcidNormalBand(
        gender: Gender,
        standard: UricAcidStandard = UricAcidStandard.KEMENKES_RSUP
    ): Pair<Double, Double> = when (standard) {
        UricAcidStandard.KEMENKES_RSUP -> if (gender == Gender.FEMALE) 2.4 to 6.0 else 3.4 to 7.0
        UricAcidStandard.KEMENKES_WHO -> if (gender == Gender.FEMALE) 2.6 to 6.0 else 3.5 to 7.0
        UricAcidStandard.IRA_ACR -> 2.4 to 6.8
    }

    fun classifyUricAcid(
        value: Double,
        gender: Gender,
        standard: UricAcidStandard = UricAcidStandard.KEMENKES_RSUP
    ): HealthStatusResult {
        val (minN, maxN) = uricAcidNormalBand(gender, standard)
        val minStr = fmt1(minN)
        val maxStr = fmt1(maxN)
        if (value < minN) {
            val t = (value / minN).coerceIn(0.15, 0.9)
            return HealthStatusResult(
                "Rendah",
                "Kadar asam urat di bawah rentang normal (< $minStr mg/dL).",
                StatusLevel.LOW,
                (t * 0.33).toFloat()
            )
        }
        if (value <= maxN) {
            val t = ((value - minN) / (maxN - minN)).coerceIn(0.1, 0.9)
            val target = if (standard == UricAcidStandard.IRA_ACR) {
                "batas larut serum dewasa ($minStr - $maxStr mg/dL)"
            } else {
                "normal untuk ${gender.label.lowercase()} ($minStr - $maxStr mg/dL)"
            }
            return HealthStatusResult(
                "Normal",
                "Kadar asam urat $target.",
                StatusLevel.NORMAL,
                (0.34 + t * 0.32).toFloat()
            )
        }
        val t = ((value - maxN) / 4.0).coerceIn(0.15, 0.92)
        return HealthStatusResult(
            "Tinggi",
            "Kadar asam urat tinggi (> $maxStr mg/dL). Perbanyak air putih & batasi makanan tinggi purin.",
            StatusLevel.HIGH,
            (0.67 + t * 0.33).toFloat()
        )
    }

    // ─── 6. Liver (SGOT / SGPT) ───
    fun sgotNormalMax(gender: Gender, standard: LiverStandard = LiverStandard.IFCC_DIASYS): Double =
        when (standard) {
            LiverStandard.IFCC_DIASYS -> if (gender == Gender.FEMALE) 31.0 else 37.0
            LiverStandard.ROCHE_NO_P5P -> if (gender == Gender.FEMALE) 32.0 else 40.0
            LiverStandard.KEMENKES_2011 -> 35.0
            LiverStandard.IFCC_P5P -> if (gender == Gender.FEMALE) 35.0 else 50.0
        }

    fun sgptNormalMax(gender: Gender, standard: LiverStandard = LiverStandard.IFCC_DIASYS): Double =
        when (standard) {
            LiverStandard.IFCC_DIASYS -> if (gender == Gender.FEMALE) 31.0 else 41.0
            LiverStandard.ROCHE_NO_P5P -> if (gender == Gender.FEMALE) 33.0 else 41.0
            LiverStandard.KEMENKES_2011 -> 35.0
            LiverStandard.IFCC_P5P -> if (gender == Gender.FEMALE) 34.0 else 45.0
        }

    private fun classifyEnzyme(name: String, value: Double, maxNormal: Double): HealthStatusResult {
        val borderlineMax = maxNormal * 2.0
        if (value <= maxNormal) {
            val t = (value / maxNormal).coerceIn(0.12, 0.92)
            return HealthStatusResult(
                "Normal",
                "Kadar $name dalam batas normal (<= ${maxNormal.roundToInt()} U/L).",
                StatusLevel.NORMAL,
                (t * 0.33).toFloat()
            )
        }
        if (value <= borderlineMax) {
            val t = ((value - maxNormal) / (borderlineMax - maxNormal)).coerceIn(0.12, 0.92)
            return HealthStatusResult(
                "Meningkat Ringan",
                "Kadar $name sedikit di atas normal (${(maxNormal + 1).roundToInt()} - ${borderlineMax.roundToInt()} U/L).",
                StatusLevel.RISK,
                (0.34 + t * 0.32).toFloat()
            )
        }
        val t = ((value - borderlineMax) / (maxNormal * 3.0)).coerceIn(0.15, 0.92)
        return HealthStatusResult(
            "Tinggi",
            "Kadar $name tinggi (> ${borderlineMax.roundToInt()} U/L). Disarankan konsultasi dengan dokter.",
            StatusLevel.HIGH,
            (0.67 + t * 0.33).toFloat()
        )
    }

    fun classifySgot(v: Double, g: Gender, s: LiverStandard = LiverStandard.IFCC_DIASYS) =
        classifyEnzyme("SGOT", v, sgotNormalMax(g, s))

    fun classifySgpt(v: Double, g: Gender, s: LiverStandard = LiverStandard.IFCC_DIASYS) =
        classifyEnzyme("SGPT", v, sgptNormalMax(g, s))

    fun classifyLiver(
        sgot: Double?,
        sgpt: Double?,
        gender: Gender,
        standard: LiverStandard = LiverStandard.IFCC_DIASYS
    ): HealthStatusResult {
        val r1 = sgot?.let { classifySgot(it, gender, standard) }
        val r2 = sgpt?.let { classifySgpt(it, gender, standard) }
        if (r1 != null && r2 != null) {
            val k1 = severityRank(r1.level)
            val k2 = severityRank(r2.level)
            if (k2 > k1) return r2
            if (k1 > k2) return r1
            return if (r2.position >= r1.position) r2 else r1
        }
        return r1 ?: r2 ?: HealthStatusResult("Normal", "Belum ada nilai.", StatusLevel.NORMAL, 0.16f)
    }

    // ─── 7. Kidney (Ureum & Creatinine) ───
    fun ureumNormalBand(standard: KidneyStandard = KidneyStandard.KEMENKES_RS): Pair<Double, Double> =
        when (standard) {
            KidneyStandard.KEMENKES_RS -> 10.0 to 50.0
            KidneyStandard.ROCHE_ENZYMATIC, KidneyStandard.ROCHE_JAFFE -> 16.6 to 48.5
        }

    fun creatinineNormalBand(
        gender: Gender,
        standard: KidneyStandard = KidneyStandard.KEMENKES_RS
    ): Pair<Double, Double> = when (standard) {
        KidneyStandard.KEMENKES_RS -> if (gender == Gender.FEMALE) 0.6 to 1.1 else 0.7 to 1.3
        KidneyStandard.ROCHE_ENZYMATIC -> if (gender == Gender.FEMALE) 0.51 to 0.95 else 0.67 to 1.17
        KidneyStandard.ROCHE_JAFFE -> if (gender == Gender.FEMALE) 0.50 to 0.90 else 0.70 to 1.20
    }

    fun classifyUreum(value: Double, standard: KidneyStandard = KidneyStandard.KEMENKES_RS): HealthStatusResult {
        val (minN, maxN) = ureumNormalBand(standard)
        val riskMax = maxN + 20.0
        if (value < minN) {
            val t = (value / minN).coerceIn(0.12, 0.9)
            return HealthStatusResult("Rendah", "Kadar ureum di bawah batas normal (< $minN mg/dL).", StatusLevel.LOW, (t * 0.25).toFloat())
        }
        if (value <= maxN) {
            val t = ((value - minN) / (maxN - minN)).coerceIn(0.1, 0.9)
            return HealthStatusResult("Normal", "Kadar ureum dalam batas normal ($minN - $maxN mg/dL).", StatusLevel.NORMAL, (0.25 + t * 0.25).toFloat())
        }
        if (value <= riskMax) {
            val t = ((value - maxN) / (riskMax - maxN)).coerceIn(0.1, 0.9)
            return HealthStatusResult("Meningkat Ringan", "Kadar ureum sedikit meningkat (> $maxN - ${riskMax.roundToInt()} mg/dL).", StatusLevel.RISK, (0.50 + t * 0.25).toFloat())
        }
        val t = ((value - riskMax) / 60.0).coerceIn(0.15, 0.92)
        return HealthStatusResult("Tinggi", "Kadar ureum tinggi (> ${riskMax.roundToInt()} mg/dL). Disarankan konsultasi dokter.", StatusLevel.HIGH, (0.75 + t * 0.25).toFloat())
    }

    fun classifyCreatinine(
        value: Double,
        gender: Gender,
        standard: KidneyStandard = KidneyStandard.KEMENKES_RS
    ): HealthStatusResult {
        val (minN, maxN) = creatinineNormalBand(gender, standard)
        val riskMax = maxN + 0.5
        if (value < minN) {
            val t = (value / minN).coerceIn(0.12, 0.9)
            return HealthStatusResult("Rendah", "Kadar kreatinin di bawah batas normal (< $minN mg/dL).", StatusLevel.LOW, (t * 0.25).toFloat())
        }
        if (value <= maxN) {
            val t = ((value - minN) / (maxN - minN)).coerceIn(0.1, 0.9)
            return HealthStatusResult("Normal", "Kadar kreatinin normal untuk ${gender.label.lowercase()} ($minN - $maxN mg/dL).", StatusLevel.NORMAL, (0.25 + t * 0.25).toFloat())
        }
        if (value <= riskMax) {
            val t = ((value - maxN) / (riskMax - maxN)).coerceIn(0.1, 0.9)
            return HealthStatusResult("Meningkat Ringan", "Kadar kreatinin sedikit meningkat (> $maxN - ${fmt2(riskMax)} mg/dL).", StatusLevel.RISK, (0.50 + t * 0.25).toFloat())
        }
        val t = ((value - riskMax) / 2.0).coerceIn(0.15, 0.92)
        return HealthStatusResult("Tinggi", "Kadar kreatinin tinggi (> ${fmt2(riskMax)} mg/dL). Disarankan pemeriksaan ke dokter.", StatusLevel.HIGH, (0.75 + t * 0.25).toFloat())
    }

    fun classifyKidney(
        ureum: Double?,
        creatinine: Double?,
        gender: Gender,
        standard: KidneyStandard = KidneyStandard.KEMENKES_RS
    ): HealthStatusResult {
        val u = ureum?.let { classifyUreum(it, standard) }
        val c = creatinine?.let { classifyCreatinine(it, gender, standard) }
        if (u != null && c != null) {
            val r1 = severityRank(u.level)
            val r2 = severityRank(c.level)
            if (r2 > r1) return c
            if (r1 > r2) return u
            return if (c.position >= u.position) c else u
        }
        return u ?: c ?: HealthStatusResult("Normal", "Belum ada nilai.", StatusLevel.NORMAL, 0.37f)
    }

    // ─── 8-11. Optional Metrics ───
    fun classifyHba1c(percent: Double): HealthStatusResult = when {
        percent < 5.7 -> {
            val t = ((percent - 4.0) / 1.7).coerceIn(0.1, 0.9)
            HealthStatusResult("Normal", "HbA1c normal (< 5,7%, acuan PERKENI / ADA).", StatusLevel.NORMAL, (0.15 + t * 0.28).toFloat())
        }
        percent < 6.5 -> {
            val t = ((percent - 5.7) / 0.8).coerceIn(0.1, 0.9)
            HealthStatusResult("Pradiabetes", "HbA1c dalam rentang pradiabetes (5,7 - 6,4%).", StatusLevel.RISK, (0.50 + t * 0.24).toFloat())
        }
        else -> {
            val t = ((percent - 6.5) / 4.5).coerceIn(0.15, 0.95)
            HealthStatusResult("Tinggi", "HbA1c tinggi (>= 6,5%, ambang diabetes PERKENI / ADA).", StatusLevel.HIGH, (0.76 + t * 0.22).toFloat())
        }
    }

    fun classifySpo2(spo2: Double): HealthStatusResult = when {
        spo2 >= 95.0 -> {
            val t = ((spo2 - 95.0) / 5.0).coerceIn(0.1, 0.9)
            HealthStatusResult("Normal", "Saturasi oksigen normal (95 - 100%).", StatusLevel.NORMAL, (0.25 + t * 0.25).toFloat())
        }
        spo2 >= 92.0 -> {
            val t = ((95.0 - spo2) / 3.0).coerceIn(0.1, 0.9)
            HealthStatusResult("Perlu Perhatian", "Saturasi oksigen sedikit turun (92 - 94%).", StatusLevel.RISK, (0.55 + t * 0.18).toFloat())
        }
        else -> HealthStatusResult("Rendah", "Saturasi oksigen rendah (< 92%). Segera cari evaluasi medis bila sesak.", StatusLevel.HIGH, 0.88f)
    }

    fun classifyTemperature(tempC: Double): HealthStatusResult = when {
        tempC < 36.0 -> HealthStatusResult("Rendah", "Suhu tubuh di bawah normal (< 36,0 °C).", StatusLevel.LOW, 0.15f)
        tempC <= 37.5 -> {
            val t = ((tempC - 36.0) / 1.5).coerceIn(0.1, 0.9)
            HealthStatusResult("Normal", "Suhu tubuh normal (36,0 - 37,5 °C).", StatusLevel.NORMAL, (0.25 + t * 0.25).toFloat())
        }
        tempC <= 38.0 -> HealthStatusResult("Hangat", "Suhu tubuh subfebris (37,6 - 38,0 °C). Istirahat dan cukupi cairan.", StatusLevel.RISK, 0.65f)
        else -> HealthStatusResult("Demam", "Suhu tubuh tinggi / demam (> 38,0 °C).", StatusLevel.HIGH, 0.88f)
    }

    fun classifySpo2Temp(spo2: Double?, tempC: Double?): HealthStatusResult {
        val s = spo2?.let { classifySpo2(it) }
        val t = tempC?.let { classifyTemperature(it) }
        if (s != null && t != null) {
            val r1 = severityRank(s.level)
            val r2 = severityRank(t.level)
            return if (r2 > r1) t else s
        }
        return s ?: t ?: HealthStatusResult("Normal", "Belum ada nilai.", StatusLevel.NORMAL, 0.37f)
    }

    fun classifySleep(durationMinutes: Int): HealthStatusResult = when {
        durationMinutes < 360 -> HealthStatusResult("Kurang Tidur", "Durasi tidur kurang dari 6 jam. Usahakan 7 - 9 jam.", StatusLevel.HIGH, 0.82f)
        durationMinutes < 420 -> HealthStatusResult("Cukup Ringan", "Durasi tidur 6 - 7 jam. Sedikit di bawah anjuran ideal (7 - 9 jam).", StatusLevel.RISK, 0.60f)
        durationMinutes <= 540 -> HealthStatusResult("Optimal", "Durasi tidur ideal dewasa (7 - 9 jam per malam).", StatusLevel.NORMAL, 0.38f)
        else -> HealthStatusResult("Berlebih", "Durasi tidur lebih dari 9 jam.", StatusLevel.LOW, 0.20f)
    }

    fun classifyWaist(cm: Double, gender: Gender): HealthStatusResult {
        val limit = if (gender == Gender.FEMALE) 80.0 else 90.0
        if (cm <= limit) {
            val t = ((cm - 55.0) / (limit - 55.0)).coerceIn(0.1, 0.9)
            return HealthStatusResult(
                "Normal",
                "Lingkar perut normal untuk ${gender.label.lowercase()} (<= ${limit.roundToInt()} cm, acuan Kemenkes RI).",
                StatusLevel.NORMAL,
                (0.22 + t * 0.26).toFloat()
            )
        }
        if (cm - limit <= 10.0) {
            return HealthStatusResult(
                "Berisiko",
                "Lingkar perut melebihi batas Kemenkes RI (> ${limit.roundToInt()} cm).",
                StatusLevel.RISK,
                0.65f
            )
        }
        return HealthStatusResult(
            "Tinggi",
            "Lingkar perut jauh di atas batas Kemenkes RI (> ${(limit + 10).roundToInt()} cm).",
            StatusLevel.HIGH,
            0.88f
        )
    }

    // ─── Reference Threshold Rows for Info Sheet (all 11 metrics, standard-aware) ───
    data class ThresholdRow(
        val label: String,
        val range: String,
        val level: StatusLevel
    )

    fun thresholdRows(type: MetricCardType, profile: UserProfile): List<ThresholdRow> = when (type) {
        MetricCardType.BLOOD_PRESSURE -> when (profile.bpStandard) {
            BpStandard.KEMENKES_ESC -> listOf(
                ThresholdRow("Rendah (Hipotensi)", "< 90 / < 60 mmHg", StatusLevel.LOW),
                ThresholdRow("Optimal", "< 120 / < 80 mmHg", StatusLevel.NORMAL),
                ThresholdRow("Normal", "120-129 / 80-84 mmHg", StatusLevel.NORMAL),
                ThresholdRow("Normal Berisiko", "130-139 / 85-89 mmHg", StatusLevel.RISK),
                ThresholdRow("Hipertensi", ">= 140 / >= 90 mmHg", StatusLevel.HIGH),
                ThresholdRow("Detak Jantung Normal", "60 - 100 bpm", StatusLevel.HEART)
            )
            BpStandard.ACC_AHA -> listOf(
                ThresholdRow("Rendah (Hipotensi)", "< 90 / < 60 mmHg", StatusLevel.LOW),
                ThresholdRow("Normal", "< 120 & < 80 mmHg", StatusLevel.NORMAL),
                ThresholdRow("Meningkat (Elevated)", "120-129 & < 80 mmHg", StatusLevel.RISK),
                ThresholdRow("Hipertensi Tahap 1", "130-139 atau 80-89 mmHg", StatusLevel.HIGH),
                ThresholdRow("Hipertensi Tahap 2", ">= 140 atau >= 90 mmHg", StatusLevel.HIGH),
                ThresholdRow("Detak Jantung Normal", "60 - 100 bpm", StatusLevel.HEART)
            )
            BpStandard.JNC7 -> listOf(
                ThresholdRow("Rendah (Hipotensi)", "< 90 / < 60 mmHg", StatusLevel.LOW),
                ThresholdRow("Normal", "< 120 & < 80 mmHg", StatusLevel.NORMAL),
                ThresholdRow("Prehipertensi", "120-139 atau 80-89 mmHg", StatusLevel.RISK),
                ThresholdRow("Hipertensi", ">= 140 atau >= 90 mmHg", StatusLevel.HIGH),
                ThresholdRow("Detak Jantung Normal", "60 - 100 bpm", StatusLevel.HEART)
            )
        }
        MetricCardType.BMI -> {
            val (_, maxN) = bmiNormalBand(profile.bmiStandard)
            val maxOver = bmiOverweightMax(profile.bmiStandard)
            listOf(
                ThresholdRow("Kurus", "< 18,5 kg/m²", StatusLevel.LOW),
                ThresholdRow("Normal (Ideal)", "18,5 - ${fmt1(maxN)} kg/m²", StatusLevel.NORMAL),
                ThresholdRow("Gemuk (Berlebih)", "${fmt1(maxN + 0.1)} - ${fmt1(maxOver)} kg/m²", StatusLevel.RISK),
                ThresholdRow("Obesitas", if (profile.bmiStandard == BmiStandard.KEMENKES) "> ${fmt1(maxOver)} kg/m²" else ">= ${fmt1(maxOver + 0.1)} kg/m²", StatusLevel.HIGH)
            )
        }
        MetricCardType.BLOOD_SUGAR -> {
            val puasaMax = if (profile.bloodSugarStandard == BloodSugarStandard.WHO_IDF) 109 else 99
            listOf(
                ThresholdRow("Rendah (Hipoglikemia)", "< 70 mg/dL", StatusLevel.LOW),
                ThresholdRow("Puasa Normal", "70 - $puasaMax mg/dL", StatusLevel.NORMAL),
                ThresholdRow("Puasa Berisiko", "${puasaMax + 1} - 125 mg/dL", StatusLevel.RISK),
                ThresholdRow("Puasa Tinggi", ">= 126 mg/dL", StatusLevel.HIGH),
                ThresholdRow("Sewaktu / 2 Jam PP Normal", "70 - 139 mg/dL", StatusLevel.NORMAL),
                ThresholdRow("Sewaktu / 2 Jam PP Berisiko", "140 - 199 mg/dL", StatusLevel.RISK),
                ThresholdRow("Sewaktu / 2 Jam PP Tinggi", ">= 200 mg/dL", StatusLevel.HIGH)
            )
        }
        MetricCardType.CHOLESTEROL -> {
            val totLim = if (profile.cholesterolStandard == CholesterolStandard.WHO_ESC) 190 else 200
            val ldlLim = if (profile.cholesterolStandard == CholesterolStandard.WHO_ESC) 116 else 130
            val hdlMin = hdlNormalMin(profile.gender, profile.cholesterolStandard).roundToInt()
            listOf(
                ThresholdRow("Kolesterol Total Normal", "< $totLim mg/dL", StatusLevel.NORMAL),
                ThresholdRow("Total Batas Tinggi", "$totLim - 239 mg/dL", StatusLevel.RISK),
                ThresholdRow("Total Tinggi", ">= 240 mg/dL", StatusLevel.HIGH),
                ThresholdRow("LDL Optimal / Normal", "< $ldlLim mg/dL", StatusLevel.NORMAL),
                ThresholdRow("LDL Tinggi", ">= 160 mg/dL", StatusLevel.HIGH),
                ThresholdRow("HDL Normal (${profile.gender.label})", ">= $hdlMin mg/dL", StatusLevel.NORMAL),
                ThresholdRow("Trigliserida Normal", "< 150 mg/dL", StatusLevel.NORMAL)
            )
        }
        MetricCardType.URIC_ACID -> {
            val (minU, maxU) = uricAcidNormalBand(profile.gender, profile.uricAcidStandard)
            listOf(
                ThresholdRow("Rendah", "< ${fmt1(minU)} mg/dL", StatusLevel.LOW),
                ThresholdRow("Normal (${profile.gender.label})", "${fmt1(minU)} - ${fmt1(maxU)} mg/dL", StatusLevel.NORMAL),
                ThresholdRow("Tinggi (Hiperurisemia)", "> ${fmt1(maxU)} mg/dL", StatusLevel.HIGH)
            )
        }
        MetricCardType.LIVER -> {
            val sg = sgotNormalMax(profile.gender, profile.liverStandard).roundToInt()
            val sp = sgptNormalMax(profile.gender, profile.liverStandard).roundToInt()
            listOf(
                ThresholdRow("SGOT (AST) Normal", "<= $sg U/L", StatusLevel.NORMAL),
                ThresholdRow("SGOT Meningkat Ringan", "${sg + 1} - ${sg * 2} U/L", StatusLevel.RISK),
                ThresholdRow("SGOT Tinggi", "> ${sg * 2} U/L", StatusLevel.HIGH),
                ThresholdRow("SGPT (ALT) Normal", "<= $sp U/L", StatusLevel.NORMAL),
                ThresholdRow("SGPT Meningkat Ringan", "${sp + 1} - ${sp * 2} U/L", StatusLevel.RISK),
                ThresholdRow("SGPT Tinggi", "> ${sp * 2} U/L", StatusLevel.HIGH)
            )
        }
        MetricCardType.KIDNEY -> {
            val (uMin, uMax) = ureumNormalBand(profile.kidneyStandard)
            val (cMin, cMax) = creatinineNormalBand(profile.gender, profile.kidneyStandard)
            listOf(
                ThresholdRow("Ureum Normal", "${fmt1(uMin)} - ${fmt1(uMax)} mg/dL", StatusLevel.NORMAL),
                ThresholdRow("Ureum Tinggi", "> ${fmt1(uMax + 20)} mg/dL", StatusLevel.HIGH),
                ThresholdRow("Kreatinin Normal (${profile.gender.label})", "${fmt2(cMin)} - ${fmt2(cMax)} mg/dL", StatusLevel.NORMAL),
                ThresholdRow("Kreatinin Meningkat Ringan", "${fmt2(cMax)} - ${fmt2(cMax + 0.5)} mg/dL", StatusLevel.RISK),
                ThresholdRow("Kreatinin Tinggi", "> ${fmt2(cMax + 0.5)} mg/dL", StatusLevel.HIGH)
            )
        }
        MetricCardType.HBA1C -> listOf(
            ThresholdRow("Normal", "< 5,7%", StatusLevel.NORMAL),
            ThresholdRow("Pradiabetes", "5,7 - 6,4%", StatusLevel.RISK),
            ThresholdRow("Tinggi (Ambang Diabetes)", ">= 6,5%", StatusLevel.HIGH)
        )
        MetricCardType.SPO2_TEMP -> listOf(
            ThresholdRow("SpO2 Normal", "95 - 100%", StatusLevel.NORMAL),
            ThresholdRow("SpO2 Perlu Perhatian", "92 - 94%", StatusLevel.RISK),
            ThresholdRow("SpO2 Rendah", "< 92%", StatusLevel.HIGH),
            ThresholdRow("Suhu Normal", "36,0 - 37,5 °C", StatusLevel.NORMAL),
            ThresholdRow("Suhu Subfebris / Hangat", "37,6 - 38,0 °C", StatusLevel.RISK),
            ThresholdRow("Demam", "> 38,0 °C", StatusLevel.HIGH)
        )
        MetricCardType.SLEEP -> listOf(
            ThresholdRow("Kurang Tidur", "< 6 jam", StatusLevel.HIGH),
            ThresholdRow("Cukup Ringan", "6 - 7 jam", StatusLevel.RISK),
            ThresholdRow("Optimal (Dewasa)", "7 - 9 jam", StatusLevel.NORMAL),
            ThresholdRow("Berlebih", "> 9 jam", StatusLevel.LOW)
        )
        MetricCardType.WAIST -> {
            val lim = if (profile.gender == Gender.FEMALE) 80 else 90
            listOf(
                ThresholdRow("Normal (${profile.gender.label})", "<= $lim cm", StatusLevel.NORMAL),
                ThresholdRow("Berisiko Metabolik", "${lim + 1} - ${lim + 10} cm", StatusLevel.RISK),
                ThresholdRow("Tinggi", "> ${lim + 10} cm", StatusLevel.HIGH)
            )
        }
    }
}
