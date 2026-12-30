package id.catatsehat.catat_sehat.data

import android.content.Context
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.pdf.PdfDocument
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import id.catatsehat.catat_sehat.domain.HealthClassifier
import id.catatsehat.catat_sehat.domain.TrendAnalyzer
import id.catatsehat.catat_sehat.models.*
import java.io.ByteArrayOutputStream
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.roundToInt

data class PdfPeriodSpec(
    val daysWindow: Int? = 90,
    val startMs: Long? = null,
    val endMs: Long? = null,
    val label: String = when (daysWindow) {
        null -> "Seluruh Riwayat"
        else -> "$daysWindow Hari Terakhir"
    }
) {
    val isCustomRange: Boolean get() = startMs != null || endMs != null
}

private data class PdfCell(
    val text: String = "",
    val subtext: String? = null,
    val statusBadge: HealthStatusResult? = null,
    val centerAlign: Boolean = false
)

/**
 * Generates a structured A4 medical summary PDF (v2 parity with v1.5.4) using Android's native
 * PdfDocument + Canvas + StaticLayout: 2-column header, styled tables with repeating blue headers,
 * zebra striping, colored status badges, reason/reference-range column, mini trend charts,
 * routine medication adherence + PRN table, optional metrics, and numbered page footers.
 */
object PdfReportService {
    private const val PAGE_W = 595
    private const val PAGE_H = 842
    private const val MARGIN = 28f
    private const val CONTENT_W = PAGE_W - MARGIN * 2f
    private const val BOTTOM_LIMIT = PAGE_H - 42f

    private val primaryColor = Color.parseColor("#1565C0")
    private val textDarkColor = Color.parseColor("#1A2433")
    private val textMutedColor = Color.parseColor("#5F6D7E")
    private val oddRowBgColor = Color.parseColor("#F6F9FD")
    private val borderColor = Color.parseColor("#D8E2EE")

    private fun statusPalette(level: StatusLevel): Pair<Int, Int> = when (level) {
        StatusLevel.LOW -> Color.parseColor("#946805") to Color.parseColor("#FBF4DF")
        StatusLevel.NORMAL -> Color.parseColor("#1F6E43") to Color.parseColor("#EBF5EE")
        StatusLevel.RISK -> Color.parseColor("#B3620C") to Color.parseColor("#FCEFE0")
        StatusLevel.HIGH -> Color.parseColor("#C43429") to Color.parseColor("#FDECEB")
        StatusLevel.HEART -> Color.parseColor("#B82E4A") to Color.parseColor("#FDECEF")
    }

    private fun shortReason(status: HealthStatusResult): String {
        val s = status.summary.trim()
        val idx = s.indexOf(". ")
        return if (idx in 1..94) s.substring(0, idx) else s
    }

    private fun reasonCell(status: HealthStatusResult, notes: String?): PdfCell {
        val trimmed = notes?.trim().orEmpty()
        return PdfCell(
            text = shortReason(status),
            subtext = if (trimmed.isNotEmpty()) "Catatan: $trimmed" else null
        )
    }

    fun buildFileName(period: PdfPeriodSpec, nowMs: Long = System.currentTimeMillis()): String {
        val stampFmt = SimpleDateFormat("yyyyMMdd", Locale.US)
        if (period.startMs != null && period.endMs != null) {
            val s = stampFmt.format(Date(period.startMs))
            val e = stampFmt.format(Date(period.endMs))
            return if (s == e) "ringkasan_catat_sehat_$s.pdf" else "ringkasan_catat_sehat_${s}_$e.pdf"
        }
        return "ringkasan_catat_sehat_${stampFmt.format(Date(nowMs))}.pdf"
    }

    fun generateSummaryPdf(context: Context, daysWindow: Int? = 90): ByteArray {
        return generateSummaryPdf(context, PdfPeriodSpec(daysWindow = daysWindow))
    }

    fun generateSummaryPdf(context: Context, period: PdfPeriodSpec): ByteArray {
        val db = DatabaseHelper.getInstance(context)
        val profile = db.getProfile()
        val isCustom = period.isCustomRange
        val cutoff = if (!isCustom) {
            period.daysWindow?.let { System.currentTimeMillis() - it * 24L * 60L * 60L * 1000L }
        } else null

        fun inRange(ts: Long): Boolean {
            if (isCustom) {
                if (period.startMs != null && ts < period.startMs) return false
                if (period.endMs != null && ts > period.endMs) return false
                return true
            }
            return cutoff == null || ts >= cutoff
        }

        val bmi = db.getBmiRecords().filter { inRange(it.recordedAtMs) }
        val bp = db.getBloodPressureRecords().filter { inRange(it.recordedAtMs) }
        val bs = db.getBloodSugarRecords().filter { inRange(it.recordedAtMs) }
        val chol = db.getCholesterolRecords().filter { inRange(it.recordedAtMs) }
        val uric = db.getUricAcidRecords().filter { inRange(it.recordedAtMs) }
        val liver = db.getLiverRecords().filter { inRange(it.recordedAtMs) }
        val kidney = db.getKidneyRecords().filter { inRange(it.recordedAtMs) }
        val meds = db.getMedicationSchedules().filter { it.active }
        val medLogs = db.getMedicationLogs(null, 500).filter { inRange(it.takenAtMs) }
        val prnLogs = db.getPrnMedicationLogs(300).filter { inRange(it.takenAtMs) }
        val hba1c = db.getHba1cRecords().filter { inRange(it.recordedAtMs) }
        val spo2Temp = db.getSpo2TempRecords().filter { inRange(it.recordedAtMs) }
        val sleep = db.getSleepRecords().filter { inRange(it.recordedAtMs) }
        val waist = db.getWaistRecords().filter { inRange(it.recordedAtMs) }

        val trendSummary = TrendAnalyzer.analyze(
            bpRecords = bp,
            bsRecords = bs,
            bmiRecords = bmi,
            schedules = meds,
            medLogs = medLogs,
            prnLogs = prnLogs,
            checkups = emptyList(),
            windowDays = period.daysWindow ?: 30
        )

        val idLocale = Locale.forLanguageTag("id-ID")
        val dateFmt = SimpleDateFormat("d MMM yyyy HH:mm", idLocale)
        val shortFmt = SimpleDateFormat("d MMM yyyy", idLocale)
        val printedAt = dateFmt.format(Date())

        val summaryRows = buildSummaryRows(profile, bmi, bp, bs, chol, uric, liver, kidney, shortFmt)

        // Two-pass rendering: pass 1 counts total pages accurately; pass 2 writes the actual PDF with "Hal X/Y".
        val totalPages = renderPass(
            dryRun = true,
            totalPagesKnown = 1,
            profile = profile,
            period = period,
            printedAt = printedAt,
            summaryRows = summaryRows,
            meds = meds,
            bp = bp,
            bs = bs,
            bmi = bmi,
            chol = chol,
            uric = uric,
            liver = liver,
            kidney = kidney,
            trendSummary = trendSummary,
            prnLogs = prnLogs,
            hba1c = hba1c,
            spo2Temp = spo2Temp,
            sleep = sleep,
            waist = waist,
            dateFmt = dateFmt,
            shortFmt = shortFmt
        ).first

        return renderPass(
            dryRun = false,
            totalPagesKnown = totalPages,
            profile = profile,
            period = period,
            printedAt = printedAt,
            summaryRows = summaryRows,
            meds = meds,
            bp = bp,
            bs = bs,
            bmi = bmi,
            chol = chol,
            uric = uric,
            liver = liver,
            kidney = kidney,
            trendSummary = trendSummary,
            prnLogs = prnLogs,
            hba1c = hba1c,
            spo2Temp = spo2Temp,
            sleep = sleep,
            waist = waist,
            dateFmt = dateFmt,
            shortFmt = shortFmt
        ).second
    }

    private fun buildSummaryRows(
        profile: UserProfile,
        bmi: List<BmiRecord>,
        bp: List<BloodPressureRecord>,
        bs: List<BloodSugarRecord>,
        chol: List<CholesterolRecord>,
        uric: List<UricAcidRecord>,
        liver: List<LiverRecord>,
        kidney: List<KidneyRecord>,
        shortFmt: SimpleDateFormat
    ): List<List<PdfCell>> {
        val bmiSt = bmi.firstOrNull()?.let { HealthClassifier.classifyBmi(it.bmi, profile.bmiStandard) }
        val bpSt = bp.firstOrNull()?.let { HealthClassifier.classifyBloodPressure(it.systolic, it.diastolic, profile.bpStandard) }
        val bsSt = bs.firstOrNull()?.let { HealthClassifier.classifyBloodSugar(it.valueMgDl, it.type, profile.bloodSugarStandard) }
        val cholSt = chol.firstOrNull()?.let { HealthClassifier.classifyLipidProfile(it, profile.gender, profile.cholesterolStandard) }
        val uricSt = uric.firstOrNull()?.let { HealthClassifier.classifyUricAcid(it.valueMgDl, profile.gender, profile.uricAcidStandard) }
        val liverSt = liver.firstOrNull()?.let { HealthClassifier.classifyLiver(it.sgot, it.sgpt, profile.gender, profile.liverStandard) }
        val kidneySt = kidney.firstOrNull()?.let { HealthClassifier.classifyKidney(it.ureum, it.creatinine, profile.gender, profile.kidneyStandard) }

        return listOf(
            listOf(
                PdfCell("IMT (Tinggi/Berat)"),
                PdfCell(bmi.firstOrNull()?.let {
                    "${String.format(Locale.US, "%.1f", it.bmi)} kg/m² (${String.format(Locale.US, "%.1f", it.weightKg)} kg / ${it.heightCm.roundToInt()} cm)"
                } ?: "-"),
                bmiSt?.let { PdfCell(statusBadge = it, centerAlign = true) } ?: PdfCell("-", centerAlign = true),
                PdfCell(bmi.firstOrNull()?.let { shortFmt.format(Date(it.recordedAtMs)) } ?: "-")
            ),
            listOf(
                PdfCell("Tekanan Darah"),
                PdfCell(bp.firstOrNull()?.let {
                    "${it.systolic}/${it.diastolic} mmHg${it.heartRate?.let { hr -> " ($hr bpm)" }.orEmpty()}"
                } ?: "-"),
                bpSt?.let { PdfCell(statusBadge = it, centerAlign = true) } ?: PdfCell("-", centerAlign = true),
                PdfCell(bp.firstOrNull()?.let { shortFmt.format(Date(it.recordedAtMs)) } ?: "-")
            ),
            listOf(
                PdfCell("Gula Darah"),
                PdfCell(bs.firstOrNull()?.let { "${it.valueMgDl.roundToInt()} mg/dL (${it.type.label})" } ?: "-"),
                bsSt?.let { PdfCell(statusBadge = it, centerAlign = true) } ?: PdfCell("-", centerAlign = true),
                PdfCell(bs.firstOrNull()?.let { shortFmt.format(Date(it.recordedAtMs)) } ?: "-")
            ),
            listOf(
                PdfCell("Kolesterol & Lipid"),
                PdfCell(chol.firstOrNull()?.let { r ->
                    val parts = buildList {
                        add("Total ${r.totalMgDl.roundToInt()}")
                        r.ldlMgDl?.let { add("LDL ${it.roundToInt()}") }
                        r.hdlMgDl?.let { add("HDL ${it.roundToInt()}") }
                        r.triglyceridesMgDl?.let { add("TG ${it.roundToInt()}") }
                    }
                    "${parts.joinToString(" | ")} mg/dL"
                } ?: "-"),
                cholSt?.let { PdfCell(statusBadge = it, centerAlign = true) } ?: PdfCell("-", centerAlign = true),
                PdfCell(chol.firstOrNull()?.let { shortFmt.format(Date(it.recordedAtMs)) } ?: "-")
            ),
            listOf(
                PdfCell("Asam Urat"),
                PdfCell(uric.firstOrNull()?.let { "${String.format(Locale.US, "%.1f", it.valueMgDl)} mg/dL" } ?: "-"),
                uricSt?.let { PdfCell(statusBadge = it, centerAlign = true) } ?: PdfCell("-", centerAlign = true),
                PdfCell(uric.firstOrNull()?.let { shortFmt.format(Date(it.recordedAtMs)) } ?: "-")
            ),
            listOf(
                PdfCell("SGOT / SGPT"),
                PdfCell(liver.firstOrNull()?.let {
                    "SGOT ${it.sgot?.roundToInt() ?: "-"} | SGPT ${it.sgpt?.roundToInt() ?: "-"} U/L"
                } ?: "-"),
                liverSt?.let { PdfCell(statusBadge = it, centerAlign = true) } ?: PdfCell("-", centerAlign = true),
                PdfCell(liver.firstOrNull()?.let { shortFmt.format(Date(it.recordedAtMs)) } ?: "-")
            ),
            listOf(
                PdfCell("Ureum / Kreatinin"),
                PdfCell(kidney.firstOrNull()?.let {
                    "Ureum ${it.ureum?.roundToInt() ?: "-"} | Cr ${it.creatinine?.let { c -> String.format(Locale.US, "%.2f", c) } ?: "-"} mg/dL"
                } ?: "-"),
                kidneySt?.let { PdfCell(statusBadge = it, centerAlign = true) } ?: PdfCell("-", centerAlign = true),
                PdfCell(kidney.firstOrNull()?.let { shortFmt.format(Date(it.recordedAtMs)) } ?: "-")
            )
        )
    }

    private fun renderPass(
        dryRun: Boolean,
        totalPagesKnown: Int,
        profile: UserProfile,
        period: PdfPeriodSpec,
        printedAt: String,
        summaryRows: List<List<PdfCell>>,
        meds: List<MedicationSchedule>,
        bp: List<BloodPressureRecord>,
        bs: List<BloodSugarRecord>,
        bmi: List<BmiRecord>,
        chol: List<CholesterolRecord>,
        uric: List<UricAcidRecord>,
        liver: List<LiverRecord>,
        kidney: List<KidneyRecord>,
        trendSummary: id.catatsehat.catat_sehat.domain.LocalTrendSummary,
        prnLogs: List<PrnMedicationLog>,
        hba1c: List<Hba1cRecord>,
        spo2Temp: List<Spo2TempRecord>,
        sleep: List<SleepRecord>,
        waist: List<WaistRecord>,
        dateFmt: SimpleDateFormat,
        shortFmt: SimpleDateFormat
    ): Pair<Int, ByteArray> {
        val doc = if (!dryRun) PdfDocument() else null
        var pageNum = 0
        var page: PdfDocument.Page? = null
        var canvas: Canvas? = null
        var y = MARGIN

        val titlePaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            color = primaryColor
            textSize = 14.5f
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
        }
        val headerMetaBold = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            color = textDarkColor
            textSize = 9.3f
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
        }
        val headerMetaReg = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            color = textDarkColor
            textSize = 9.5f
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.NORMAL)
        }
        val headerMetaMuted = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            color = textMutedColor
            textSize = 8.4f
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.NORMAL)
        }
        val sectionTitlePaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            color = primaryColor
            textSize = 11f
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
        }
        val tableHeaderTextPaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            textSize = 8.3f
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
        }
        val cellTextPaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            color = textDarkColor
            textSize = 8.1f
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.NORMAL)
        }
        val cellSubPaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            color = textMutedColor
            textSize = 7.3f
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.NORMAL)
        }
        val badgeTextPaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = 7.6f
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
        }
        val footerPaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            color = textMutedColor
            textSize = 7.8f
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.NORMAL)
            textAlign = Paint.Align.RIGHT
        }
        val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.FILL }
        val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.STROKE }

        fun drawFooter(c: Canvas?, num: Int) {
            c ?: return
            c.drawText(
                "Catat Sehat | Pencatatan mandiri, bukan diagnosis medis | Hal $num/$totalPagesKnown",
                PAGE_W - MARGIN,
                PAGE_H - 22f,
                footerPaint
            )
        }

        fun startNewPage() {
            if (page != null && doc != null) {
                drawFooter(canvas, pageNum)
                doc.finishPage(page)
            }
            pageNum++
            if (doc != null) {
                page = doc.startPage(PdfDocument.PageInfo.Builder(PAGE_W, PAGE_H, pageNum).create())
                canvas = page!!.canvas
            }
            y = MARGIN
        }

        fun ensureSpace(needed: Float) {
            if (y + needed > BOTTOM_LIMIT) startNewPage()
        }

        fun buildLayout(text: String, paint: TextPaint, width: Int, center: Boolean = false): StaticLayout {
            val safeW = width.coerceAtLeast(16)
            return StaticLayout.Builder.obtain(text, 0, text.length, paint, safeW)
                .setAlignment(if (center) Layout.Alignment.ALIGN_CENTER else Layout.Alignment.ALIGN_NORMAL)
                .setIncludePad(false)
                .setLineSpacing(1.4f, 1.0f)
                .build()
        }

        fun drawSectionTitle(title: String) {
            ensureSpace(34f)
            y += 12f
            canvas?.drawText(title, MARGIN, y + 10f, sectionTitlePaint)
            y += 16f
        }

        fun drawStyledTable(
            headers: List<String>,
            weights: List<Float>,
            rows: List<List<PdfCell>>
        ) {
            val totalWeight = weights.sum()
            val colWidths = weights.map { (it / totalWeight) * CONTENT_W }
            val padH = 5.5f
            val padV = 4.5f

            val headerLayouts = headers.mapIndexed { idx, h ->
                buildLayout(h, tableHeaderTextPaint, (colWidths[idx] - padH * 2f).toInt())
            }
            val headerH = (headerLayouts.maxOfOrNull { it.height } ?: 10) + padV * 2f

            fun drawHeaderRow() {
                val c = canvas
                if (c != null) {
                    fillPaint.color = primaryColor
                    c.drawRect(MARGIN, y, MARGIN + CONTENT_W, y + headerH, fillPaint)
                    strokePaint.color = borderColor
                    strokePaint.strokeWidth = 0.55f
                    var x = MARGIN
                    headers.forEachIndexed { idx, _ ->
                        val w = colWidths[idx]
                        val lay = headerLayouts[idx]
                        c.save()
                        c.translate(x + padH, y + (headerH - lay.height) / 2f)
                        lay.draw(c)
                        c.restore()
                        c.drawRect(x, y, x + w, y + headerH, strokePaint)
                        x += w
                    }
                }
                y += headerH
            }

            ensureSpace(headerH + 22f)
            drawHeaderRow()

            rows.forEachIndexed { rowIdx, rowCells ->
                val mainLayouts = arrayOfNulls<StaticLayout>(rowCells.size)
                val subLayouts = arrayOfNulls<StaticLayout>(rowCells.size)
                var rowH = 18f

                rowCells.forEachIndexed { colIdx, cell ->
                    val innerW = (colWidths[colIdx] - padH * 2f).toInt().coerceAtLeast(16)
                    if (cell.statusBadge != null) {
                        val bLay = buildLayout(cell.statusBadge.label, badgeTextPaint, (innerW - 10).coerceAtLeast(16), center = true)
                        mainLayouts[colIdx] = bLay
                        rowH = max(rowH, bLay.height + 13f)
                    } else {
                        val mLay = buildLayout(cell.text, cellTextPaint, innerW, center = cell.centerAlign)
                        mainLayouts[colIdx] = mLay
                        var h = mLay.height + padV * 2f
                        if (!cell.subtext.isNullOrBlank()) {
                            val sLay = buildLayout(cell.subtext, cellSubPaint, innerW, center = cell.centerAlign)
                            subLayouts[colIdx] = sLay
                            h += sLay.height + 2f
                        }
                        rowH = max(rowH, h)
                    }
                }

                if (y + rowH > BOTTOM_LIMIT) {
                    startNewPage()
                    drawHeaderRow()
                }

                val c = canvas
                if (c != null) {
                    if (rowIdx % 2 == 1) {
                        fillPaint.color = oddRowBgColor
                        c.drawRect(MARGIN, y, MARGIN + CONTENT_W, y + rowH, fillPaint)
                    }
                    strokePaint.color = borderColor
                    strokePaint.strokeWidth = 0.55f
                    var x = MARGIN
                    rowCells.forEachIndexed { colIdx, cell ->
                        val w = colWidths[colIdx]
                        if (cell.statusBadge != null) {
                            val (fg, bg) = statusPalette(cell.statusBadge.level)
                            val bLay = mainLayouts[colIdx]!!
                            val maxLineW = (0 until bLay.lineCount).maxOfOrNull { bLay.getLineWidth(it) } ?: 20f
                            val pillW = (maxLineW + 11f).coerceAtMost(w - 6f)
                            val pillH = bLay.height + 6f
                            val left = x + (w - pillW) / 2f
                            val top = y + (rowH - pillH) / 2f
                            val rect = RectF(left, top, left + pillW, top + pillH)
                            fillPaint.color = bg
                            c.drawRoundRect(rect, 4f, 4f, fillPaint)
                            val bStroke = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                                style = Paint.Style.STROKE
                                color = fg
                                strokeWidth = 0.5f
                            }
                            c.drawRoundRect(rect, 4f, 4f, bStroke)
                            val bPaint = TextPaint(badgeTextPaint).apply { color = fg }
                            val coloredLay = buildLayout(cell.statusBadge.label, bPaint, (pillW - 6f).toInt().coerceAtLeast(16), center = true)
                            c.save()
                            c.translate(left + 3f, top + (pillH - coloredLay.height) / 2f)
                            coloredLay.draw(c)
                            c.restore()
                        } else {
                            val mLay = mainLayouts[colIdx]!!
                            val sLay = subLayouts[colIdx]
                            val contentH = mLay.height + (if (sLay != null) sLay.height + 2f else 0f)
                            var ty = y + (rowH - contentH) / 2f
                            c.save()
                            c.translate(x + padH, ty)
                            mLay.draw(c)
                            c.restore()
                            if (sLay != null) {
                                ty += mLay.height + 2f
                                c.save()
                                c.translate(x + padH, ty)
                                sLay.draw(c)
                                c.restore()
                            }
                        }
                        c.drawRect(x, y, x + w, y + rowH, strokePaint)
                        x += w
                    }
                }
                y += rowH
            }
        }

        fun drawMiniChartCard(
            left: Float,
            top: Float,
            width: Float,
            height: Float,
            title: String,
            primaryVals: List<Double>,
            secondaryVals: List<Double>?,
            primaryCol: Int,
            secondaryCol: Int?
        ) {
            val c = canvas ?: return
            val rect = RectF(left, top, left + width, top + height)
            fillPaint.color = oddRowBgColor
            c.drawRoundRect(rect, 5f, 5f, fillPaint)
            strokePaint.color = borderColor
            strokePaint.strokeWidth = 0.7f
            c.drawRoundRect(rect, 5f, 5f, strokePaint)

            val allVals = buildList {
                addAll(primaryVals)
                if (secondaryVals != null) addAll(secondaryVals)
            }
            val minVal = allVals.minOrNull() ?: 0.0
            val maxVal = allVals.maxOrNull() ?: 100.0
            val span = if (abs(maxVal - minVal) < 1.0) 10.0 else (maxVal - minVal) * 1.15
            val baseMin = minVal - span * 0.08

            val chartTitlePaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
                color = textDarkColor
                textSize = 8.2f
                typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
            }
            val rangePaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
                color = textMutedColor
                textSize = 7.4f
                textAlign = Paint.Align.RIGHT
            }
            c.drawText(title, left + 8f, top + 14f, chartTitlePaint)
            c.drawText("${minVal.roundToInt()} - ${maxVal.roundToInt()}", left + width - 8f, top + 14f, rangePaint)

            val plotLeft = left + 10f
            val plotTop = top + 22f
            val plotW = width - 20f
            val plotH = height - 30f

            // Light gridlines
            val gridPaint = Paint().apply {
                color = borderColor
                strokeWidth = 0.45f
            }
            for (g in 0..2) {
                val gy = plotTop + (g / 2f) * plotH
                c.drawLine(plotLeft, gy, plotLeft + plotW, gy, gridPaint)
            }

            fun drawSeries(vals: List<Double>, col: Int) {
                if (vals.size < 2) return
                val lineP = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = col
                    strokeWidth = 1.4f
                    style = Paint.Style.STROKE
                    strokeCap = Paint.Cap.ROUND
                    strokeJoin = Paint.Join.ROUND
                }
                val dotP = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                    color = col
                    style = Paint.Style.FILL
                }
                val path = Path()
                val stepX = plotW / (vals.size - 1).toFloat()
                vals.forEachIndexed { i, v ->
                    val px = plotLeft + i * stepX
                    val norm = ((v - baseMin) / span).coerceIn(0.05, 0.95).toFloat()
                    val py = plotTop + plotH - norm * plotH
                    if (i == 0) path.moveTo(px, py) else path.lineTo(px, py)
                    c.drawCircle(px, py, 1.8f, dotP)
                }
                c.drawPath(path, lineP)
            }

            drawSeries(primaryVals, primaryCol)
            if (secondaryVals != null && secondaryCol != null) {
                drawSeries(secondaryVals, secondaryCol)
            }
        }

        // Start Page 1
        startNewPage()

        // 2-column header
        canvas?.let { c ->
            c.drawText("RINGKASAN CATATAN KESEHATAN", MARGIN, y + 13f, titlePaint)
            c.drawText("Nama: ${profile.name}  |  Jenis Kelamin: ${profile.gender.label}", MARGIN, y + 27f, headerMetaReg)

            val rightBold = TextPaint(headerMetaBold).apply { textAlign = Paint.Align.RIGHT }
            val rightMuted = TextPaint(headerMetaMuted).apply { textAlign = Paint.Align.RIGHT }
            c.drawText("Periode: ${period.label}", PAGE_W - MARGIN, y + 11f, rightBold)
            c.drawText("Dicetak: $printedAt", PAGE_W - MARGIN, y + 24f, rightMuted)

            val divPaint = Paint().apply {
                color = primaryColor
                strokeWidth = 1.1f
            }
            c.drawLine(MARGIN, y + 34f, PAGE_W - MARGIN, y + 34f, divPaint)
        }
        y += 38f

        // 1. Ringkasan Nilai Terakhir
        drawSectionTitle("1. Ringkasan Nilai Terakhir")
        drawStyledTable(
            headers = listOf("Parameter", "Nilai Terakhir", "Status", "Tanggal"),
            weights = listOf(2.1f, 3.0f, 1.6f, 1.4f),
            rows = summaryRows
        )

        // 2. Jadwal Obat Aktif
        if (meds.isNotEmpty()) {
            drawSectionTitle("2. Jadwal Obat Aktif")
            drawStyledTable(
                headers = listOf("Nama Obat", "Dosis & Aturan", "Jam Minum", "Stok / Catatan"),
                weights = listOf(2.2f, 2.2f, 1.6f, 2.2f),
                rows = meds.map { m ->
                    val stockStr = m.stockCount?.let { "Sisa $it ${m.form.lowercase()}" }
                    val noteStr = m.notes?.trim()?.takeIf { it.isNotEmpty() }
                    val combined = listOfNotNull(stockStr, noteStr).joinToString(" | ").ifEmpty { "-" }
                    listOf(
                        PdfCell(m.name),
                        PdfCell("${m.dosage} (${m.form}) | ${m.rule}"),
                        PdfCell(m.times.joinToString(", ")),
                        PdfCell(combined)
                    )
                }
            )
        }

        val isCustom = period.isCustomRange

        // Riwayat Tekanan Darah
        if (bp.isNotEmpty()) {
            drawSectionTitle("Riwayat Tekanan Darah (${profile.bpStandard.label})")
            drawStyledTable(
                headers = listOf("Tanggal", "Sistolik/Diastolik", "Nadi", "Status", "Alasan / Rentang Nilai"),
                weights = listOf(1.8f, 1.6f, 1.0f, 1.5f, 3.0f),
                rows = (if (isCustom) bp else bp.take(20)).map { r ->
                    val st = HealthClassifier.classifyBloodPressure(r.systolic, r.diastolic, profile.bpStandard)
                    listOf(
                        PdfCell(dateFmt.format(Date(r.recordedAtMs))),
                        PdfCell("${r.systolic}/${r.diastolic} mmHg"),
                        PdfCell(r.heartRate?.let { "$it bpm" } ?: "-"),
                        PdfCell(statusBadge = st, centerAlign = true),
                        reasonCell(st, r.notes)
                    )
                }
            )
        }

        // Riwayat Gula Darah
        if (bs.isNotEmpty()) {
            drawSectionTitle("Riwayat Gula Darah (${profile.bloodSugarStandard.label})")
            drawStyledTable(
                headers = listOf("Tanggal", "Jenis", "Nilai", "Status", "Alasan / Rentang Nilai"),
                weights = listOf(1.8f, 1.2f, 1.3f, 1.5f, 3.1f),
                rows = (if (isCustom) bs else bs.take(18)).map { r ->
                    val st = HealthClassifier.classifyBloodSugar(r.valueMgDl, r.type, profile.bloodSugarStandard)
                    listOf(
                        PdfCell(dateFmt.format(Date(r.recordedAtMs))),
                        PdfCell(r.type.label),
                        PdfCell("${r.valueMgDl.roundToInt()} mg/dL"),
                        PdfCell(statusBadge = st, centerAlign = true),
                        reasonCell(st, r.notes)
                    )
                }
            )
        }

        // Riwayat IMT
        if (bmi.isNotEmpty()) {
            drawSectionTitle("Riwayat IMT (${profile.bmiStandard.label})")
            drawStyledTable(
                headers = listOf("Tanggal", "Berat / Tinggi", "IMT", "Status", "Alasan / Rentang Nilai"),
                weights = listOf(1.6f, 1.7f, 1.2f, 1.3f, 3.1f),
                rows = (if (isCustom) bmi else bmi.take(12)).map { r ->
                    val st = HealthClassifier.classifyBmi(r.bmi, profile.bmiStandard)
                    listOf(
                        PdfCell(shortFmt.format(Date(r.recordedAtMs))),
                        PdfCell("${String.format(Locale.US, "%.1f", r.weightKg)} kg / ${r.heightCm.roundToInt()} cm"),
                        PdfCell("${String.format(Locale.US, "%.1f", r.bmi)} kg/m²"),
                        PdfCell(statusBadge = st, centerAlign = true),
                        reasonCell(st, r.notes)
                    )
                }
            )
        }

        // Riwayat Kolesterol & Lipid
        if (chol.isNotEmpty()) {
            drawSectionTitle("Riwayat Kolesterol & Profil Lipid (${profile.cholesterolStandard.label})")
            drawStyledTable(
                headers = listOf("Tanggal", "Total / LDL / HDL / TG", "Status", "Alasan / Rentang Nilai"),
                weights = listOf(1.4f, 2.6f, 1.4f, 3.4f),
                rows = (if (isCustom) chol else chol.take(12)).map { r ->
                    val st = HealthClassifier.classifyLipidProfile(r, profile.gender, profile.cholesterolStandard)
                    val parts = buildList {
                        add("Total ${r.totalMgDl.roundToInt()}")
                        r.ldlMgDl?.let { add("LDL ${it.roundToInt()}") }
                        r.hdlMgDl?.let { add("HDL ${it.roundToInt()}") }
                        r.triglyceridesMgDl?.let { add("TG ${it.roundToInt()}") }
                    }
                    listOf(
                        PdfCell(shortFmt.format(Date(r.recordedAtMs))),
                        PdfCell("${parts.joinToString(" | ")} mg/dL"),
                        PdfCell(statusBadge = st, centerAlign = true),
                        reasonCell(st, r.notes)
                    )
                }
            )
        }

        // Riwayat Lab Lainnya (Asam Urat, Hati & Ginjal)
        if (uric.isNotEmpty() || liver.isNotEmpty() || kidney.isNotEmpty()) {
            drawSectionTitle("Riwayat Lab Lainnya (Asam Urat, Hati & Ginjal)")
            val otherRows = buildList {
                (if (isCustom) uric else uric.take(8)).forEach { r ->
                    val st = HealthClassifier.classifyUricAcid(r.valueMgDl, profile.gender, profile.uricAcidStandard)
                    add(listOf(
                        PdfCell(shortFmt.format(Date(r.recordedAtMs))),
                        PdfCell("Asam Urat"),
                        PdfCell("${String.format(Locale.US, "%.1f", r.valueMgDl)} mg/dL"),
                        PdfCell(statusBadge = st, centerAlign = true),
                        reasonCell(st, r.notes)
                    ))
                }
                (if (isCustom) liver else liver.take(8)).forEach { r ->
                    val st = HealthClassifier.classifyLiver(r.sgot, r.sgpt, profile.gender, profile.liverStandard)
                    add(listOf(
                        PdfCell(shortFmt.format(Date(r.recordedAtMs))),
                        PdfCell("SGOT / SGPT"),
                        PdfCell("${r.sgot?.roundToInt() ?: "-"} / ${r.sgpt?.roundToInt() ?: "-"} U/L"),
                        PdfCell(statusBadge = st, centerAlign = true),
                        reasonCell(st, r.notes)
                    ))
                }
                (if (isCustom) kidney else kidney.take(8)).forEach { r ->
                    val st = HealthClassifier.classifyKidney(r.ureum, r.creatinine, profile.gender, profile.kidneyStandard)
                    add(listOf(
                        PdfCell(shortFmt.format(Date(r.recordedAtMs))),
                        PdfCell("Ureum / Kreatinin"),
                        PdfCell("${r.ureum?.roundToInt() ?: "-"} / ${r.creatinine?.let { String.format(Locale.US, "%.2f", it) } ?: "-"} mg/dL"),
                        PdfCell(statusBadge = st, centerAlign = true),
                        reasonCell(st, r.notes)
                    ))
                }
            }
            drawStyledTable(
                headers = listOf("Tanggal", "Pemeriksaan", "Hasil", "Status", "Alasan / Rentang Nilai"),
                weights = listOf(1.4f, 1.5f, 1.6f, 1.4f, 3.0f),
                rows = otherRows
            )
        }

        // Grafik Tren Ringkas
        if (bp.size >= 2 || bs.size >= 2) {
            val chartH = 84f
            ensureSpace(34f + chartH)
            drawSectionTitle("Grafik Tren Ringkas")
            val both = bp.size >= 2 && bs.size >= 2
            val gap = 10f
            val cardW = if (both) (CONTENT_W - gap) / 2f else CONTENT_W
            var curX = MARGIN
            if (bp.size >= 2) {
                val ordered = bp.reversed()
                drawMiniChartCard(
                    left = curX,
                    top = y,
                    width = cardW,
                    height = chartH,
                    title = "Tekanan Darah (mmHg)",
                    primaryVals = ordered.map { it.systolic.toDouble() },
                    secondaryVals = ordered.map { it.diastolic.toDouble() },
                    primaryCol = primaryColor,
                    secondaryCol = Color.parseColor("#00897B")
                )
                curX += cardW + gap
            }
            if (bs.size >= 2) {
                val ordered = bs.reversed()
                drawMiniChartCard(
                    left = curX,
                    top = y,
                    width = cardW,
                    height = chartH,
                    title = "Gula Darah (mg/dL)",
                    primaryVals = ordered.map { it.valueMgDl },
                    secondaryVals = null,
                    primaryCol = Color.parseColor("#D84315"),
                    secondaryCol = null
                )
            }
            y += chartH + 4f
        }

        // Kepatuhan Obat & Obat Insidental
        if (trendSummary.medAdherencePercent != null || prnLogs.isNotEmpty()) {
            drawSectionTitle("Kepatuhan Obat & Obat Insidental")
            trendSummary.medAdherencePercent?.let { pct ->
                val bannerH = 26f
                ensureSpace(bannerH + 6f)
                canvas?.let { c ->
                    val rect = RectF(MARGIN, y, MARGIN + CONTENT_W, y + bannerH)
                    fillPaint.color = oddRowBgColor
                    c.drawRoundRect(rect, 5f, 5f, fillPaint)
                    strokePaint.color = borderColor
                    strokePaint.strokeWidth = 0.65f
                    c.drawRoundRect(rect, 5f, 5f, strokePaint)
                    val bPaint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
                        color = textDarkColor
                        textSize = 8.6f
                        typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
                    }
                    c.drawText(
                        "Kepatuhan obat rutin: ${pct.roundToInt()}% (${trendSummary.routineTakenCount}/${trendSummary.routineExpectedCount} dosis tercatat).",
                        MARGIN + 8f,
                        y + 16f,
                        bPaint
                    )
                }
                y += bannerH + 8f
            }
            if (prnLogs.isNotEmpty()) {
                drawStyledTable(
                    headers = listOf("Tanggal", "Obat Insidental", "Dosis", "Alasan / Keluhan"),
                    weights = listOf(1.6f, 2.0f, 1.2f, 2.8f),
                    rows = (if (isCustom) prnLogs else prnLogs.take(15)).map { prn ->
                        listOf(
                            PdfCell(dateFmt.format(Date(prn.takenAtMs))),
                            PdfCell(prn.medicationName),
                            PdfCell("${prn.dosage} (${prn.form})"),
                            PdfCell(prn.reason.ifBlank { "-" }, subtext = prn.notes?.takeIf { it.isNotBlank() })
                        )
                    }
                )
            }
        }

        // Metrik Opsional Tambahan
        if (hba1c.isNotEmpty() || spo2Temp.isNotEmpty() || sleep.isNotEmpty() || waist.isNotEmpty()) {
            drawSectionTitle("Metrik Opsional Tambahan")
            val optRows = buildList {
                (if (isCustom) hba1c else hba1c.take(8)).forEach { r ->
                    val st = HealthClassifier.classifyHba1c(r.valuePercent)
                    add(listOf(
                        PdfCell(shortFmt.format(Date(r.recordedAtMs))),
                        PdfCell("HbA1c"),
                        PdfCell("${String.format(Locale.US, "%.1f", r.valuePercent)} %"),
                        PdfCell(statusBadge = st, centerAlign = true),
                        reasonCell(st, r.notes)
                    ))
                }
                (if (isCustom) spo2Temp else spo2Temp.take(8)).forEach { r ->
                    val st = HealthClassifier.classifySpo2Temp(r.spo2Percent, r.tempCelsius)
                    val parts = listOfNotNull(
                        r.spo2Percent?.let { "${it.roundToInt()}%" },
                        r.tempCelsius?.let { "${String.format(Locale.US, "%.1f", it)} °C" }
                    )
                    add(listOf(
                        PdfCell(shortFmt.format(Date(r.recordedAtMs))),
                        PdfCell("SpO2 / Suhu"),
                        PdfCell(parts.joinToString(" / ")),
                        PdfCell(statusBadge = st, centerAlign = true),
                        reasonCell(st, r.notes)
                    ))
                }
                (if (isCustom) sleep else sleep.take(8)).forEach { r ->
                    val st = HealthClassifier.classifySleep(r.durationMinutes)
                    add(listOf(
                        PdfCell(shortFmt.format(Date(r.recordedAtMs))),
                        PdfCell("Durasi Tidur"),
                        PdfCell(r.formattedDuration),
                        PdfCell(statusBadge = st, centerAlign = true),
                        reasonCell(st, r.notes)
                    ))
                }
                (if (isCustom) waist else waist.take(8)).forEach { r ->
                    val st = HealthClassifier.classifyWaist(r.circumferenceCm, profile.gender)
                    add(listOf(
                        PdfCell(shortFmt.format(Date(r.recordedAtMs))),
                        PdfCell("Lingkar Perut"),
                        PdfCell("${String.format(Locale.US, "%.1f", r.circumferenceCm)} cm"),
                        PdfCell(statusBadge = st, centerAlign = true),
                        reasonCell(st, r.notes)
                    ))
                }
            }
            drawStyledTable(
                headers = listOf("Tanggal", "Metrik", "Hasil", "Status", "Keterangan"),
                weights = listOf(1.4f, 1.5f, 1.6f, 1.4f, 3.0f),
                rows = optRows
            )
        }

        if (doc != null && page != null) {
            drawFooter(canvas, pageNum)
            doc.finishPage(page)
            val out = ByteArrayOutputStream()
            doc.writeTo(out)
            doc.close()
            return pageNum to out.toByteArray()
        }
        return pageNum to ByteArray(0)
    }
}
