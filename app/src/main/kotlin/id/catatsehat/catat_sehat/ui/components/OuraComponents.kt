package id.catatsehat.catat_sehat.ui.components

import android.graphics.BitmapFactory
import androidx.compose.animation.animateColorAsState
import androidx.compose.animation.core.*
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.*
import androidx.compose.material.icons.rounded.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import id.catatsehat.catat_sehat.models.HealthStatusResult
import id.catatsehat.catat_sehat.ui.theme.LocalOuraPalette
import id.catatsehat.catat_sehat.ui.theme.LocalReduceMotion
import id.catatsehat.catat_sehat.ui.theme.OuraText
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

object Formatters {
    private val idLocale = Locale("id", "ID")
    fun shortDate(ms: Long): String = SimpleDateFormat("d MMM yyyy", idLocale).format(Date(ms))
    fun fullDate(ms: Long): String = SimpleDateFormat("EEEE, d MMMM yyyy", idLocale).format(Date(ms))
    fun monthYear(ms: Long): String = SimpleDateFormat("MMMM yyyy", idLocale).format(Date(ms))
    fun dateTime(ms: Long): String = SimpleDateFormat("d MMM yyyy · HH:mm", idLocale).format(Date(ms))
    fun timeOnly(ms: Long): String = SimpleDateFormat("HH:mm", idLocale).format(Date(ms))
}

@Composable
fun OuraCard(
    modifier: Modifier = Modifier,
    onClick: (() -> Unit)? = null,
    contentPadding: PaddingValues = PaddingValues(16.dp),
    content: @Composable ColumnScope.() -> Unit
) {
    val p = LocalOuraPalette.current
    val shape = RoundedCornerShape(20.dp)
    val baseMod = modifier
        .fillMaxWidth()
        .clip(shape)
        .background(p.card)
        .border(p.borderWidth, p.border, shape)
        .then(if (onClick != null) Modifier.clickable(onClick = onClick) else Modifier)
        .padding(contentPadding)
    Column(modifier = baseMod, content = content)
}

@Composable
fun OuraPrimaryButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    icon: ImageVector? = null
) {
    val p = LocalOuraPalette.current
    Button(
        onClick = onClick,
        enabled = enabled,
        modifier = modifier.heightIn(min = 48.dp),
        shape = CircleShape,
        colors = ButtonDefaults.buttonColors(
            containerColor = p.primary,
            contentColor = p.onPrimary
        ),
        contentPadding = PaddingValues(horizontal = if (icon != null) 12.dp else 16.dp, vertical = 10.dp)
    ) {
        if (icon != null) {
            Icon(icon, contentDescription = null, modifier = Modifier.size(17.dp))
            Spacer(Modifier.width(5.dp))
        }
        Text(
            text = text,
            fontWeight = FontWeight.SemiBold,
            fontSize = 13.5.sp,
            lineHeight = 16.sp,
            maxLines = 2,
            textAlign = TextAlign.Center
        )
    }
}

@Composable
fun OuraSecondaryButton(
    text: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    icon: ImageVector? = null,
    tint: Color? = null
) {
    val p = LocalOuraPalette.current
    val fg = tint ?: p.stone
    OutlinedButton(
        onClick = onClick,
        enabled = enabled,
        modifier = modifier.heightIn(min = 48.dp),
        shape = CircleShape,
        border = BorderStroke(p.borderWidth, tint?.copy(alpha = 0.5f) ?: p.border),
        colors = ButtonDefaults.outlinedButtonColors(
            containerColor = p.card,
            contentColor = fg
        ),
        contentPadding = PaddingValues(horizontal = if (icon != null) 10.dp else 14.dp, vertical = 10.dp)
    ) {
        if (icon != null) {
            Icon(icon, contentDescription = null, modifier = Modifier.size(17.dp))
            Spacer(Modifier.width(5.dp))
        }
        Text(
            text = text,
            fontWeight = FontWeight.SemiBold,
            fontSize = 13.5.sp,
            lineHeight = 16.sp,
            maxLines = 2,
            textAlign = TextAlign.Center
        )
    }
}

@Composable
fun ProfileAvatar(
    name: String,
    photoPath: String?,
    size: Dp = 48.dp,
    onClick: (() -> Unit)? = null
) {
    val p = LocalOuraPalette.current
    val bmp = remember(photoPath) {
        if (!photoPath.isNullOrBlank() && File(photoPath).exists()) {
            runCatching { BitmapFactory.decodeFile(photoPath)?.asImageBitmap() }.getOrNull()
        } else null
    }
    val initials = remember(name) {
        val parts = name.trim().split(Regex("\\s+")).filter { it.isNotEmpty() }
        when {
            parts.isEmpty() || name.trim().equals("pengguna", true) -> ""
            parts.size == 1 -> parts.first().take(1).uppercase()
            else -> "${parts.first().first()}${parts.last().first()}".uppercase()
        }
    }
    Box(
        modifier = Modifier
            .size(size)
            .clip(CircleShape)
            .background(p.surfaceAlt)
            .border(1.5.dp, p.border, CircleShape)
            .then(if (onClick != null) Modifier.clickable(onClick = onClick) else Modifier),
        contentAlignment = Alignment.Center
    ) {
        if (bmp != null) {
            Image(
                bitmap = bmp,
                contentDescription = "Foto profil $name",
                contentScale = ContentScale.Crop,
                modifier = Modifier.fillMaxSize()
            )
        } else if (initials.isNotEmpty()) {
            Text(
                initials,
                color = p.stone,
                fontWeight = FontWeight.Bold,
                fontSize = (size.value * 0.36f).sp
            )
        } else {
            Icon(
                Icons.Outlined.Person,
                contentDescription = null,
                tint = p.stone,
                modifier = Modifier.size(size * 0.52f)
            )
        }
    }
}

@Composable
fun StatusPill(
    status: HealthStatusResult,
    fontSize: TextUnit = 11.5.sp
) {
    val p = LocalOuraPalette.current
    val reduce = LocalReduceMotion.current
    val (targetFg, targetBg) = p.statusColors(status.level)
    val dur = if (reduce) 0 else 220
    val fg by animateColorAsState(targetFg, tween(dur), label = "pillFg")
    val bg by animateColorAsState(targetBg, tween(dur), label = "pillBg")

    Box(
        modifier = Modifier
            .clip(CircleShape)
            .background(bg)
            .border(
                if (p.isHighContrast) 1.2.dp else 1.dp,
                fg.copy(alpha = if (p.isHighContrast) 0.7f else 0.22f),
                CircleShape
            )
            .padding(horizontal = 11.dp, vertical = 4.dp)
    ) {
        Text(
            status.label,
            color = fg,
            fontSize = fontSize,
            lineHeight = 14.sp,
            fontWeight = FontWeight.Bold,
            maxLines = 2,
            textAlign = TextAlign.Center
        )
    }
}

@Composable
fun StatusBanner(
    prefixLabel: String,
    status: HealthStatusResult,
    onDetailTap: () -> Unit
) {
    val p = LocalOuraPalette.current
    val (fg, bg) = p.statusColors(status.level)
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(16.dp))
            .background(bg)
            .border(1.dp, fg.copy(alpha = if (p.isHighContrast) 0.65f else 0.22f), RoundedCornerShape(16.dp))
            .clickable(onClick = onDetailTap)
            .padding(horizontal = 14.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Column(modifier = Modifier.weight(1f)) {
            Text(prefixLabel, fontSize = 12.sp, color = fg.copy(alpha = 0.9f), fontWeight = FontWeight.Medium)
            Spacer(Modifier.height(2.dp))
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(status.label, fontSize = 16.sp, fontWeight = FontWeight.ExtraBold, color = fg)
                Text(
                    "Lihat Detail",
                    fontSize = 12.sp,
                    fontWeight = FontWeight.SemiBold,
                    color = p.stone,
                    textDecoration = TextDecoration.Underline
                )
            }
        }
        Icon(Icons.Outlined.Info, contentDescription = "Info status", tint = fg.copy(alpha = 0.65f), modifier = Modifier.size(24.dp))
    }
}

@Composable
fun StandardSelectorBar(
    label: String,
    value: String,
    onTap: () -> Unit
) {
    val p = LocalOuraPalette.current
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(16.dp))
            .background(p.card)
            .border(p.borderWidth, p.border, RoundedCornerShape(16.dp))
            .clickable(onClick = onTap)
            .padding(horizontal = 14.dp, vertical = 11.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Icon(Icons.Rounded.Tune, contentDescription = null, tint = p.stone, modifier = Modifier.size(18.dp))
        Spacer(Modifier.width(10.dp))
        Column(modifier = Modifier.weight(1f)) {
            Text(label, fontSize = 11.sp, color = p.textMuted, fontWeight = FontWeight.SemiBold)
            Text(value, fontSize = 13.sp, lineHeight = 17.sp, fontWeight = FontWeight.Bold, color = p.textPrimary, maxLines = 2)
        }
        Spacer(Modifier.width(8.dp))
        Text("Ganti", fontSize = 12.5.sp, fontWeight = FontWeight.Bold, color = p.stone)
        Icon(Icons.Rounded.KeyboardArrowDown, contentDescription = null, tint = p.stone, modifier = Modifier.size(18.dp))
    }
}

@Composable
fun StatusRangeBar(
    position: Float,
    zones: Int = 3, // 3 = green/orange/red, 4 = yellow/green/orange/red, -3 = yellow/green/red (uric acid)
    modifier: Modifier = Modifier
) {
    val p = LocalOuraPalette.current
    val reduce = LocalReduceMotion.current
    val animPos by animateFloatAsState(
        targetValue = position.coerceIn(0.03f, 0.97f),
        animationSpec = tween(if (reduce) 0 else 320, easing = FastOutSlowInEasing),
        label = "rangeCaret"
    )
    val colors = when (zones) {
        4 -> listOf(p.lowFg, p.normalBar, p.riskBar, p.highBar)
        -3 -> listOf(p.lowFg, p.normalBar, p.highBar)
        else -> listOf(p.normalBar, p.riskBar, p.highBar)
    }
    Canvas(modifier = modifier.fillMaxWidth().height(20.dp)) {
        val gap = 3.dp.toPx()
        val barH = 8.dp.toPx()
        val barTop = size.height - barH
        val segW = (size.width - gap * (colors.size - 1)) / colors.size
        colors.forEachIndexed { idx, col ->
            val left = idx * (segW + gap)
            drawRoundRect(
                color = col,
                topLeft = Offset(left, barTop),
                size = Size(segW, barH),
                cornerRadius = CornerRadius(4.dp.toPx(), 4.dp.toPx())
            )
        }
        val mx = animPos * size.width
        val cw = 9.dp.toPx()
        val ch = 6.dp.toPx()
        val cb = barTop - 3.dp.toPx()
        val path = Path().apply {
            moveTo(mx, cb)
            lineTo(mx - cw / 2f, cb - ch)
            lineTo(mx + cw / 2f, cb - ch)
            close()
        }
        drawPath(path, p.stone)
    }
}

@Composable
fun BmiGauge(
    position: Float,
    sizeDp: Dp = 116.dp
) {
    val p = LocalOuraPalette.current
    val reduce = LocalReduceMotion.current
    val animPos by animateFloatAsState(
        targetValue = position.coerceIn(0.02f, 0.98f),
        animationSpec = tween(if (reduce) 0 else 340, easing = FastOutSlowInEasing),
        label = "bmiNeedle"
    )
    Canvas(modifier = Modifier.size(width = sizeDp, height = sizeDp * 0.60f)) {
        val strokeW = size.width * 0.115f
        val radius = (size.width - strokeW) / 2f
        val center = Offset(size.width / 2f, size.height - strokeW * 0.55f)
        val topLeft = Offset(center.x - radius, center.y - radius)
        val arcSize = Size(radius * 2f, radius * 2f)
        val segColors = listOf(p.lowFg, p.normalBar, p.riskBar, p.highBar)
        val gapDeg = 3.5f
        val segSweep = (180f - gapDeg * (segColors.size - 1)) / segColors.size

        segColors.forEachIndexed { i, col ->
            drawArc(
                color = col,
                startAngle = 180f + i * (segSweep + gapDeg),
                sweepAngle = segSweep,
                useCenter = false,
                topLeft = topLeft,
                size = arcSize,
                style = Stroke(width = strokeW, cap = StrokeCap.Butt)
            )
        }

        val angleRad = PI + animPos * PI
        val tip = Offset(
            (center.x + radius * 0.78f * cos(angleRad)).toFloat(),
            (center.y + radius * 0.78f * sin(angleRad)).toFloat()
        )
        drawLine(p.textPrimary, center, tip, strokeWidth = 3.dp.toPx(), cap = StrokeCap.Round)
        drawCircle(p.stone, radius = 4.5.dp.toPx(), center = center)
    }
}

@Composable
fun WarmSkeletonBox(
    modifier: Modifier = Modifier,
    radius: Dp = 12.dp
) {
    val p = LocalOuraPalette.current
    val reduce = LocalReduceMotion.current
    val alpha = if (reduce) {
        0.75f
    } else {
        val transition = rememberInfiniteTransition(label = "warmSkeleton")
        transition.animateFloat(
            initialValue = 0.52f,
            targetValue = 1.0f,
            animationSpec = infiniteRepeatable(
                animation = tween(1050, easing = FastOutSlowInEasing),
                repeatMode = RepeatMode.Reverse
            ),
            label = "skeletonAlpha"
        ).value
    }
    Box(
        modifier = modifier
            .clip(RoundedCornerShape(radius))
            .background(p.surfaceAlt.copy(alpha = alpha))
    )
}

@Composable
fun DashboardSkeleton() {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .semantics { contentDescription = "Memuat ringkasan kesehatan Anda" }
            .padding(horizontal = 16.dp, vertical = 12.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            WarmSkeletonBox(Modifier.size(48.dp), radius = 24.dp)
            Spacer(Modifier.width(12.dp))
            Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                WarmSkeletonBox(Modifier.size(140.dp, 20.dp), radius = 8.dp)
                WarmSkeletonBox(Modifier.size(100.dp, 12.dp), radius = 6.dp)
            }
        }
        WarmSkeletonBox(Modifier.fillMaxWidth().height(64.dp), radius = 20.dp)
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            WarmSkeletonBox(Modifier.weight(1f).height(58.dp), radius = 16.dp)
            WarmSkeletonBox(Modifier.weight(1f).height(58.dp), radius = 16.dp)
            WarmSkeletonBox(Modifier.weight(1f).height(58.dp), radius = 16.dp)
        }
        WarmSkeletonBox(Modifier.size(180.dp, 22.dp), radius = 8.dp)
        repeat(2) {
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                WarmSkeletonBox(Modifier.weight(1f).height(190.dp), radius = 20.dp)
                WarmSkeletonBox(Modifier.weight(1f).height(190.dp), radius = 20.dp)
            }
        }
    }
}

@Composable
fun DetailScreenSkeleton() {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .semantics { contentDescription = "Memuat data pemeriksaan" }
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        WarmSkeletonBox(Modifier.fillMaxWidth().height(54.dp), radius = 16.dp)
        WarmSkeletonBox(Modifier.fillMaxWidth().height(150.dp), radius = 20.dp)
        WarmSkeletonBox(Modifier.fillMaxWidth().height(260.dp), radius = 20.dp)
    }
}

@Composable
fun EditorialEmptyState(
    title: String,
    subtitle: String,
    icon: ImageVector? = null,
    actionLabel: String? = null,
    onAction: (() -> Unit)? = null
) {
    val p = LocalOuraPalette.current
    OuraCard(
        modifier = Modifier.fillMaxWidth(),
        contentPadding = PaddingValues(horizontal = 22.dp, vertical = 28.dp)
    ) {
        Column(
            modifier = Modifier.fillMaxWidth(),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            if (icon != null) {
                Box(
                    modifier = Modifier
                        .size(48.dp)
                        .clip(CircleShape)
                        .background(p.surfaceAlt),
                    contentAlignment = Alignment.Center
                ) {
                    Icon(icon, contentDescription = null, tint = p.stone, modifier = Modifier.size(22.dp))
                }
                Spacer(Modifier.height(14.dp))
            }
            Text(title, style = OuraText.editorial(p.textPrimary, 20.sp), textAlign = TextAlign.Center)
            Spacer(Modifier.height(8.dp))
            Text(subtitle, fontSize = 13.5.sp, color = p.textSecondary, textAlign = TextAlign.Center, lineHeight = 20.sp)
            if (actionLabel != null && onAction != null) {
                Spacer(Modifier.height(18.dp))
                OuraPrimaryButton(text = actionLabel, onClick = onAction)
            }
        }
    }
}

@Composable
fun QuickNoteChips(
    notes: String,
    onNotesChange: (String) -> Unit,
    tags: List<String> = listOf("Puasa", "Setelah makan", "Istirahat 5 menit", "Habis olahraga", "Setelah minum obat", "Cek lab")
) {
    val p = LocalOuraPalette.current
    val tokens = notes.split(",").map { it.trim() }.filter { it.isNotEmpty() }
    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
        Text("Tag Konteks Cepat", fontSize = 12.sp, fontWeight = FontWeight.SemiBold, color = p.textSecondary)
        LazyRow(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
            items(tags) { tag ->
                val selected = tokens.any { it.equals(tag, ignoreCase = true) }
                Box(
                    modifier = Modifier
                        .clip(CircleShape)
                        .background(if (selected) p.stone else p.surfaceAlt)
                        .border(p.borderWidth, if (selected) p.stone else p.border, CircleShape)
                        .clickable {
                            val next = tokens.toMutableList()
                            val idx = next.indexOfFirst { it.equals(tag, ignoreCase = true) }
                            if (idx >= 0) next.removeAt(idx) else next.add(tag)
                            onNotesChange(next.joinToString(", "))
                        }
                        .padding(horizontal = 12.dp, vertical = 7.dp)
                ) {
                    Text(
                        if (selected) "✓ $tag" else "+ $tag",
                        fontSize = 12.sp,
                        fontWeight = if (selected) FontWeight.Bold else FontWeight.Medium,
                        color = if (selected) p.card else p.textPrimary
                    )
                }
            }
        }
    }
}

enum class HistoryFilter(val label: String) {
    ALL("Semua"),
    NORMAL("Normal"),
    ATTENTION("Perlu Perhatian")
}

@Composable
fun HistorySearchFilterBar(
    query: String,
    onQueryChange: (String) -> Unit,
    filter: HistoryFilter,
    onFilterChange: (HistoryFilter) -> Unit
) {
    val p = LocalOuraPalette.current
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        OutlinedTextField(
            value = query,
            onValueChange = onQueryChange,
            placeholder = { Text("Cari catatan, tanggal, atau status...", fontSize = 13.5.sp) },
            leadingIcon = { Icon(Icons.Rounded.Search, contentDescription = null, tint = p.textMuted) },
            trailingIcon = if (query.isNotEmpty()) {
                {
                    IconButton(onClick = { onQueryChange("") }) {
                        Icon(Icons.Rounded.Close, contentDescription = "Hapus pencarian", tint = p.textMuted)
                    }
                }
            } else null,
            singleLine = true,
            shape = RoundedCornerShape(12.dp),
            colors = OutlinedTextFieldDefaults.colors(
                focusedContainerColor = p.card,
                unfocusedContainerColor = p.card,
                focusedBorderColor = p.stone,
                unfocusedBorderColor = p.border
            ),
            modifier = Modifier.fillMaxWidth()
        )
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            HistoryFilter.entries.forEach { f ->
                val sel = f == filter
                Box(
                    modifier = Modifier
                        .clip(CircleShape)
                        .background(if (sel) p.stone else p.surfaceAlt)
                        .border(p.borderWidth, if (sel) p.stone else p.border, CircleShape)
                        .clickable { onFilterChange(f) }
                        .padding(horizontal = 13.dp, vertical = 7.dp)
                ) {
                    Text(
                        f.label,
                        fontSize = 12.sp,
                        fontWeight = if (sel) FontWeight.Bold else FontWeight.Medium,
                        color = if (sel) p.card else p.textSecondary
                    )
                }
            }
        }
    }
}


@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun OuraTimePickerDialog(
    initialHour: Int,
    initialMinute: Int,
    title: String = "Pilih Jam",
    onDismiss: () -> Unit,
    onConfirm: (hour: Int, minute: Int) -> Unit
) {
    val p = LocalOuraPalette.current
    val state = rememberTimePickerState(
        initialHour = initialHour.coerceIn(0, 23),
        initialMinute = initialMinute.coerceIn(0, 59),
        is24Hour = true
    )
    AlertDialog(
        onDismissRequest = onDismiss,
        containerColor = p.card,
        title = { Text(title, style = OuraText.editorial(p.textPrimary, 20.sp)) },
        text = {
            Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
                TimePicker(state = state)
            }
        },
        confirmButton = {
            OuraPrimaryButton(
                text = "Pilih",
                onClick = { onConfirm(state.hour, state.minute) }
            )
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text("Batal", color = p.stone) }
        }
    )
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun OuraDatePickerDialog(
    initialDateMs: Long,
    onDismiss: () -> Unit,
    onConfirm: (selectedDateMs: Long) -> Unit
) {
    val p = LocalOuraPalette.current
    val state = rememberDatePickerState(initialSelectedDateMillis = initialDateMs)
    DatePickerDialog(
        onDismissRequest = onDismiss,
        colors = DatePickerDefaults.colors(containerColor = p.card),
        confirmButton = {
            OuraPrimaryButton(
                text = "Pilih Tanggal",
                onClick = {
                    val picked = state.selectedDateMillis ?: initialDateMs
                    onConfirm(picked)
                }
            )
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text("Batal", color = p.stone) }
        }
    ) {
        DatePicker(state = state)
    }
}

@Composable
fun OuraDateTimeRow(
    timestampMs: Long,
    onTimestampChange: (Long) -> Unit,
    dateLabel: String = "Tanggal",
    timeLabel: String = "Waktu"
) {
    val p = LocalOuraPalette.current
    var showDate by remember { mutableStateOf(false) }
    var showTime by remember { mutableStateOf(false) }

    val cal = remember(timestampMs) {
        java.util.Calendar.getInstance().apply { timeInMillis = timestampMs }
    }

    Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.fillMaxWidth()) {
        Row(
            modifier = Modifier
                .weight(1.3f)
                .clip(RoundedCornerShape(12.dp))
                .background(p.surfaceAlt)
                .border(p.borderWidth, p.border, RoundedCornerShape(12.dp))
                .clickable { showDate = true }
                .padding(horizontal = 12.dp, vertical = 11.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Column(modifier = Modifier.weight(1f)) {
                Text(dateLabel, fontSize = 11.sp, color = p.textMuted)
                Text(Formatters.shortDate(timestampMs), fontSize = 13.5.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
            }
            Icon(Icons.Outlined.CalendarToday, contentDescription = null, tint = p.stone, modifier = Modifier.size(18.dp))
        }
        Row(
            modifier = Modifier
                .weight(1f)
                .clip(RoundedCornerShape(12.dp))
                .background(p.surfaceAlt)
                .border(p.borderWidth, p.border, RoundedCornerShape(12.dp))
                .clickable { showTime = true }
                .padding(horizontal = 12.dp, vertical = 11.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Column(modifier = Modifier.weight(1f)) {
                Text(timeLabel, fontSize = 11.sp, color = p.textMuted)
                Text(Formatters.timeOnly(timestampMs), style = OuraText.metricValue(p.textPrimary, 14.sp))
            }
            Icon(Icons.Outlined.AccessTime, contentDescription = null, tint = p.stone, modifier = Modifier.size(18.dp))
        }
    }

    if (showDate) {
        OuraDatePickerDialog(
            initialDateMs = timestampMs,
            onDismiss = { showDate = false },
            onConfirm = { pickedUtcMs ->
                val utcCal = java.util.Calendar.getInstance(java.util.TimeZone.getTimeZone("UTC")).apply {
                    timeInMillis = pickedUtcMs
                }
                val merged = java.util.Calendar.getInstance().apply {
                    timeInMillis = timestampMs
                    set(java.util.Calendar.YEAR, utcCal.get(java.util.Calendar.YEAR))
                    set(java.util.Calendar.MONTH, utcCal.get(java.util.Calendar.MONTH))
                    set(java.util.Calendar.DAY_OF_MONTH, utcCal.get(java.util.Calendar.DAY_OF_MONTH))
                }
                onTimestampChange(merged.timeInMillis)
                showDate = false
            }
        )
    }

    if (showTime) {
        OuraTimePickerDialog(
            initialHour = cal.get(java.util.Calendar.HOUR_OF_DAY),
            initialMinute = cal.get(java.util.Calendar.MINUTE),
            onDismiss = { showTime = false },
            onConfirm = { h, m ->
                val merged = java.util.Calendar.getInstance().apply {
                    timeInMillis = timestampMs
                    set(java.util.Calendar.HOUR_OF_DAY, h)
                    set(java.util.Calendar.MINUTE, m)
                }
                onTimestampChange(merged.timeInMillis)
                showTime = false
            }
        )
    }
}

/**
 * Keyboard-safe ModalBottomSheet for all form inputs:
 * - Always opens expanded (`skipPartiallyExpanded = true`) with status bar clearance
 * - Scrollable body (`weight(1f, fill = false)` + `verticalScroll`)
 * - Pinned bottom footer separated by a hairline divider with `imePadding()` + `navigationBarsPadding()`
 *   so Cancel/Save buttons never clip when the soft keyboard is visible.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun OuraFormBottomSheet(
    title: String,
    onDismissRequest: () -> Unit,
    footer: @Composable RowScope.() -> Unit,
    content: @Composable ColumnScope.() -> Unit
) {
    val p = LocalOuraPalette.current
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    ModalBottomSheet(
        onDismissRequest = onDismissRequest,
        sheetState = sheetState,
        containerColor = p.card,
        shape = RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp),
        modifier = Modifier.statusBarsPadding()
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .imePadding()
                .navigationBarsPadding()
        ) {
            Text(
                text = title,
                style = OuraText.editorial(p.textPrimary, 20.sp),
                modifier = Modifier.padding(horizontal = 20.dp, vertical = 4.dp)
            )
            Spacer(Modifier.height(6.dp))
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .weight(1f, fill = false)
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = 20.dp, vertical = 6.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp),
                content = content
            )
            Spacer(Modifier.height(6.dp))
            HorizontalDivider(color = p.border, thickness = p.borderWidth)
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp, vertical = 12.dp),
                horizontalArrangement = Arrangement.spacedBy(10.dp),
                content = footer
            )
        }
    }
}
