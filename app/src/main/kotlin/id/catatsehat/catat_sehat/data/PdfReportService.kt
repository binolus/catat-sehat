package id.catatsehat.catat_sehat.data

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import id.catatsehat.catat_sehat.domain.HealthClassifier
import id.catatsehat.catat_sehat.models.UserProfile
import java.io.ByteArrayOutputStream
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

data class PdfPeriodSpec(
    val daysWindow: Int? = 90,
    val startMs: Long? = null,
    val endMs: Long? = null,
    val label: String = when (daysWindow) {
        null -> "Seluruh Riwayat"
        else -> "$daysWindow Hari Terakhir"
    }
)

/**
 * Generates a clean, zero-dependency A4 doctor summary PDF using Android's native PdfDocument.
 */
object PdfReportService {
    private val dateFmt = SimpleDateFormat("d MMM yyyy, HH:mm", Locale("id", "ID"))

    fun generateSummaryPdf(context: Context, daysWindow: Int? = 90): ByteArray {
        return generateSummaryPdf(context, PdfPeriodSpec(daysWindow = daysWindow))
    }

    fun generateSummaryPdf(context: Context, period: PdfPeriodSpec): ByteArray {
        val db = DatabaseHelper.getInstance(context)
        val profile: UserProfile = db.getProfile()
        val cutoff = if (period.startMs == null) {
            period.daysWindow?.let { System.currentTimeMillis() - it * 24L * 60L * 60L * 1000L }
        } else null

        fun inRange(ts: Long): Boolean {
            if (period.startMs != null && period.endMs != null) {
                return ts in period.startMs..period.endMs
            }
            return cutoff == null || ts >= cutoff
        }

        val bp = db.getBloodPressureRecords(50).filter { inRange(it.recordedAtMs) }
        val bs = db.getBloodSugarRecords(50).filter { inRange(it.recordedAtMs) }
        val bmi = db.getBmiRecords(30).filter { inRange(it.recordedAtMs) }
        val chol = db.getCholesterolRecords(30).filter { inRange(it.recordedAtMs) }
        val uric = db.getUricAcidRecords(30).filter { inRange(it.recordedAtMs) }
        val liver = db.getLiverRecords(20).filter { inRange(it.recordedAtMs) }
        val kidney = db.getKidneyRecords(20).filter { inRange(it.recordedAtMs) }
        val meds = db.getMedicationSchedules().filter { it.active }

        val doc = PdfDocument()
        val pageWidth = 595
        val pageHeight = 842
        val margin = 42f

        val titlePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#1C1B1A")
            textSize = 18f
            typeface = Typeface.create(Typeface.SERIF, Typeface.BOLD)
        }
        val sectionPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#224228")
            textSize = 12.5f
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
        }
        val bodyPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#1C1B1A")
            textSize = 10f
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.NORMAL)
        }
        val mutedPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#66625C")
            textSize = 9f
        }
        val linePaint = Paint().apply {
            color = Color.parseColor("#E1DCD3")
            strokeWidth = 1f
        }

        var pageNum = 1
        var page = doc.startPage(PdfDocument.PageInfo.Builder(pageWidth, pageHeight, pageNum).create())
        var canvas: Canvas = page.canvas
        var y = 48f

        fun ensureSpace(needed: Float) {
            if (y + needed > pageHeight - 48f) {
                doc.finishPage(page)
                pageNum++
                page = doc.startPage(PdfDocument.PageInfo.Builder(pageWidth, pageHeight, pageNum).create())
                canvas = page.canvas
                y = 48f
            }
        }

        fun drawSection(title: String, rows: List<String>) {
            if (rows.isEmpty()) return
            ensureSpace(38f)
            y += 10f
            canvas.drawText(title, margin, y, sectionPaint)
            y += 6f
            canvas.drawLine(margin, y, pageWidth - margin, y, linePaint)
            y += 14f
            for (row in rows) {
                ensureSpace(16f)
                canvas.drawText(row, margin, y, bodyPaint)
                y += 14f
            }
        }

        val periodLabel = period.label
        canvas.drawText("Ringkasan Kesehatan Catat Sehat", margin, y, titlePaint)
        y += 18f
        canvas.drawText(
            "Profil: ${profile.name} (${profile.gender.label})  |  Periode: $periodLabel  |  Dicetak: ${dateFmt.format(Date())}",
            margin,
            y,
            mutedPaint
        )
        y += 10f
        canvas.drawLine(margin, y, pageWidth - margin, y, linePaint)
        y += 14f

        drawSection(
            "Tekanan Darah (${bp.size} catatan)",
            bp.take(15).map { r ->
                val st = HealthClassifier.classifyBloodPressure(r.systolic, r.diastolic, profile.bpStandard)
                val hr = r.heartRate?.let { ", Nadi $it bpm" }.orEmpty()
                "${dateFmt.format(Date(r.recordedAtMs))}  -  ${r.systolic}/${r.diastolic} mmHg$hr  [${st.label}]"
            }
        )
        drawSection(
            "Gula Darah (${bs.size} catatan)",
            bs.take(15).map { r ->
                val st = HealthClassifier.classifyBloodSugar(r.valueMgDl, r.type, profile.bloodSugarStandard)
                "${dateFmt.format(Date(r.recordedAtMs))}  -  ${r.valueMgDl.toInt()} mg/dL (${r.type.label})  [${st.label}]"
            }
        )
        drawSection(
            "Tinggi & Berat Badan / IMT (${bmi.size} catatan)",
            bmi.take(10).map { r ->
                val st = HealthClassifier.classifyBmi(r.bmi, profile.bmiStandard)
                "${dateFmt.format(Date(r.recordedAtMs))}  -  ${String.format(Locale.US, "%.1f", r.weightKg)} kg / ${String.format(Locale.US, "%.1f", r.heightCm)} cm (IMT ${String.format(Locale.US, "%.1f", r.bmi)})  [${st.label}]"
            }
        )
        drawSection(
            "Kolesterol & Profil Lipid (${chol.size} catatan)",
            chol.take(10).map { r ->
                val st = HealthClassifier.classifyLipidProfile(r, profile.gender, profile.cholesterolStandard)
                val extras = listOfNotNull(
                    r.ldlMgDl?.let { "LDL ${it.toInt()}" },
                    r.hdlMgDl?.let { "HDL ${it.toInt()}" },
                    r.triglyceridesMgDl?.let { "TG ${it.toInt()}" }
                ).joinToString(", ")
                val extraStr = if (extras.isNotEmpty()) " ($extras)" else ""
                "${dateFmt.format(Date(r.recordedAtMs))}  -  Total ${r.totalMgDl.toInt()} mg/dL$extraStr  [${st.label}]"
            }
        )
        drawSection(
            "Asam Urat (${uric.size} catatan)",
            uric.take(10).map { r ->
                val st = HealthClassifier.classifyUricAcid(r.valueMgDl, profile.gender, profile.uricAcidStandard)
                "${dateFmt.format(Date(r.recordedAtMs))}  -  ${String.format(Locale.US, "%.1f", r.valueMgDl)} mg/dL  [${st.label}]"
            }
        )
        drawSection(
            "Fungsi Hati - SGOT / SGPT (${liver.size} catatan)",
            liver.take(8).map { r ->
                val st = HealthClassifier.classifyLiver(r.sgot, r.sgpt, profile.gender, profile.liverStandard)
                "${dateFmt.format(Date(r.recordedAtMs))}  -  SGOT ${r.sgot?.toInt() ?: "-"} / SGPT ${r.sgpt?.toInt() ?: "-"} U/L  [${st.label}]"
            }
        )
        drawSection(
            "Fungsi Ginjal - Ureum / Kreatinin (${kidney.size} catatan)",
            kidney.take(8).map { r ->
                val st = HealthClassifier.classifyKidney(r.ureum, r.creatinine, profile.gender, profile.kidneyStandard)
                "${dateFmt.format(Date(r.recordedAtMs))}  -  Ureum ${r.ureum ?: "-"} / Kreatinin ${r.creatinine ?: "-"} mg/dL  [${st.label}]"
            }
        )
        drawSection(
            "Obat Rutin Aktif (${meds.size})",
            meds.map { m ->
                "${m.name} ${m.dosage} (${m.form}) - ${m.rule} · Jam: ${m.times.joinToString(", ")}"
            }
        )

        ensureSpace(26f)
        y += 14f
        canvas.drawText(
            "Catatan: Laporan ini adalah ringkasan pencatatan mandiri Catat Sehat, bukan diagnosis medis resmi.",
            margin,
            y,
            mutedPaint
        )

        doc.finishPage(page)
        val out = ByteArrayOutputStream()
        doc.writeTo(out)
        doc.close()
        return out.toByteArray()
    }
}
