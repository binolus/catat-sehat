package id.catatsehat.catat_sehat.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.outlined.EventNote
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.outlined.*
import androidx.compose.material.icons.rounded.*
import androidx.compose.material3.*
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.material3.pulltorefresh.PullToRefreshDefaults
import androidx.compose.material3.pulltorefresh.rememberPullToRefreshState
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import id.catatsehat.catat_sehat.domain.HealthClassifier
import id.catatsehat.catat_sehat.models.*
import id.catatsehat.catat_sehat.ui.components.*
import id.catatsehat.catat_sehat.ui.theme.LocalOuraPalette
import id.catatsehat.catat_sehat.ui.theme.OuraText
import java.util.Locale
import kotlin.math.roundToInt

data class DashboardState(
    val loading: Boolean = true,
    val profile: UserProfile = UserProfile(),
    val familyProfiles: List<FamilyProfile> = emptyList(),
    val cardSettings: List<CardSetting> = emptyList(),
    val latestBmi: BmiRecord? = null,
    val latestBp: BloodPressureRecord? = null,
    val latestBs: BloodSugarRecord? = null,
    val latestChol: CholesterolRecord? = null,
    val latestUric: UricAcidRecord? = null,
    val latestLiver: LiverRecord? = null,
    val latestKidney: KidneyRecord? = null,
    val latestHba1c: Hba1cRecord? = null,
    val latestSpo2Temp: Spo2TempRecord? = null,
    val latestSleep: SleepRecord? = null,
    val latestWaist: WaistRecord? = null,
    val medSchedules: List<MedicationSchedule> = emptyList(),
    val todayMedLogs: List<MedicationLog> = emptyList(),
    val stats: ProfileStats = ProfileStats(),
    val availableUpdate: UpdateInfo? = null
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HomeTabContent(
    state: DashboardState,
    isRefreshing: Boolean = false,
    onRefresh: () -> Unit = {},
    onOpenProfileTab: () -> Unit,
    onOpenFamilyProfiles: () -> Unit,
    onOpenMedTab: () -> Unit,
    onTakeMed: (MedicationSchedule, String) -> Unit,
    onOpenTrendSummary: () -> Unit,
    onOpenCheckups: () -> Unit,
    onOpenLabAttachments: () -> Unit,
    onOpenCustomizeCards: () -> Unit,
    onOpenMetric: (MetricCardType) -> Unit,
    onOpenUpdateDialog: (UpdateInfo) -> Unit
) {
    val p = LocalOuraPalette.current
    val haptic = LocalHapticFeedback.current
    val pullState = rememberPullToRefreshState()
    if (state.loading) {
        DashboardSkeleton()
        return
    }

    val visibleCards = state.cardSettings.filter { it.visible }
    val activeSchedules = state.medSchedules.filter { it.isActiveOnDate() }
    val allSlots = activeSchedules.flatMap { s -> s.times.map { t -> s to t } }.sortedBy { it.second }
    val takenKeys = state.todayMedLogs.map { "${it.scheduleId}|${it.scheduledTime}" }.toSet()
    val takenSlots = allSlots.count { "${it.first.id}|${it.second}" in takenKeys }
    val nextDue = allSlots.firstOrNull { "${it.first.id}|${it.second}" !in takenKeys }

    PullToRefreshBox(
        isRefreshing = isRefreshing,
        onRefresh = {
            haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
            onRefresh()
        },
        state = pullState,
        modifier = Modifier.fillMaxSize().background(p.canvas),
        indicator = {
            PullToRefreshDefaults.Indicator(
                state = pullState,
                isRefreshing = isRefreshing,
                modifier = Modifier.align(Alignment.TopCenter),
                containerColor = p.card,
                color = p.primary
            )
        }
    ) {
        LazyColumn(
            modifier = Modifier.fillMaxSize().background(p.canvas),
            contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 12.dp, bottom = 28.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
        // Editorial Profile Header
        item {
            Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.fillMaxWidth()) {
                ProfileAvatar(
                    name = state.profile.name,
                    photoPath = state.profile.photoPath,
                    size = 48.dp,
                    onClick = onOpenProfileTab
                )
                Spacer(Modifier.width(12.dp))
                Column(modifier = Modifier.weight(1f).clickable(onClick = onOpenProfileTab)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text(
                            "Halo, ${state.profile.name}",
                            style = OuraText.editorial(p.textPrimary, 22.sp),
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                            modifier = Modifier.weight(1f, fill = false)
                        )
                        if (state.familyProfiles.size > 1) {
                            Spacer(Modifier.width(8.dp))
                            Row(
                                modifier = Modifier
                                    .clip(CircleShape)
                                    .background(p.surfaceAlt)
                                    .border(p.borderWidth, p.border, CircleShape)
                                    .clickable(onClick = onOpenFamilyProfiles)
                                    .padding(horizontal = 10.dp, vertical = 4.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Icon(Icons.Rounded.SwapHoriz, contentDescription = null, tint = p.stone, modifier = Modifier.size(14.dp))
                                Spacer(Modifier.width(4.dp))
                                Text("Ganti", fontSize = 11.5.sp, fontWeight = FontWeight.Bold, color = p.stone)
                            }
                        }
                    }
                    Text("Catat Sehat · ${state.profile.gender.label}", fontSize = 12.5.sp, color = p.textMuted)
                }
            }
        }

        // Update Banner (if available)
        state.availableUpdate?.let { upd ->
            item {
                OuraCard(
                    onClick = { onOpenUpdateDialog(upd) },
                    contentPadding = PaddingValues(horizontal = 14.dp, vertical = 12.dp)
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Icon(Icons.Rounded.SystemUpdate, contentDescription = null, tint = p.primary, modifier = Modifier.size(20.dp))
                        Spacer(Modifier.width(10.dp))
                        Text(
                            "Pembaruan v${upd.latestVersion} tersedia. Ketuk untuk lihat.",
                            fontSize = 12.5.sp,
                            fontWeight = FontWeight.Bold,
                            color = p.textPrimary,
                            modifier = Modifier.weight(1f)
                        )
                        Icon(Icons.Rounded.ChevronRight, contentDescription = null, tint = p.stone)
                    }
                }
            }
        }

        // Medication Summary Card (1 Action Blue CTA above the fold)
        if (allSlots.isNotEmpty()) {
            item {
                if (nextDue == null) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(16.dp))
                            .background(p.normalBg)
                            .border(p.borderWidth, p.normalFg.copy(alpha = 0.3f), RoundedCornerShape(16.dp))
                            .clickable(onClick = onOpenMedTab)
                            .padding(horizontal = 14.dp, vertical = 12.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Icon(Icons.Rounded.CheckCircle, contentDescription = null, tint = p.normalFg, modifier = Modifier.size(19.dp))
                        Spacer(Modifier.width(8.dp))
                        Text(
                            "Obat rutin hari ini selesai ($takenSlots/${allSlots.size})",
                            fontSize = 13.sp,
                            fontWeight = FontWeight.Bold,
                            color = p.normalFg,
                            modifier = Modifier.weight(1f)
                        )
                        Text("Detail", fontSize = 12.sp, fontWeight = FontWeight.Bold, color = p.normalFg)
                    }
                } else {
                    OuraCard(
                        onClick = onOpenMedTab,
                        contentPadding = PaddingValues(horizontal = 12.dp, vertical = 11.dp)
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Box(
                                modifier = Modifier
                                    .clip(RoundedCornerShape(10.dp))
                                    .background(p.surfaceAlt)
                                    .border(p.borderWidth, p.border, RoundedCornerShape(10.dp))
                                    .padding(horizontal = 10.dp, vertical = 7.dp)
                            ) {
                                Text(nextDue.second, style = OuraText.metricValue(p.textPrimary, 13.sp))
                            }
                            Spacer(Modifier.width(10.dp))
                            Column(modifier = Modifier.weight(1f)) {
                                Text(
                                    "${nextDue.first.name} ${nextDue.first.dosage}",
                                    fontSize = 13.5.sp,
                                    fontWeight = FontWeight.Bold,
                                    color = p.textPrimary,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis
                                )
                                Text(
                                    "${nextDue.first.rule} ($takenSlots/${allSlots.size})",
                                    fontSize = 11.5.sp,
                                    color = p.textMuted,
                                    maxLines = 1,
                                    overflow = TextOverflow.Ellipsis
                                )
                            }
                            Spacer(Modifier.width(8.dp))
                            Button(
                                onClick = { onTakeMed(nextDue.first, nextDue.second) },
                                shape = CircleShape,
                                colors = ButtonDefaults.buttonColors(containerColor = p.primary, contentColor = p.onPrimary),
                                contentPadding = PaddingValues(horizontal = 14.dp, vertical = 8.dp),
                                modifier = Modifier.heightIn(min = 38.dp)
                            ) {
                                Text("Minum", fontSize = 12.5.sp, fontWeight = FontWeight.SemiBold)
                            }
                        }
                    }
                }
            }
        }

        // Quick Action Strip (Stone icons, no competing blue)
        item {
            Row(
                horizontalArrangement = Arrangement.spacedBy(8.dp),
                modifier = Modifier.fillMaxWidth().height(IntrinsicSize.Max)
            ) {
                QuickTile("Ringkasan Tren", Icons.Rounded.Insights, onOpenTrendSummary, Modifier.weight(1f).fillMaxHeight())
                QuickTile("Kontrol & Lab", Icons.AutoMirrored.Outlined.EventNote, onOpenCheckups, Modifier.weight(1f).fillMaxHeight())
                QuickTile("Foto Lab", Icons.Outlined.PhotoLibrary, onOpenLabAttachments, Modifier.weight(1f).fillMaxHeight())
            }
        }

        // Section Header: Status Kesehatan Anda + Atur
        item {
            Row(
                modifier = Modifier.fillMaxWidth().padding(top = 4.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text("Status Kesehatan Anda", style = OuraText.editorial(p.textPrimary, 20.sp))
                TextButton(onClick = onOpenCustomizeCards) {
                    Icon(Icons.Rounded.Tune, contentDescription = null, tint = p.stone, modifier = Modifier.size(16.dp))
                    Spacer(Modifier.width(4.dp))
                    Text("Atur", fontWeight = FontWeight.Bold, color = p.stone)
                }
            }
        }

        // 2-Column Arrow-Free Metric Grid
        if (visibleCards.isEmpty()) {
            item {
                EditorialEmptyState(
                    icon = Icons.Rounded.GridView,
                    title = "Belum ada kartu yang ditampilkan",
                    subtitle = "Aktifkan metrik kesehatan yang ingin Anda pantau setiap hari.",
                    actionLabel = "Atur Kartu",
                    onAction = onOpenCustomizeCards
                )
            }
        } else {
            val rows = visibleCards.chunked(2)
            itemsIndexed(rows) { _, pair ->
                Row(
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                    modifier = Modifier.fillMaxWidth().height(IntrinsicSize.Max)
                ) {
                    MetricDashboardCard(pair[0].type, state, onOpenMetric, Modifier.weight(1f).fillMaxHeight())
                    if (pair.size > 1) {
                        MetricDashboardCard(pair[1].type, state, onOpenMetric, Modifier.weight(1f).fillMaxHeight())
                    } else {
                        Spacer(Modifier.weight(1f))
                    }
                }
            }
        }
        }
    }
}

@Composable
private fun QuickTile(label: String, icon: ImageVector, onClick: () -> Unit, modifier: Modifier = Modifier) {
    val p = LocalOuraPalette.current
    OuraCard(
        modifier = modifier,
        onClick = onClick,
        contentPadding = PaddingValues(horizontal = 8.dp, vertical = 12.dp)
    ) {
        Column(
            modifier = Modifier.fillMaxWidth(),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(5.dp, Alignment.CenterVertically)
        ) {
            Icon(icon, contentDescription = null, tint = p.stone, modifier = Modifier.size(19.dp))
            Text(
                label,
                fontSize = 11.5.sp,
                lineHeight = 14.sp,
                fontWeight = FontWeight.Bold,
                color = p.textPrimary,
                maxLines = 2,
                textAlign = TextAlign.Center
            )
        }
    }
}

@Composable
private fun MetricDashboardCard(
    type: MetricCardType,
    state: DashboardState,
    onOpenMetric: (MetricCardType) -> Unit,
    modifier: Modifier = Modifier
) {
    val p = LocalOuraPalette.current
    val prof = state.profile

    OuraCard(
        modifier = modifier.heightIn(min = 212.dp),
        onClick = { onOpenMetric(type) },
        contentPadding = PaddingValues(14.dp)
    ) {
        Text(
            type.title,
            fontSize = 13.5.sp,
            fontWeight = FontWeight.Bold,
            color = p.textPrimary,
            maxLines = 2,
            overflow = TextOverflow.Ellipsis,
            lineHeight = 17.sp
        )
        Spacer(Modifier.height(4.dp))

        when (type) {
            MetricCardType.BMI -> {
                val r = state.latestBmi
                if (r == null) EmptyCardSlot("Catat tinggi & berat untuk pantau IMT.")
                else {
                    val st = HealthClassifier.classifyBmi(r.bmi, prof.bmiStandard)
                    val fg = p.statusColors(st.level).first
                    Text(Formatters.shortDate(r.recordedAtMs), fontSize = 11.sp, color = p.textMuted)
                    Spacer(Modifier.height(4.dp))
                    Text(
                        "${String.format(Locale.US, "%.1f", r.weightKg)} kg · ${String.format(Locale.US, "%.0f", r.heightCm)} cm",
                        style = OuraText.metricValue(fg, 15.5.sp),
                        lineHeight = 19.sp
                    )
                    Spacer(Modifier.weight(1f))
                    Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
                        BmiGauge(st.position, sizeDp = 104.dp)
                    }
                    Spacer(Modifier.weight(1f))
                    StatusPill(st)
                }
            }

            MetricCardType.BLOOD_PRESSURE -> {
                val r = state.latestBp
                if (r == null) EmptyCardSlot("Catat sistolik, diastolik & detak jantung.")
                else {
                    val st = HealthClassifier.classifyBloodPressure(r.systolic, r.diastolic, prof.bpStandard)
                    val fg = p.statusColors(st.level).first
                    Text(Formatters.shortDate(r.recordedAtMs), fontSize = 11.sp, color = p.textMuted)
                    Spacer(Modifier.height(4.dp))
                    Row(verticalAlignment = Alignment.Bottom) {
                        Text("${r.systolic} / ${r.diastolic}", style = OuraText.metricValue(fg, 20.sp))
                        Spacer(Modifier.width(4.dp))
                        Text("mmHg", fontSize = 10.5.sp, color = p.textMuted)
                    }
                    r.heartRate?.let { hr ->
                        Spacer(Modifier.height(3.dp))
                        Text("♥ $hr bpm", style = OuraText.metricValue(p.heartFg, 12.sp))
                    }
                    Spacer(Modifier.weight(1f))
                    StatusRangeBar(st.position, zones = 3)
                    Spacer(Modifier.height(8.dp))
                    StatusPill(st)
                }
            }

            MetricCardType.BLOOD_SUGAR -> {
                val r = state.latestBs
                if (r == null) EmptyCardSlot("Catat gula darah sewaktu, puasa, atau 2 jam PP.")
                else {
                    val st = HealthClassifier.classifyBloodSugar(r.valueMgDl, r.type, prof.bloodSugarStandard)
                    val fg = p.statusColors(st.level).first
                    Text("${Formatters.shortDate(r.recordedAtMs)} · ${r.type.label}", fontSize = 10.5.sp, lineHeight = 14.sp, color = p.textMuted)
                    Spacer(Modifier.height(4.dp))
                    Row(verticalAlignment = Alignment.Bottom) {
                        Text("${r.valueMgDl.roundToInt()}", style = OuraText.metricValue(fg, 23.sp))
                        Spacer(Modifier.width(4.dp))
                        Text("mg/dL", fontSize = 11.sp, color = p.textMuted)
                    }
                    Spacer(Modifier.weight(1f))
                    StatusRangeBar(st.position, zones = 4)
                    Spacer(Modifier.height(8.dp))
                    StatusPill(st)
                }
            }

            MetricCardType.CHOLESTEROL -> {
                val r = state.latestChol
                if (r == null) EmptyCardSlot("Catat kolesterol total atau profil lipid.")
                else {
                    val st = HealthClassifier.classifyLipidProfile(r, prof.gender, prof.cholesterolStandard)
                    val fg = p.statusColors(st.level).first
                    Text(Formatters.shortDate(r.recordedAtMs), fontSize = 11.sp, color = p.textMuted)
                    Spacer(Modifier.height(4.dp))
                    Row(verticalAlignment = Alignment.Bottom) {
                        Text("${r.totalMgDl.roundToInt()}", style = OuraText.metricValue(fg, 23.sp))
                        Spacer(Modifier.width(4.dp))
                        Text("mg/dL", fontSize = 11.sp, color = p.textMuted)
                    }
                    Spacer(Modifier.weight(1f))
                    StatusRangeBar(st.position, zones = 3)
                    Spacer(Modifier.height(8.dp))
                    StatusPill(st)
                }
            }

            MetricCardType.URIC_ACID -> {
                val r = state.latestUric
                if (r == null) EmptyCardSlot("Catat kadar asam urat secara mandiri.")
                else {
                    val st = HealthClassifier.classifyUricAcid(r.valueMgDl, prof.gender, prof.uricAcidStandard)
                    val fg = p.statusColors(st.level).first
                    Text(Formatters.shortDate(r.recordedAtMs), fontSize = 11.sp, color = p.textMuted)
                    Spacer(Modifier.height(4.dp))
                    Row(verticalAlignment = Alignment.Bottom) {
                        Text(String.format(Locale.US, "%.1f", r.valueMgDl), style = OuraText.metricValue(fg, 23.sp))
                        Spacer(Modifier.width(4.dp))
                        Text("mg/dL", fontSize = 11.sp, color = p.textMuted)
                    }
                    Spacer(Modifier.weight(1f))
                    StatusRangeBar(st.position, zones = -3)
                    Spacer(Modifier.height(8.dp))
                    StatusPill(st)
                }
            }

            MetricCardType.LIVER -> {
                val r = state.latestLiver
                if (r == null) EmptyCardSlot("Catat hasil lab fungsi hati (SGOT & SGPT).")
                else {
                    val st = HealthClassifier.classifyLiver(r.sgot, r.sgpt, prof.gender, prof.liverStandard)
                    val fg = p.statusColors(st.level).first
                    Text(Formatters.shortDate(r.recordedAtMs), fontSize = 11.sp, color = p.textMuted)
                    Spacer(Modifier.height(4.dp))
                    Text("${r.sgot?.roundToInt() ?: "-"} / ${r.sgpt?.roundToInt() ?: "-"} U/L", style = OuraText.metricValue(fg, 19.sp))
                    Text("SGOT / SGPT", fontSize = 11.sp, color = p.textMuted)
                    Spacer(Modifier.weight(1f))
                    StatusRangeBar(st.position, zones = 3)
                    Spacer(Modifier.height(8.dp))
                    StatusPill(st)
                }
            }

            MetricCardType.KIDNEY -> {
                val r = state.latestKidney
                if (r == null) EmptyCardSlot("Catat hasil lab fungsi ginjal.")
                else {
                    val st = HealthClassifier.classifyKidney(r.ureum, r.creatinine, prof.gender, prof.kidneyStandard)
                    val fg = p.statusColors(st.level).first
                    Text(Formatters.shortDate(r.recordedAtMs), fontSize = 11.sp, color = p.textMuted)
                    Spacer(Modifier.height(4.dp))
                    val uStr = r.ureum?.roundToInt()?.toString() ?: "-"
                    val cStr = r.creatinine?.let { String.format(Locale.US, "%.2f", it) } ?: "-"
                    Text("$uStr / $cStr", style = OuraText.metricValue(fg, 19.sp))
                    Text("Ureum / Kreatinin", fontSize = 11.sp, color = p.textMuted)
                    Spacer(Modifier.weight(1f))
                    StatusRangeBar(st.position, zones = 4)
                    Spacer(Modifier.height(8.dp))
                    StatusPill(st)
                }
            }

            MetricCardType.HBA1C -> {
                val r = state.latestHba1c
                if (r == null) EmptyCardSlot("Catat kadar HbA1c rata-rata 3 bulan.")
                else {
                    val st = HealthClassifier.classifyHba1c(r.valuePercent)
                    val fg = p.statusColors(st.level).first
                    Text(Formatters.shortDate(r.recordedAtMs), fontSize = 11.sp, color = p.textMuted)
                    Spacer(Modifier.height(4.dp))
                    Text("${String.format(Locale.US, "%.1f", r.valuePercent)}%", style = OuraText.metricValue(fg, 23.sp))
                    Spacer(Modifier.weight(1f))
                    StatusRangeBar(st.position, zones = 3)
                    Spacer(Modifier.height(8.dp))
                    StatusPill(st)
                }
            }

            MetricCardType.SPO2_TEMP -> {
                val r = state.latestSpo2Temp
                if (r == null) EmptyCardSlot("Catat saturasi oksigen & suhu tubuh.")
                else {
                    val st = HealthClassifier.classifySpo2Temp(r.spo2Percent, r.tempCelsius)
                    val fg = p.statusColors(st.level).first
                    Text(Formatters.shortDate(r.recordedAtMs), fontSize = 11.sp, color = p.textMuted)
                    Spacer(Modifier.height(4.dp))
                    val txt = listOfNotNull(
                        r.spo2Percent?.let { "${it.roundToInt()}%" },
                        r.tempCelsius?.let { "${String.format(Locale.US, "%.1f", it)}°C" }
                    ).joinToString(" · ")
                    Text(txt, style = OuraText.metricValue(fg, 19.sp))
                    Spacer(Modifier.weight(1f))
                    StatusRangeBar(st.position, zones = 4)
                    Spacer(Modifier.height(8.dp))
                    StatusPill(st)
                }
            }

            MetricCardType.SLEEP -> {
                val r = state.latestSleep
                if (r == null) EmptyCardSlot("Catat durasi dan kualitas tidur malam.")
                else {
                    val st = HealthClassifier.classifySleep(r.durationMinutes)
                    val fg = p.statusColors(st.level).first
                    Text(Formatters.shortDate(r.recordedAtMs), fontSize = 11.sp, color = p.textMuted)
                    Spacer(Modifier.height(4.dp))
                    Text(r.formattedDuration, style = OuraText.metricValue(fg, 19.sp))
                    Spacer(Modifier.weight(1f))
                    StatusRangeBar(st.position, zones = 4)
                    Spacer(Modifier.height(8.dp))
                    StatusPill(st)
                }
            }

            MetricCardType.WAIST -> {
                val r = state.latestWaist
                if (r == null) EmptyCardSlot("Catat lingkar perut berkala.")
                else {
                    val st = HealthClassifier.classifyWaist(r.circumferenceCm, prof.gender)
                    val fg = p.statusColors(st.level).first
                    Text(Formatters.shortDate(r.recordedAtMs), fontSize = 11.sp, color = p.textMuted)
                    Spacer(Modifier.height(4.dp))
                    Text("${String.format(Locale.US, "%.1f", r.circumferenceCm)} cm", style = OuraText.metricValue(fg, 20.sp))
                    Spacer(Modifier.weight(1f))
                    StatusRangeBar(st.position, zones = 3)
                    Spacer(Modifier.height(8.dp))
                    StatusPill(st)
                }
            }
        }
    }
}

@Composable
private fun ColumnScope.EmptyCardSlot(desc: String) {
    val p = LocalOuraPalette.current
    Spacer(Modifier.weight(1f))
    Text(desc, fontSize = 12.sp, color = p.textSecondary, lineHeight = 16.5.sp, maxLines = 3, overflow = TextOverflow.Ellipsis)
    Spacer(Modifier.weight(1f))
    Box(
        modifier = Modifier
            .clip(CircleShape)
            .background(p.surfaceAlt)
            .padding(horizontal = 10.dp, vertical = 5.dp)
    ) {
        Text("+ Catat", fontSize = 12.sp, fontWeight = FontWeight.Bold, color = p.stone)
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun CustomizeCardsScreen(
    initialSettings: List<CardSetting>,
    onSave: (List<CardSetting>) -> Unit,
    onBack: () -> Unit
) {
    val p = LocalOuraPalette.current
    var items by remember { mutableStateOf(initialSettings) }

    Scaffold(
        containerColor = p.canvas,
        topBar = {
            TopAppBar(
                title = { Text("Atur Kartu Dasbor", style = OuraText.editorial(p.textPrimary, 21.sp)) },
                navigationIcon = {
                    IconButton(onClick = onBack) { Icon(Icons.AutoMirrored.Rounded.ArrowBack, contentDescription = "Kembali", tint = p.textPrimary) }
                },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = p.canvas)
            )
        },
        bottomBar = {
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(p.canvas)
                    .navigationBarsPadding()
                    .padding(16.dp)
            ) {
                OuraPrimaryButton(
                    text = "Simpan Susunan",
                    onClick = { onSave(items) },
                    modifier = Modifier.fillMaxWidth()
                )
            }
        }
    ) { inner ->
        LazyColumn(
            modifier = Modifier.fillMaxSize().padding(inner),
            contentPadding = PaddingValues(16.dp),
            verticalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            itemsIndexed(items, key = { _, it -> it.type.key }) { idx, cs ->
                OuraCard(contentPadding = PaddingValues(horizontal = 14.dp, vertical = 10.dp)) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text(cs.type.title, fontSize = 14.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                            if (cs.type.isOptional) {
                                Text("Metrik tambahan", fontSize = 11.5.sp, color = p.textMuted)
                            }
                        }
                        IconButton(
                            onClick = {
                                if (idx > 0) {
                                    val m = items.toMutableList()
                                    val tmp = m[idx - 1]
                                    m[idx - 1] = m[idx]
                                    m[idx] = tmp
                                    items = m
                                }
                            },
                            enabled = idx > 0
                        ) {
                            Icon(Icons.Rounded.KeyboardArrowUp, contentDescription = "Naik", tint = p.stone)
                        }
                        IconButton(
                            onClick = {
                                if (idx < items.lastIndex) {
                                    val m = items.toMutableList()
                                    val tmp = m[idx + 1]
                                    m[idx + 1] = m[idx]
                                    m[idx] = tmp
                                    items = m
                                }
                            },
                            enabled = idx < items.lastIndex
                        ) {
                            Icon(Icons.Rounded.KeyboardArrowDown, contentDescription = "Turun", tint = p.stone)
                        }
                        Switch(
                            checked = cs.visible,
                            onCheckedChange = { checked ->
                                items = items.mapIndexed { i, item ->
                                    if (i == idx) item.copy(visible = checked) else item
                                }
                            }
                        )
                    }
                }
            }
        }
    }
}
