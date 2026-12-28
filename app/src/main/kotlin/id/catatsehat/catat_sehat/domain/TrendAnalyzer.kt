package id.catatsehat.catat_sehat.domain

import id.catatsehat.catat_sehat.models.*
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.temporal.ChronoUnit
import java.util.Locale
import kotlin.math.abs
import kotlin.math.roundToInt

data class TrendInsight(
    val title: String,
    val headline: String,
    val detail: String,
    val isWarning: Boolean = false
)

data class LocalTrendSummary(
    val windowDays: Int = 30,
    val morningAvgSys: Double? = null,
    val morningAvgDia: Double? = null,
    val eveningAvgSys: Double? = null,
    val eveningAvgDia: Double? = null,
    val medAdherencePercent: Double? = null,
    val routineTakenCount: Int = 0,
    val routineExpectedCount: Int = 0,
    val prnCount: Int = 0,
    val insights: List<TrendInsight> = emptyList()
)

object TrendAnalyzer {
    fun analyze(
        bpRecords: List<BloodPressureRecord>,
        bsRecords: List<BloodSugarRecord>,
        bmiRecords: List<BmiRecord>,
        schedules: List<MedicationSchedule>,
        medLogs: List<MedicationLog>,
        prnLogs: List<PrnMedicationLog>,
        checkups: List<CheckupReminder>,
        nowMs: Long = System.currentTimeMillis(),
        windowDays: Int = 30
    ): LocalTrendSummary {
        val zone = ZoneId.systemDefault()
        val cutoffMs = nowMs - windowDays * 24L * 60L * 60L * 1000L
        val insights = mutableListOf<TrendInsight>()

        val recentBp = bpRecords.filter { it.recordedAtMs >= cutoffMs }
        val morningBp = recentBp.filter {
            val h = Instant.ofEpochMilli(it.recordedAtMs).atZone(zone).hour
            h in 4..11
        }
        val eveningBp = recentBp.filter {
            val h = Instant.ofEpochMilli(it.recordedAtMs).atZone(zone).hour
            h in 17..23
        }

        val mSys = morningBp.takeIf { it.isNotEmpty() }?.map { it.systolic }?.average()
        val mDia = morningBp.takeIf { it.isNotEmpty() }?.map { it.diastolic }?.average()
        val eSys = eveningBp.takeIf { it.isNotEmpty() }?.map { it.systolic }?.average()
        val eDia = eveningBp.takeIf { it.isNotEmpty() }?.map { it.diastolic }?.average()

        if (mSys != null && mDia != null && eSys != null && eDia != null) {
            val diffSys = (mSys - eSys).roundToInt()
            val diffAbs = abs(diffSys)
            val relation = when {
                diffSys > 3 -> "Tensi pagi rata-rata $diffAbs mmHg lebih tinggi dibanding malam."
                diffSys < -3 -> "Tensi malam rata-rata $diffAbs mmHg lebih tinggi dibanding pagi."
                else -> "Tensi pagi dan malam relatif stabil (selisih $diffAbs mmHg)."
            }
            insights += TrendInsight(
                title = "Tekanan Darah Pagi vs Malam ($windowDays hari)",
                headline = "Pagi ${mSys.roundToInt()}/${mDia.roundToInt()} vs Malam ${eSys.roundToInt()}/${eDia.roundToInt()} mmHg",
                detail = relation,
                isWarning = diffAbs >= 15 || mSys >= 140 || eSys >= 140
            )
        } else if (recentBp.isNotEmpty()) {
            val avgS = recentBp.map { it.systolic }.average()
            val avgD = recentBp.map { it.diastolic }.average()
            insights += TrendInsight(
                title = "Rata-Rata Tekanan Darah ($windowDays hari)",
                headline = "${avgS.roundToInt()}/${avgD.roundToInt()} mmHg (${recentBp.size}x ukur)",
                detail = "Tambahkan catatan pagi dan malam untuk melihat perbandingan tensi pagi vs malam.",
                isWarning = avgS >= 140 || avgD >= 90
            )
        }

        val activeSchedules = schedules.filter { it.active }
        val recentLogs = medLogs.filter { it.takenAtMs >= cutoffMs }
        val recentPrn = prnLogs.filter { it.takenAtMs >= cutoffMs }

        var expected = 0
        for (s in activeSchedules) {
            val since = maxOf(s.createdAtMs, cutoffMs)
            val daysActive = (((nowMs - since) / (24L * 60L * 60L * 1000L)).toInt() + 1).coerceIn(1, windowDays)
            expected += daysActive * s.times.size
        }
        val adherence = if (expected > 0) ((recentLogs.size.toDouble() / expected) * 100.0).coerceIn(0.0, 100.0) else null
        if (adherence != null) {
            insights += TrendInsight(
                title = "Kepatuhan Minum Obat ($windowDays hari)",
                headline = "${adherence.roundToInt()}% (${recentLogs.size}/$expected dosis)",
                detail = if (recentPrn.isEmpty()) {
                    "Tidak ada obat insidental tambahan dalam $windowDays hari terakhir."
                } else {
                    "Tercatat juga ${recentPrn.size}x obat insidental di luar jadwal rutin."
                },
                isWarning = adherence < 80.0
            )
        } else if (recentPrn.isNotEmpty()) {
            insights += TrendInsight(
                title = "Obat Insidental ($windowDays hari)",
                headline = "${recentPrn.size}x konsumsi obat sesuai kebutuhan",
                detail = "Tercatat di riwayat obat harian gabungan."
            )
        }

        val recentBs = bsRecords.filter { it.recordedAtMs >= cutoffMs }
        if (recentBs.isNotEmpty()) {
            val avgBs = recentBs.map { it.valueMgDl }.average()
            insights += TrendInsight(
                title = "Rata-Rata Gula Darah ($windowDays hari)",
                headline = "${avgBs.roundToInt()} mg/dL (${recentBs.size}x cek)",
                detail = if (avgBs >= 140) {
                    "Rata-rata cenderung tinggi. Evaluasi pola makan dan jadwal cek puasa/2 jam PP."
                } else {
                    "Rata-rata gula darah terjaga dalam rentang aman."
                },
                isWarning = avgBs >= 140
            )
        }

        val recentBmi = bmiRecords.filter { it.recordedAtMs >= cutoffMs }.sortedBy { it.recordedAtMs }
        if (recentBmi.size >= 2) {
            val delta = recentBmi.last().weightKg - recentBmi.first().weightKg
            val sign = if (delta > 0) "+" else ""
            insights += TrendInsight(
                title = "Perubahan Berat Badan ($windowDays hari)",
                headline = "$sign${String.format(Locale.US, "%.1f", delta)} kg (${String.format(Locale.US, "%.1f", recentBmi.last().weightKg)} kg)",
                detail = "Dibandingkan catatan awal ${String.format(Locale.US, "%.1f", recentBmi.first().weightKg)} kg dalam periode ini."
            )
        }

        val activeCheckups = checkups.filter { it.active }.sortedBy { it.nextDateMs }
        if (activeCheckups.isNotEmpty()) {
            val nearest = activeCheckups.first()
            val today = Instant.ofEpochMilli(nowMs).atZone(zone).toLocalDate()
            val nextDay = Instant.ofEpochMilli(nearest.nextDateMs).atZone(zone).toLocalDate()
            val daysLeft = ChronoUnit.DAYS.between(today, nextDay).toInt()
            val timing = when {
                daysLeft < 0 -> "Terlewat ${abs(daysLeft)} hari"
                daysLeft == 0 -> "Hari ini"
                else -> "$daysLeft hari lagi"
            }
            insights += TrendInsight(
                title = "Jadwal Kontrol Terdekat",
                headline = "${nearest.title} ($timing)",
                detail = nearest.location ?: nearest.category.label,
                isWarning = daysLeft <= 3
            )
        }

        return LocalTrendSummary(
            windowDays = windowDays,
            morningAvgSys = mSys,
            morningAvgDia = mDia,
            eveningAvgSys = eSys,
            eveningAvgDia = eDia,
            medAdherencePercent = adherence,
            routineTakenCount = recentLogs.size,
            routineExpectedCount = expected,
            prnCount = recentPrn.size,
            insights = insights
        )
    }
}
