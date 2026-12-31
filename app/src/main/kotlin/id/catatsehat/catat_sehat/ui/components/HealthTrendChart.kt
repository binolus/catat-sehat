package id.catatsehat.catat_sehat.ui.components

import androidx.compose.animation.AnimatedContent
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.animateDpAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.ChevronLeft
import androidx.compose.material.icons.rounded.ChevronRight
import androidx.compose.material.icons.rounded.ShowChart
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import id.catatsehat.catat_sehat.models.ChartRange
import id.catatsehat.catat_sehat.ui.theme.LocalOuraPalette
import id.catatsehat.catat_sehat.ui.theme.LocalReduceMotion
import java.text.SimpleDateFormat
import java.time.Instant
import java.time.ZoneId
import java.util.Date
import java.util.Locale
import kotlin.math.abs
import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

data class ChartPoint(
    val dateMs: Long,
    val primaryValue: Double,
    val secondaryValue: Double? = null,
    val tooltipText: String,
    val sampleCount: Int = 1,
    val isMonthlyAggregate: Boolean = false
)

/**
 * Interactive Oura-styled trend chart adapting:
 * - Open UI 1057392718 (Gentler Streak): drag/tap scrub + vertical dashed cursor + haptics + steppers
 * - Open UI 1912069618 (Dropset): sliding pill segmented timeframe control
 */
@Composable
fun HealthTrendChart(
    allPoints: List<ChartPoint>,
    range: ChartRange,
    onRangeChanged: (ChartRange) -> Unit,
    normalMin: Double? = null,
    normalMax: Double? = null,
    minYFloor: Double,
    maxYCeil: Double,
    primaryLabel: String,
    secondaryLabel: String? = null,
    primaryColorOverride: Color? = null,
    unit: String = "",
    decimals: Int = 0
) {
    val p = LocalOuraPalette.current
    val reduce = LocalReduceMotion.current
    val haptic = LocalHapticFeedback.current

    val points = remember(allPoints, range) {
        aggregatePoints(allPoints, range, primaryLabel, secondaryLabel, unit, decimals)
    }
    var selectedIndex by remember(range, points.size) {
        mutableStateOf(if (points.isEmpty()) -1 else points.lastIndex)
    }
    val activeIdx = if (points.isEmpty()) -1 else selectedIndex.coerceIn(0, points.lastIndex)

    val primaryCol = primaryColorOverride ?: p.chartPrimary
    val secondaryCol = p.chartSecondary

    Column(modifier = Modifier.fillMaxWidth()) {
        if (secondaryLabel != null) {
            Row(
                modifier = Modifier.fillMaxWidth().padding(bottom = 8.dp),
                horizontalArrangement = Arrangement.End,
                verticalAlignment = Alignment.CenterVertically
            ) {
                LegendDot(primaryCol, primaryLabel)
                Spacer(Modifier.width(14.dp))
                LegendDot(secondaryCol, secondaryLabel)
            }
        }

        // Gentler Streak floating readout pill with accessible prev/next steppers
        if (activeIdx >= 0) {
            val pt = points[activeIdx]
            val dateFmt = remember(pt.isMonthlyAggregate, pt.sampleCount) {
                when {
                    pt.sampleCount > 1 && pt.isMonthlyAggregate -> SimpleDateFormat("MMM yyyy", Locale("id", "ID"))
                    pt.sampleCount > 1 -> SimpleDateFormat("d MMM yyyy", Locale("id", "ID"))
                    else -> SimpleDateFormat("d MMM, HH:mm", Locale("id", "ID"))
                }
            }
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(bottom = 10.dp)
                    .clip(RoundedCornerShape(14.dp))
                    .background(p.surfaceAlt)
                    .border(p.borderWidth, p.border, RoundedCornerShape(14.dp))
                    .padding(horizontal = 6.dp, vertical = 4.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                if (points.size > 1) {
                    IconButton(
                        onClick = {
                            if (activeIdx > 0) {
                                haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                                selectedIndex = activeIdx - 1
                            }
                        },
                        enabled = activeIdx > 0,
                        modifier = Modifier.size(32.dp)
                    ) {
                        Icon(
                            Icons.Rounded.ChevronLeft,
                            contentDescription = "Titik sebelumnya",
                            tint = if (activeIdx > 0) p.stone else p.textMuted.copy(alpha = 0.35f)
                        )
                    }
                }
                AnimatedContent(
                    targetState = pt,
                    modifier = Modifier.weight(1f).padding(horizontal = 4.dp, vertical = 2.dp),
                    label = "chartReadout"
                ) { current ->
                    Column(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalAlignment = Alignment.CenterHorizontally
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.Center
                        ) {
                            Box(Modifier.size(8.dp).clip(CircleShape).background(primaryCol))
                            Spacer(Modifier.width(7.dp))
                            Text(
                                current.tooltipText,
                                fontSize = 12.5.sp,
                                lineHeight = 16.sp,
                                fontWeight = FontWeight.Bold,
                                color = p.textPrimary,
                                textAlign = TextAlign.Center
                            )
                        }
                        Spacer(Modifier.height(2.dp))
                        Text(
                            dateFmt.format(Date(current.dateMs)),
                            fontSize = 11.sp,
                            color = p.textSecondary,
                            textAlign = TextAlign.Center
                        )
                    }
                }
                if (points.size > 1) {
                    IconButton(
                        onClick = {
                            if (activeIdx < points.lastIndex) {
                                haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                                selectedIndex = activeIdx + 1
                            }
                        },
                        enabled = activeIdx < points.lastIndex,
                        modifier = Modifier.size(32.dp)
                    ) {
                        Icon(
                            Icons.Rounded.ChevronRight,
                            contentDescription = "Titik berikutnya",
                            tint = if (activeIdx < points.lastIndex) p.stone else p.textMuted.copy(alpha = 0.35f)
                        )
                    }
                }
            }
        }

        // Plot Canvas
        Box(modifier = Modifier.fillMaxWidth().height(205.dp)) {
            if (points.isEmpty()) {
                Column(
                    modifier = Modifier.align(Alignment.Center),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Icon(Icons.Rounded.ShowChart, contentDescription = null, tint = p.textMuted.copy(alpha = 0.6f), modifier = Modifier.size(34.dp))
                    Spacer(Modifier.height(6.dp))
                    Text(
                        "Belum ada data pada rentang ${range.label.lowercase()}",
                        fontSize = 13.sp,
                        color = p.textSecondary
                    )
                }
            } else {
                var dataMin = minYFloor
                var dataMax = maxYCeil
                for (pt in points) {
                    dataMin = min(dataMin, pt.primaryValue)
                    dataMax = max(dataMax, pt.primaryValue)
                    pt.secondaryValue?.let {
                        dataMin = min(dataMin, it)
                        dataMax = max(dataMax, it)
                    }
                }
                if (normalMax != null) dataMax = max(dataMax, normalMax * 1.12)
                val smallScale = dataMax <= 10.0
                val minY = if (smallScale) max(0.0, floor(dataMin * 8.5) / 10.0) else max(0.0, floor(dataMin * 0.9))
                val maxY = if (smallScale) max(minY + 1.0, ceil(dataMax * 11.5) / 10.0) else max(minY + 10.0, ceil(dataMax * 1.1))

                fun selectNearest(xPx: Float, totalW: Float) {
                    val leftPad = 24f
                    val rightPad = 24f
                    val plotW = max(1f, totalW - leftPad - rightPad)
                    var best = 0
                    var bestDist = Float.MAX_VALUE
                    points.indices.forEach { i ->
                        val frac = if (points.size == 1) 0.5f else i.toFloat() / (points.size - 1)
                        val px = leftPad + frac * plotW
                        val d = abs(px - xPx)
                        if (d < bestDist) {
                            bestDist = d
                            best = i
                        }
                    }
                    if (best != selectedIndex) {
                        haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                        selectedIndex = best
                    }
                }

                Canvas(
                    modifier = Modifier
                        .fillMaxSize()
                        .pointerInput(points) {
                            detectTapGestures { offset -> selectNearest(offset.x, size.width.toFloat()) }
                        }
                        .pointerInput(points) {
                            detectHorizontalDragGestures { change, _ ->
                                selectNearest(change.position.x, size.width.toFloat())
                            }
                        }
                ) {
                    val leftPad = 14.dp.toPx()
                    val rightPad = 14.dp.toPx()
                    val topPad = 12.dp.toPx()
                    val bottomPad = 16.dp.toPx()
                    val plotW = max(1f, size.width - leftPad - rightPad)
                    val plotH = max(1f, size.height - topPad - bottomPad)

                    fun yFor(v: Double): Float {
                        val f = ((v - minY) / (maxY - minY)).coerceIn(0.0, 1.0).toFloat()
                        return topPad + plotH - f * plotH
                    }

                    fun xFor(i: Int): Float =
                        if (points.size == 1) leftPad + plotW * 0.5f
                        else leftPad + (i.toFloat() / (points.size - 1)) * plotW

                    if (normalMin != null && normalMax != null) {
                        val bt = yFor(normalMax)
                        val bb = yFor(normalMin)
                        drawRect(p.normalZone, Offset(leftPad, bt), Size(plotW, max(1f, bb - bt)))
                    }

                    for (i in 0..4) {
                        val y = topPad + plotH - (i / 4f) * plotH
                        drawLine(p.border, Offset(leftPad, y), Offset(leftPad + plotW, y), strokeWidth = 1.dp.toPx())
                    }

                    // Vertical dashed guide at active point
                    val selX = xFor(activeIdx)
                    drawLine(
                        color = p.stone.copy(alpha = 0.55f),
                        start = Offset(selX, topPad),
                        end = Offset(selX, topPad + plotH),
                        strokeWidth = 1.2.dp.toPx(),
                        pathEffect = PathEffect.dashPathEffect(floatArrayOf(10f, 8f))
                    )

                    fun drawSeries(getter: (ChartPoint) -> Double?, col: Color) {
                        val coords = points.mapIndexedNotNull { idx, pt ->
                            getter(pt)?.let { idx to Offset(xFor(idx), yFor(it)) }
                        }
                        if (coords.size > 1) {
                            val path = Path().apply {
                                moveTo(coords.first().second.x, coords.first().second.y)
                                for (k in 1 until coords.size) {
                                    val prev = coords[k - 1].second
                                    val curr = coords[k].second
                                    val midX = (prev.x + curr.x) / 2f
                                    cubicTo(midX, prev.y, midX, curr.y, curr.x, curr.y)
                                }
                            }
                            drawPath(path, col.copy(alpha = 0.72f), style = Stroke(width = 2.4.dp.toPx(), cap = StrokeCap.Round))
                        }
                        for ((idx, pos) in coords) {
                            val isSel = idx == activeIdx
                            if (isSel) drawCircle(col.copy(alpha = 0.22f), 9.dp.toPx(), pos)
                            drawCircle(col, (if (isSel) 5.2f else 3.8f).dp.toPx(), pos)
                            drawCircle(p.card, (if (isSel) 5.2f else 3.8f).dp.toPx(), pos, style = Stroke(1.5.dp.toPx()))
                        }
                    }

                    if (points.any { it.secondaryValue != null }) {
                        drawSeries({ it.secondaryValue }, secondaryCol)
                    }
                    drawSeries({ it.primaryValue }, primaryCol)
                }
            }
        }

        Spacer(Modifier.height(12.dp))

        // Dropset sliding pill segmented selector
        BoxWithConstraints(
            modifier = Modifier
                .fillMaxWidth()
                .height(44.dp)
                .clip(CircleShape)
                .background(p.segmentTrack)
                .padding(4.dp)
        ) {
            val count = ChartRange.entries.size
            val slotW = maxWidth / count
            val idx = ChartRange.entries.indexOf(range)
            val offsetX by animateDpAsState(
                targetValue = slotW * idx,
                animationSpec = tween(if (reduce) 0 else 220, easing = FastOutSlowInEasing),
                label = "rangePillOffset"
            )
            Box(
                modifier = Modifier
                    .offset(x = offsetX)
                    .width(slotW)
                    .fillMaxHeight()
                    .clip(CircleShape)
                    .background(p.card)
                    .then(if (p.isHighContrast) Modifier.border(1.2.dp, p.border, CircleShape) else Modifier)
            )
            Row(modifier = Modifier.fillMaxSize()) {
                ChartRange.entries.forEach { r ->
                    val sel = r == range
                    Box(
                        modifier = Modifier
                            .weight(1f)
                            .fillMaxHeight()
                            .clip(CircleShape)
                            .clickable {
                                if (!sel) {
                                    haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                                    onRangeChanged(r)
                                }
                            },
                        contentAlignment = Alignment.Center
                    ) {
                        Text(
                            r.label,
                            fontSize = 12.5.sp,
                            fontWeight = if (sel) FontWeight.Bold else FontWeight.Medium,
                            color = if (sel) p.textPrimary else p.textSecondary
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun LegendDot(color: Color, label: String) {
    val p = LocalOuraPalette.current
    Row(verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(9.dp).clip(CircleShape).background(color))
        Spacer(Modifier.width(5.dp))
        Text(label, fontSize = 12.sp, color = p.textSecondary)
    }
}

private fun aggregatePoints(
    allPoints: List<ChartPoint>,
    range: ChartRange,
    primaryLabel: String,
    secondaryLabel: String?,
    unit: String,
    decimals: Int
): List<ChartPoint> {
    val nowMs = System.currentTimeMillis()
    val cutoff = nowMs - range.days * 24L * 60L * 60L * 1000L
    val sorted = allPoints.filter { it.dateMs >= cutoff }.sortedBy { it.dateMs }
    if (range == ChartRange.DAY || sorted.isEmpty()) return sorted

    val zone = ZoneId.systemDefault()
    val isMonthly = range == ChartRange.YEAR
    val grouped = sorted.groupBy { pt ->
        val d = Instant.ofEpochMilli(pt.dateMs).atZone(zone).toLocalDate()
        if (isMonthly) "${d.year}-${d.monthValue}" else "${d.year}-${d.monthValue}-${d.dayOfMonth}"
    }

    fun fmt(v: Double): String = if (decimals <= 0) v.roundToInt().toString() else String.format(Locale.US, "%.${decimals}f", v)

    return grouped.values.map { list ->
        if (list.size == 1) {
            list.first()
        } else {
            val avgP = list.map { it.primaryValue }.average()
            val secs = list.mapNotNull { it.secondaryValue }
            val avgS = secs.takeIf { it.isNotEmpty() }?.average()
            val tip = when {
                avgS != null && unit == "mmHg" -> "${fmt(avgP)}/${fmt(avgS)} $unit · Rata-rata ${list.size}x"
                avgS != null && secondaryLabel != null -> "$primaryLabel ${fmt(avgP)} · $secondaryLabel ${fmt(avgS)} $unit (${list.size}x)"
                else -> "$primaryLabel ${fmt(avgP)} $unit · Rata-rata ${list.size}x".trim()
            }
            ChartPoint(
                dateMs = list.last().dateMs,
                primaryValue = avgP,
                secondaryValue = avgS,
                tooltipText = tip,
                sampleCount = list.size,
                isMonthlyAggregate = isMonthly
            )
        }
    }
}
