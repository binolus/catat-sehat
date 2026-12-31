package id.catatsehat.catat_sehat.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.outlined.*
import androidx.compose.material.icons.rounded.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import id.catatsehat.catat_sehat.CatatSehatWidgetProvider
import id.catatsehat.catat_sehat.data.DatabaseHelper
import id.catatsehat.catat_sehat.domain.HealthClassifier
import id.catatsehat.catat_sehat.models.*
import id.catatsehat.catat_sehat.ui.components.*
import id.catatsehat.catat_sehat.ui.theme.LocalOuraPalette
import id.catatsehat.catat_sehat.ui.theme.OuraText
import java.util.Locale
import kotlin.math.roundToInt

private data class MetricRowVm(
    val id: Int,
    val recordedAtMs: Long,
    val headline: String,
    val subline: String?,
    val status: HealthStatusResult,
    val notes: String?,
    val searchText: String
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun MetricDetailScreen(
    metricType: MetricCardType,
    onBack: () -> Unit,
    onOpenHbpm: () -> Unit,
    onDataChanged: () -> Unit
) {
    val ctx = LocalContext.current
    val db = remember { DatabaseHelper.getInstance(ctx) }
    val p = LocalOuraPalette.current

    var refreshKey by remember { mutableStateOf(0) }
    var profile by remember(refreshKey) { mutableStateOf(db.getProfile()) }
    var range by remember { mutableStateOf(ChartRange.YEAR) }
    var bpSubTab by remember { mutableStateOf(0) } // 0=Tensi, 1=Detak Jantung
    var query by remember { mutableStateOf("") }
    var filter by remember { mutableStateOf(HistoryFilter.ALL) }
    var showFormSheet by remember { mutableStateOf(false) }
    var editingRecordId by remember { mutableStateOf<Int?>(null) }
    var selectedDetailRow by remember { mutableStateOf<MetricRowVm?>(null) }
    var showInfoSheet by remember { mutableStateOf(false) }
    var showStandardSheet by remember { mutableStateOf(false) }
    var deleteCandidateId by remember { mutableStateOf<Int?>(null) }

    // Load records for active metric
    val bmiList = remember(refreshKey, metricType) { if (metricType == MetricCardType.BMI) db.getBmiRecords() else emptyList() }
    val bpList = remember(refreshKey, metricType) { if (metricType == MetricCardType.BLOOD_PRESSURE) db.getBloodPressureRecords() else emptyList() }
    val bsList = remember(refreshKey, metricType) { if (metricType == MetricCardType.BLOOD_SUGAR) db.getBloodSugarRecords() else emptyList() }
    val cholList = remember(refreshKey, metricType) { if (metricType == MetricCardType.CHOLESTEROL) db.getCholesterolRecords() else emptyList() }
    val uricList = remember(refreshKey, metricType) { if (metricType == MetricCardType.URIC_ACID) db.getUricAcidRecords() else emptyList() }
    val liverList = remember(refreshKey, metricType) { if (metricType == MetricCardType.LIVER) db.getLiverRecords() else emptyList() }
    val kidneyList = remember(refreshKey, metricType) { if (metricType == MetricCardType.KIDNEY) db.getKidneyRecords() else emptyList() }
    val hba1cList = remember(refreshKey, metricType) { if (metricType == MetricCardType.HBA1C) db.getHba1cRecords() else emptyList() }
    val spo2List = remember(refreshKey, metricType) { if (metricType == MetricCardType.SPO2_TEMP) db.getSpo2TempRecords() else emptyList() }
    val sleepList = remember(refreshKey, metricType) { if (metricType == MetricCardType.SLEEP) db.getSleepRecords() else emptyList() }
    val waistList = remember(refreshKey, metricType) { if (metricType == MetricCardType.WAIST) db.getWaistRecords() else emptyList() }

    val rows: List<MetricRowVm> = when (metricType) {
        MetricCardType.BMI -> bmiList.map { r ->
            val st = HealthClassifier.classifyBmi(r.bmi, profile.bmiStandard)
            MetricRowVm(r.id!!, r.recordedAtMs, "${String.format(Locale.US, "%.1f", r.weightKg)} kg · ${String.format(Locale.US, "%.1f", r.heightCm)} cm", "IMT ${String.format(Locale.US, "%.1f", r.bmi)}", st, r.notes, "${r.weightKg} ${r.heightCm} ${r.bmi}")
        }
        MetricCardType.BLOOD_PRESSURE -> bpList.map { r ->
            val st = HealthClassifier.classifyBloodPressure(r.systolic, r.diastolic, profile.bpStandard)
            MetricRowVm(r.id!!, r.recordedAtMs, "${r.systolic} / ${r.diastolic} mmHg", r.heartRate?.let { "♥ $it bpm" }, st, r.notes, "${r.systolic}/${r.diastolic} ${r.heartRate ?: ""}")
        }
        MetricCardType.BLOOD_SUGAR -> bsList.map { r ->
            val st = HealthClassifier.classifyBloodSugar(r.valueMgDl, r.type, profile.bloodSugarStandard)
            MetricRowVm(r.id!!, r.recordedAtMs, "${r.valueMgDl.roundToInt()} mg/dL", r.type.label, st, r.notes, "${r.valueMgDl} ${r.type.label}")
        }
        MetricCardType.CHOLESTEROL -> cholList.map { r ->
            val st = HealthClassifier.classifyLipidProfile(r, profile.gender, profile.cholesterolStandard)
            val sub = listOfNotNull(r.ldlMgDl?.let { "LDL ${it.roundToInt()}" }, r.hdlMgDl?.let { "HDL ${it.roundToInt()}" }, r.triglyceridesMgDl?.let { "TG ${it.roundToInt()}" }).joinToString(" · ").takeIf { it.isNotEmpty() }
            MetricRowVm(r.id!!, r.recordedAtMs, "${r.totalMgDl.roundToInt()} mg/dL", sub, st, r.notes, "${r.totalMgDl} ${sub ?: ""}")
        }
        MetricCardType.URIC_ACID -> uricList.map { r ->
            val st = HealthClassifier.classifyUricAcid(r.valueMgDl, profile.gender, profile.uricAcidStandard)
            MetricRowVm(r.id!!, r.recordedAtMs, "${String.format(Locale.US, "%.1f", r.valueMgDl)} mg/dL", null, st, r.notes, "${r.valueMgDl}")
        }
        MetricCardType.LIVER -> liverList.map { r ->
            val st = HealthClassifier.classifyLiver(r.sgot, r.sgpt, profile.gender, profile.liverStandard)
            MetricRowVm(r.id!!, r.recordedAtMs, "SGOT ${r.sgot?.roundToInt() ?: "-"} / SGPT ${r.sgpt?.roundToInt() ?: "-"} U/L", null, st, r.notes, "${r.sgot} ${r.sgpt}")
        }
        MetricCardType.KIDNEY -> kidneyList.map { r ->
            val st = HealthClassifier.classifyKidney(r.ureum, r.creatinine, profile.gender, profile.kidneyStandard)
            MetricRowVm(r.id!!, r.recordedAtMs, "Ureum ${r.ureum?.roundToInt() ?: "-"} / Kreatinin ${r.creatinine?.let { String.format(Locale.US, "%.2f", it) } ?: "-"} mg/dL", null, st, r.notes, "${r.ureum} ${r.creatinine}")
        }
        MetricCardType.HBA1C -> hba1cList.map { r ->
            val st = HealthClassifier.classifyHba1c(r.valuePercent)
            MetricRowVm(r.id!!, r.recordedAtMs, "${String.format(Locale.US, "%.1f", r.valuePercent)}%", "Rata-rata glukosa 3 bulan", st, r.notes, "${r.valuePercent}")
        }
        MetricCardType.SPO2_TEMP -> spo2List.map { r ->
            val st = HealthClassifier.classifySpo2Temp(r.spo2Percent, r.tempCelsius)
            val h = listOfNotNull(r.spo2Percent?.let { "SpO2 ${it.roundToInt()}%" }, r.tempCelsius?.let { "Suhu ${String.format(Locale.US, "%.1f", it)} °C" }).joinToString(" · ")
            MetricRowVm(r.id!!, r.recordedAtMs, h, null, st, r.notes, h)
        }
        MetricCardType.SLEEP -> sleepList.map { r ->
            val st = HealthClassifier.classifySleep(r.durationMinutes)
            val qLabel = listOf("Kurang", "Cukup", "Baik", "Sangat Baik").getOrElse(r.quality - 1) { "Baik" }
            MetricRowVm(r.id!!, r.recordedAtMs, r.formattedDuration, "Kualitas: $qLabel", st, r.notes, "${r.formattedDuration} $qLabel")
        }
        MetricCardType.WAIST -> waistList.map { r ->
            val st = HealthClassifier.classifyWaist(r.circumferenceCm, profile.gender)
            MetricRowVm(r.id!!, r.recordedAtMs, "${String.format(Locale.US, "%.1f", r.circumferenceCm)} cm", null, st, r.notes, "${r.circumferenceCm}")
        }
    }

    val filteredRows = rows.filter { row ->
        val isNormal = row.status.level == StatusLevel.NORMAL
        val passFilter = when (filter) {
            HistoryFilter.ALL -> true
            HistoryFilter.NORMAL -> isNormal
            HistoryFilter.ATTENTION -> !isNormal
        }
        val q = query.trim().lowercase()
        val passQ = q.isEmpty() ||
            row.headline.lowercase().contains(q) ||
            row.status.label.lowercase().contains(q) ||
            (row.notes ?: "").lowercase().contains(q) ||
            Formatters.shortDate(row.recordedAtMs).lowercase().contains(q)
        passFilter && passQ
    }

    val standardLabel: Pair<String, String>? = when (metricType) {
        MetricCardType.BMI -> "Standar Rujukan IMT" to profile.bmiStandard.label
        MetricCardType.BLOOD_PRESSURE -> "Pedoman Tekanan Darah" to profile.bpStandard.label
        MetricCardType.BLOOD_SUGAR -> "Pedoman Gula Darah" to profile.bloodSugarStandard.label
        MetricCardType.CHOLESTEROL -> "Pedoman Profil Lipid" to profile.cholesterolStandard.label
        MetricCardType.URIC_ACID -> "Standar Asam Urat" to profile.uricAcidStandard.label
        MetricCardType.LIVER -> "Standar Lab Hati" to profile.liverStandard.label
        MetricCardType.KIDNEY -> "Standar Lab Ginjal" to profile.kidneyStandard.label
        else -> null
    }

    Scaffold(
        containerColor = p.canvas,
        topBar = {
            TopAppBar(
                title = { Text(metricType.title, style = OuraText.editorial(p.textPrimary, 20.sp)) },
                navigationIcon = {
                    IconButton(onClick = onBack) { Icon(Icons.AutoMirrored.Rounded.ArrowBack, contentDescription = "Kembali", tint = p.textPrimary) }
                },
                actions = {
                    IconButton(onClick = { showFormSheet = true }) {
                        Icon(Icons.Outlined.AddCircleOutline, contentDescription = "Tambah Pencatatan", tint = p.stone)
                    }
                    IconButton(onClick = { showInfoSheet = true }) {
                        Icon(Icons.Outlined.Info, contentDescription = "Info Ambang Nilai", tint = p.stone)
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = p.canvas)
            )
        },
        bottomBar = {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(p.canvas)
                    .border(width = p.borderWidth, color = p.border)
                    .navigationBarsPadding()
                    .padding(horizontal = 16.dp, vertical = 12.dp),
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                if (metricType == MetricCardType.BLOOD_PRESSURE) {
                    OuraSecondaryButton(
                        text = "Mode HBPM",
                        icon = Icons.Outlined.Timer,
                        onClick = onOpenHbpm,
                        modifier = Modifier.weight(1f)
                    )
                    OuraPrimaryButton(
                        text = "Tambah Data",
                        icon = Icons.Rounded.Add,
                        onClick = { showFormSheet = true },
                        modifier = Modifier.weight(1f)
                    )
                } else {
                    OuraPrimaryButton(
                        text = "Tambah Data Baru",
                        icon = Icons.Rounded.Add,
                        onClick = { showFormSheet = true },
                        modifier = Modifier.fillMaxWidth()
                    )
                }
            }
        }
    ) { inner ->
        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(inner)
                .imePadding(),
            contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 8.dp, bottom = 28.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            if (standardLabel != null) {
                item {
                    StandardSelectorBar(
                        label = standardLabel.first,
                        value = standardLabel.second,
                        onTap = { showStandardSheet = true }
                    )
                }
            }

            // Latest Summary or Editorial Empty State
            val latest = rows.firstOrNull()
            item {
                if (latest == null) {
                    EditorialEmptyState(
                        icon = Icons.Outlined.MonitorHeart,
                        title = "Belum ada catatan ${metricType.title.lowercase()}",
                        subtitle = "Tambahkan pengukuran pertama untuk mulai memantau grafik tren dan klasifikasi klinis.",
                        actionLabel = "Tambah Pencatatan",
                        onAction = { showFormSheet = true }
                    )
                } else {
                    OuraCard {
                        Text(Formatters.monthYear(latest.recordedAtMs), fontSize = 12.5.sp, color = p.textMuted)
                        Spacer(Modifier.height(4.dp))
                        Text(latest.headline, style = OuraText.metricValue(p.textPrimary, 26.sp, FontWeight.ExtraBold))
                        latest.subline?.let {
                            Spacer(Modifier.height(3.dp))
                            Text(it, fontSize = 13.sp, fontWeight = FontWeight.SemiBold, color = p.textSecondary)
                        }
                        Spacer(Modifier.height(14.dp))
                        StatusBanner(
                            prefixLabel = "Status ${metricType.title}",
                            status = latest.status,
                            onDetailTap = { showInfoSheet = true }
                        )
                    }
                }
            }

            // Trend Chart Card
            item {
                OuraCard {
                    if (metricType == MetricCardType.BLOOD_PRESSURE) {
                        Row(modifier = Modifier.fillMaxWidth().padding(bottom = 12.dp)) {
                            listOf("Tekanan Darah", "Detak Jantung").forEachIndexed { idx, label ->
                                val active = bpSubTab == idx
                                Column(
                                    modifier = Modifier.weight(1f).clickable { bpSubTab = idx },
                                    horizontalAlignment = Alignment.CenterHorizontally
                                ) {
                                    Text(
                                        label,
                                        fontSize = 13.5.sp,
                                        fontWeight = if (active) FontWeight.Bold else FontWeight.Medium,
                                        color = if (active) p.textPrimary else p.textMuted,
                                        modifier = Modifier.padding(vertical = 8.dp)
                                    )
                                    Box(
                                        Modifier
                                            .fillMaxWidth()
                                            .height(if (active) 2.2.dp else 1.dp)
                                            .background(if (active) p.textPrimary else p.border)
                                    )
                                }
                            }
                        }
                    }

                    when (metricType) {
                        MetricCardType.BLOOD_PRESSURE -> {
                            if (bpSubTab == 0) {
                                HealthTrendChart(
                                    allPoints = bpList.map { ChartPoint(it.recordedAtMs, it.systolic.toDouble(), it.diastolic.toDouble(), "${it.systolic}/${it.diastolic} mmHg") },
                                    range = range,
                                    onRangeChanged = { range = it },
                                    normalMin = 60.0,
                                    normalMax = HealthClassifier.bpNormalMaxSystolic(profile.bpStandard),
                                    minYFloor = 50.0,
                                    maxYCeil = 170.0,
                                    primaryLabel = "Sistolik",
                                    secondaryLabel = "Diastolik",
                                    unit = "mmHg"
                                )
                            } else {
                                HealthTrendChart(
                                    allPoints = bpList.filter { it.heartRate != null }.map { ChartPoint(it.recordedAtMs, it.heartRate!!.toDouble(), null, "♥ ${it.heartRate} bpm") },
                                    range = range,
                                    onRangeChanged = { range = it },
                                    normalMin = 60.0,
                                    normalMax = 100.0,
                                    minYFloor = 45.0,
                                    maxYCeil = 125.0,
                                    primaryLabel = "Detak Jantung",
                                    primaryColorOverride = p.heartFg,
                                    unit = "bpm"
                                )
                            }
                        }
                        MetricCardType.BMI -> {
                            val (minN, maxN) = HealthClassifier.bmiNormalBand(profile.bmiStandard)
                            HealthTrendChart(
                                allPoints = bmiList.map { ChartPoint(it.recordedAtMs, it.bmi, null, "IMT ${String.format(Locale.US, "%.1f", it.bmi)} (${it.weightKg} kg)") },
                                range = range, onRangeChanged = { range = it },
                                normalMin = minN, normalMax = maxN, minYFloor = 15.0, maxYCeil = 35.0,
                                primaryLabel = "IMT", decimals = 1
                            )
                        }
                        MetricCardType.BLOOD_SUGAR -> HealthTrendChart(
                            allPoints = bsList.map { ChartPoint(it.recordedAtMs, it.valueMgDl, null, "${it.valueMgDl.roundToInt()} mg/dL (${it.type.label})") },
                            range = range, onRangeChanged = { range = it },
                            normalMin = 70.0, normalMax = 139.0, minYFloor = 55.0, maxYCeil = 230.0,
                            primaryLabel = "Gula Darah", unit = "mg/dL"
                        )
                        MetricCardType.CHOLESTEROL -> HealthTrendChart(
                            allPoints = cholList.map { ChartPoint(it.recordedAtMs, it.totalMgDl, it.ldlMgDl, "Total ${it.totalMgDl.roundToInt()} mg/dL") },
                            range = range, onRangeChanged = { range = it },
                            normalMin = 100.0, normalMax = HealthClassifier.cholesterolNormalMax(profile.cholesterolStandard),
                            minYFloor = 90.0, maxYCeil = 280.0,
                            primaryLabel = "Total", secondaryLabel = "LDL", unit = "mg/dL"
                        )
                        MetricCardType.URIC_ACID -> {
                            val (minN, maxN) = HealthClassifier.uricAcidNormalBand(profile.gender, profile.uricAcidStandard)
                            HealthTrendChart(
                                allPoints = uricList.map { ChartPoint(it.recordedAtMs, it.valueMgDl, null, "${String.format(Locale.US, "%.1f", it.valueMgDl)} mg/dL") },
                                range = range, onRangeChanged = { range = it },
                                normalMin = minN, normalMax = maxN, minYFloor = 2.0, maxYCeil = 10.0,
                                primaryLabel = "Asam Urat", unit = "mg/dL", decimals = 1
                            )
                        }
                        MetricCardType.LIVER -> HealthTrendChart(
                            allPoints = liverList.map { ChartPoint(it.recordedAtMs, it.sgot ?: it.sgpt ?: 0.0, it.sgpt, "SGOT ${it.sgot?.roundToInt() ?: "-"} / SGPT ${it.sgpt?.roundToInt() ?: "-"} U/L") },
                            range = range, onRangeChanged = { range = it },
                            normalMin = 5.0, normalMax = HealthClassifier.sgptNormalMax(profile.gender, profile.liverStandard),
                            minYFloor = 5.0, maxYCeil = 80.0,
                            primaryLabel = "SGOT", secondaryLabel = "SGPT", unit = "U/L"
                        )
                        MetricCardType.KIDNEY -> HealthTrendChart(
                            allPoints = kidneyList.map { ChartPoint(it.recordedAtMs, it.creatinine ?: it.ureum ?: 0.0, null, "Ureum ${it.ureum ?: "-"} / Kreatinin ${it.creatinine ?: "-"}") },
                            range = range, onRangeChanged = { range = it },
                            minYFloor = 0.3, maxYCeil = 2.5,
                            primaryLabel = "Kreatinin", unit = "mg/dL", decimals = 2
                        )
                        MetricCardType.HBA1C -> HealthTrendChart(
                            allPoints = hba1cList.map { ChartPoint(it.recordedAtMs, it.valuePercent, null, "${String.format(Locale.US, "%.1f", it.valuePercent)}%") },
                            range = range, onRangeChanged = { range = it },
                            normalMin = 4.0, normalMax = 5.6, minYFloor = 4.0, maxYCeil = 9.0,
                            primaryLabel = "HbA1c", unit = "%", decimals = 1
                        )
                        MetricCardType.SPO2_TEMP -> HealthTrendChart(
                            allPoints = spo2List.map { ChartPoint(it.recordedAtMs, it.spo2Percent ?: it.tempCelsius ?: 0.0, null, "SpO2 ${it.spo2Percent?.roundToInt() ?: "-"}% · ${it.tempCelsius ?: "-"}°C") },
                            range = range, onRangeChanged = { range = it },
                            normalMin = 95.0, normalMax = 100.0, minYFloor = 88.0, maxYCeil = 100.0,
                            primaryLabel = "SpO2", unit = "%"
                        )
                        MetricCardType.SLEEP -> HealthTrendChart(
                            allPoints = sleepList.map { ChartPoint(it.recordedAtMs, it.durationMinutes / 60.0, null, it.formattedDuration) },
                            range = range, onRangeChanged = { range = it },
                            normalMin = 7.0, normalMax = 9.0, minYFloor = 3.0, maxYCeil = 11.0,
                            primaryLabel = "Tidur", unit = "jam", decimals = 1
                        )
                        MetricCardType.WAIST -> HealthTrendChart(
                            allPoints = waistList.map { ChartPoint(it.recordedAtMs, it.circumferenceCm, null, "${String.format(Locale.US, "%.1f", it.circumferenceCm)} cm") },
                            range = range, onRangeChanged = { range = it },
                            normalMin = 60.0, normalMax = if (profile.gender == Gender.FEMALE) 80.0 else 90.0,
                            minYFloor = 55.0, maxYCeil = 120.0,
                            primaryLabel = "Lingkar Perut", unit = "cm", decimals = 1
                        )
                    }
                }
            }

            // History Section
            if (rows.isNotEmpty()) {
                item {
                    Text("Riwayat Pencatatan", style = OuraText.editorial(p.textPrimary, 19.sp))
                }
                item {
                    HistorySearchFilterBar(
                        query = query,
                        onQueryChange = { query = it },
                        filter = filter,
                        onFilterChange = { filter = it }
                    )
                }
                items(filteredRows, key = { it.id }) { row ->
                    OuraCard(
                        onClick = { selectedDetailRow = row },
                        contentPadding = PaddingValues(14.dp)
                    ) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Column(modifier = Modifier.weight(1f)) {
                                Text(Formatters.dateTime(row.recordedAtMs), fontSize = 11.5.sp, color = p.textMuted)
                                Spacer(Modifier.height(2.dp))
                                Text(row.headline, style = OuraText.metricValue(p.textPrimary, 17.sp))
                                row.subline?.let { Text(it, fontSize = 12.sp, color = p.textSecondary) }
                                if (!row.notes.isNullOrBlank()) {
                                    Spacer(Modifier.height(3.dp))
                                    Text(row.notes, fontSize = 12.sp, color = p.textMuted)
                                }
                            }
                            Column(horizontalAlignment = Alignment.End, verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                StatusPill(row.status)
                                Icon(Icons.Rounded.ChevronRight, contentDescription = "Lihat detail", tint = p.textMuted, modifier = Modifier.size(18.dp))
                            }
                        }
                    }
                }
            }
        }
    }

    // Detail Riwayat Modal Bottom Sheet (tap any history card to inspect, edit, or delete)
    selectedDetailRow?.let { detail ->
        val detailSheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
        val (stFg, stBg) = p.statusColors(detail.status.level)
        ModalBottomSheet(
            onDismissRequest = { selectedDetailRow = null },
            sheetState = detailSheetState,
            containerColor = p.card,
            shape = RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp),
            modifier = Modifier.statusBarsPadding()
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .navigationBarsPadding()
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = 20.dp, vertical = 12.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Text("Detail ${metricType.title}", style = OuraText.editorial(p.textPrimary, 20.sp))
                Text(
                    "${Formatters.fullDate(detail.recordedAtMs)} · ${Formatters.timeOnly(detail.recordedAtMs)}",
                    fontSize = 12.5.sp,
                    color = p.textMuted
                )

                OuraCard(contentPadding = PaddingValues(14.dp)) {
                    Text(detail.headline, style = OuraText.metricValue(p.textPrimary, 22.sp, FontWeight.ExtraBold))
                    detail.subline?.let {
                        Spacer(Modifier.height(3.dp))
                        Text(it, fontSize = 13.sp, fontWeight = FontWeight.SemiBold, color = p.textSecondary)
                    }
                    Spacer(Modifier.height(10.dp))
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(12.dp))
                            .background(stBg)
                            .border(1.dp, stFg.copy(alpha = 0.25f), RoundedCornerShape(12.dp))
                            .padding(horizontal = 12.dp, vertical = 10.dp),
                        verticalAlignment = Alignment.Top
                    ) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text(detail.status.label, fontSize = 13.5.sp, fontWeight = FontWeight.Bold, color = stFg)
                            Spacer(Modifier.height(2.dp))
                            Text(detail.status.summary, fontSize = 12.sp, color = p.textPrimary, lineHeight = 17.sp)
                        }
                    }
                    if (!detail.notes.isNullOrBlank()) {
                        Spacer(Modifier.height(10.dp))
                        Text("CATATAN", style = OuraText.eyebrow(p.textMuted))
                        Spacer(Modifier.height(3.dp))
                        Text(detail.notes, fontSize = 13.sp, color = p.textPrimary, lineHeight = 18.sp)
                    }
                }

                Row(
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                    modifier = Modifier.fillMaxWidth().padding(bottom = 10.dp)
                ) {
                    OuraSecondaryButton(
                        text = "Hapus",
                        icon = Icons.Outlined.DeleteOutline,
                        tint = p.highFg,
                        onClick = {
                            selectedDetailRow = null
                            deleteCandidateId = detail.id
                        },
                        modifier = Modifier.weight(1f)
                    )
                    OuraPrimaryButton(
                        text = "Edit Catatan",
                        icon = Icons.Outlined.Edit,
                        onClick = {
                            selectedDetailRow = null
                            editingRecordId = detail.id
                            showFormSheet = true
                        },
                        modifier = Modifier.weight(1.3f)
                    )
                }
            }
        }
    }

    // Delete Confirmation Dialog
    deleteCandidateId?.let { id ->
        AlertDialog(
            onDismissRequest = { deleteCandidateId = null },
            title = { Text("Hapus Catatan?") },
            text = { Text("Catatan pemeriksaan ini akan dihapus permanen dari riwayat Anda.") },
            confirmButton = {
                Button(
                    onClick = {
                        when (metricType) {
                            MetricCardType.BMI -> db.deleteBmiRecord(id)
                            MetricCardType.BLOOD_PRESSURE -> db.deleteBloodPressureRecord(id)
                            MetricCardType.BLOOD_SUGAR -> db.deleteBloodSugarRecord(id)
                            MetricCardType.CHOLESTEROL -> db.deleteCholesterolRecord(id)
                            MetricCardType.URIC_ACID -> db.deleteUricAcidRecord(id)
                            MetricCardType.LIVER -> db.deleteLiverRecord(id)
                            MetricCardType.KIDNEY -> db.deleteKidneyRecord(id)
                            MetricCardType.HBA1C -> db.deleteHba1cRecord(id)
                            MetricCardType.SPO2_TEMP -> db.deleteSpo2TempRecord(id)
                            MetricCardType.SLEEP -> db.deleteSleepRecord(id)
                            MetricCardType.WAIST -> db.deleteWaistRecord(id)
                        }
                        deleteCandidateId = null
                        refreshKey++
                        CatatSehatWidgetProvider.pushSnapshotFromDb(ctx)
                        onDataChanged()
                    },
                    colors = ButtonDefaults.buttonColors(containerColor = p.highFg, contentColor = p.card)
                ) { Text("Hapus") }
            },
            dismissButton = {
                TextButton(onClick = { deleteCandidateId = null }) { Text("Batal") }
            }
        )
    }

    // Modal Bottom Sheet: Add or Edit Record (keyboard-safe OuraFormBottomSheet)
    if (showFormSheet) {
        val editId = editingRecordId
        val initBmi = editId?.let { id -> bmiList.firstOrNull { it.id == id } }
        val initBp = editId?.let { id -> bpList.firstOrNull { it.id == id } }
        val initBs = editId?.let { id -> bsList.firstOrNull { it.id == id } }
        val initChol = editId?.let { id -> cholList.firstOrNull { it.id == id } }
        val initUric = editId?.let { id -> uricList.firstOrNull { it.id == id } }
        val initLiver = editId?.let { id -> liverList.firstOrNull { it.id == id } }
        val initKidney = editId?.let { id -> kidneyList.firstOrNull { it.id == id } }
        val initHba1c = editId?.let { id -> hba1cList.firstOrNull { it.id == id } }
        val initSpo2 = editId?.let { id -> spo2List.firstOrNull { it.id == id } }
        val initSleep = editId?.let { id -> sleepList.firstOrNull { it.id == id } }
        val initWaist = editId?.let { id -> waistList.firstOrNull { it.id == id } }

        MetricAddFormSheet(
            metricType = metricType,
            editingId = editId,
            initBmi = initBmi,
            initBp = initBp,
            initBs = initBs,
            initChol = initChol,
            initUric = initUric,
            initLiver = initLiver,
            initKidney = initKidney,
            initHba1c = initHba1c,
            initSpo2 = initSpo2,
            initSleep = initSleep,
            initWaist = initWaist,
            onSave = {
                showFormSheet = false
                editingRecordId = null
                refreshKey++
                CatatSehatWidgetProvider.pushSnapshotFromDb(ctx)
                onDataChanged()
            },
            onCancel = {
                showFormSheet = false
                editingRecordId = null
            },
            db = db
        )
    }

    // Modal Bottom Sheet: Standard Picker
    if (showStandardSheet && standardLabel != null) {
        val stdSheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
        ModalBottomSheet(
            onDismissRequest = { showStandardSheet = false },
            sheetState = stdSheetState,
            containerColor = p.card,
            shape = RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp),
            modifier = Modifier.statusBarsPadding()
        ) {
            StandardPickerContent(
                metricType = metricType,
                profile = profile,
                onSelected = { updated ->
                    db.saveProfile(updated)
                    profile = updated
                    showStandardSheet = false
                    refreshKey++
                    onDataChanged()
                }
            )
        }
    }

    // Modal Bottom Sheet: Threshold Info (complete normal & abnormal ranges per active standard)
    if (showInfoSheet) {
        val infoSheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
        val thresholdRows = remember(metricType, profile) {
            HealthClassifier.thresholdRows(metricType, profile)
        }
        val citation = when (metricType) {
            MetricCardType.BMI -> profile.bmiStandard.citation
            MetricCardType.BLOOD_PRESSURE -> profile.bpStandard.citation
            MetricCardType.BLOOD_SUGAR -> profile.bloodSugarStandard.citation
            MetricCardType.CHOLESTEROL -> profile.cholesterolStandard.citation
            MetricCardType.URIC_ACID -> profile.uricAcidStandard.citation
            MetricCardType.LIVER -> profile.liverStandard.citation
            MetricCardType.KIDNEY -> profile.kidneyStandard.citation
            else -> "Acuan Kemenkes RI / PERKENI / WHO"
        }
        ModalBottomSheet(
            onDismissRequest = { showInfoSheet = false },
            sheetState = infoSheetState,
            containerColor = p.card,
            shape = RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp),
            modifier = Modifier.statusBarsPadding()
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .navigationBarsPadding()
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = 20.dp, vertical = 12.dp),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                Text("Ambang Nilai ${metricType.title}", style = OuraText.editorial(p.textPrimary, 20.sp))
                Text("Referensi: $citation", fontSize = 12.sp, color = p.textSecondary)
                Spacer(Modifier.height(2.dp))
                thresholdRows.forEach { row ->
                    val (fg, bg) = p.statusColors(row.level)
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(14.dp))
                            .background(bg)
                            .border(1.dp, fg.copy(alpha = 0.22f), RoundedCornerShape(14.dp))
                            .padding(horizontal = 12.dp, vertical = 10.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Box(Modifier.size(9.dp).clip(CircleShape).background(fg))
                        Spacer(Modifier.width(10.dp))
                        Text(
                            row.label,
                            fontSize = 13.sp,
                            fontWeight = FontWeight.Bold,
                            color = fg,
                            modifier = Modifier.weight(1f)
                        )
                        Spacer(Modifier.width(8.dp))
                        Text(
                            row.range,
                            style = OuraText.metricValue(p.textPrimary, 12.5.sp, FontWeight.SemiBold)
                        )
                    }
                }
                if (standardLabel != null) {
                    Spacer(Modifier.height(4.dp))
                    OuraSecondaryButton(
                        text = "Ganti Pedoman Rujukan",
                        icon = Icons.Rounded.Tune,
                        onClick = { showInfoSheet = false; showStandardSheet = true },
                        modifier = Modifier.fillMaxWidth()
                    )
                }
                Text(
                    "Catatan: Catat Sehat adalah alat bantu pencatatan mandiri, bukan pengganti diagnosis dokter.",
                    fontSize = 11.5.sp,
                    color = p.textMuted,
                    lineHeight = 16.sp
                )
                Spacer(Modifier.height(8.dp))
            }
        }
    }
}

@Composable
private fun MetricAddFormSheet(
    metricType: MetricCardType,
    editingId: Int? = null,
    initBmi: BmiRecord? = null,
    initBp: BloodPressureRecord? = null,
    initBs: BloodSugarRecord? = null,
    initChol: CholesterolRecord? = null,
    initUric: UricAcidRecord? = null,
    initLiver: LiverRecord? = null,
    initKidney: KidneyRecord? = null,
    initHba1c: Hba1cRecord? = null,
    initSpo2: Spo2TempRecord? = null,
    initSleep: SleepRecord? = null,
    initWaist: WaistRecord? = null,
    db: DatabaseHelper,
    onSave: () -> Unit,
    onCancel: () -> Unit
) {
    val p = LocalOuraPalette.current
    fun fmtNum(v: Double?): String = when {
        v == null -> ""
        v == v.toLong().toDouble() -> v.toLong().toString()
        else -> v.toString()
    }
    var f1 by remember(editingId) {
        mutableStateOf(
            when (metricType) {
                MetricCardType.BMI -> fmtNum(initBmi?.weightKg)
                MetricCardType.BLOOD_PRESSURE -> initBp?.systolic?.toString().orEmpty()
                MetricCardType.BLOOD_SUGAR -> fmtNum(initBs?.valueMgDl)
                MetricCardType.CHOLESTEROL -> fmtNum(initChol?.totalMgDl)
                MetricCardType.URIC_ACID -> fmtNum(initUric?.valueMgDl)
                MetricCardType.LIVER -> fmtNum(initLiver?.sgot)
                MetricCardType.KIDNEY -> fmtNum(initKidney?.ureum)
                MetricCardType.HBA1C -> fmtNum(initHba1c?.valuePercent)
                MetricCardType.SPO2_TEMP -> fmtNum(initSpo2?.spo2Percent)
                MetricCardType.SLEEP -> initSleep?.let { (it.durationMinutes / 60).toString() }.orEmpty()
                MetricCardType.WAIST -> fmtNum(initWaist?.circumferenceCm)
            }
        )
    }
    var f2 by remember(editingId) {
        mutableStateOf(
            when (metricType) {
                MetricCardType.BMI -> fmtNum(initBmi?.heightCm)
                MetricCardType.BLOOD_PRESSURE -> initBp?.diastolic?.toString().orEmpty()
                MetricCardType.CHOLESTEROL -> fmtNum(initChol?.ldlMgDl)
                MetricCardType.LIVER -> fmtNum(initLiver?.sgpt)
                MetricCardType.KIDNEY -> fmtNum(initKidney?.creatinine)
                MetricCardType.SPO2_TEMP -> fmtNum(initSpo2?.tempCelsius)
                MetricCardType.SLEEP -> initSleep?.let { (it.durationMinutes % 60).toString() }.orEmpty()
                else -> ""
            }
        )
    }
    var f3 by remember(editingId) {
        mutableStateOf(
            when (metricType) {
                MetricCardType.BLOOD_PRESSURE -> initBp?.heartRate?.toString().orEmpty()
                MetricCardType.CHOLESTEROL -> fmtNum(initChol?.hdlMgDl)
                else -> ""
            }
        )
    }
    var f4 by remember(editingId) {
        mutableStateOf(
            when (metricType) {
                MetricCardType.CHOLESTEROL -> fmtNum(initChol?.triglyceridesMgDl)
                else -> ""
            }
        )
    }
    var sugarType by remember(editingId) { mutableStateOf(initBs?.type ?: BloodSugarType.SEWAKTU) }
    var sleepQuality by remember(editingId) { mutableStateOf(initSleep?.quality ?: 3) }
    var recordedAtMs by remember(editingId) {
        mutableStateOf(
            initBmi?.recordedAtMs ?: initBp?.recordedAtMs ?: initBs?.recordedAtMs
                ?: initChol?.recordedAtMs ?: initUric?.recordedAtMs ?: initLiver?.recordedAtMs
                ?: initKidney?.recordedAtMs ?: initHba1c?.recordedAtMs ?: initSpo2?.recordedAtMs
                ?: initSleep?.recordedAtMs ?: initWaist?.recordedAtMs ?: System.currentTimeMillis()
        )
    }
    var notes by remember(editingId) {
        mutableStateOf(
            initBmi?.notes ?: initBp?.notes ?: initBs?.notes
                ?: initChol?.notes ?: initUric?.notes ?: initLiver?.notes
                ?: initKidney?.notes ?: initHba1c?.notes ?: initSpo2?.notes
                ?: initSleep?.notes ?: initWaist?.notes ?: ""
        )
    }
    var errorMsg by remember { mutableStateOf<String?>(null) }

    fun submit() {
        val now = recordedAtMs
        val cleanNote = notes.trim().takeIf { it.isNotEmpty() }
        fun d(s: String) = s.trim().replace(',', '.').toDoubleOrNull()
        fun i(s: String) = s.trim().toIntOrNull()

        val ok = when (metricType) {
            MetricCardType.BMI -> {
                val w = d(f1); val h = d(f2)
                if (w == null || h == null || w < 10 || h < 50) { errorMsg = "Masukkan berat & tinggi yang valid."; false }
                else { db.saveBmiRecord(BmiRecord(id = editingId, weightKg = w, heightCm = h, recordedAtMs = now, notes = cleanNote)); true }
            }
            MetricCardType.BLOOD_PRESSURE -> {
                val s = i(f1); val di = i(f2); val hr = i(f3)
                if (s == null || di == null || s !in 50..280 || di !in 30..180) { errorMsg = "Sistolik 50-280, Diastolik 30-180 mmHg."; false }
                else { db.saveBloodPressureRecord(BloodPressureRecord(id = editingId, systolic = s, diastolic = di, heartRate = hr, recordedAtMs = now, notes = cleanNote)); true }
            }
            MetricCardType.BLOOD_SUGAR -> {
                val v = d(f1)
                if (v == null || v !in 20.0..700.0) { errorMsg = "Masukkan gula darah 20 - 700 mg/dL."; false }
                else { db.saveBloodSugarRecord(BloodSugarRecord(id = editingId, valueMgDl = v, type = sugarType, recordedAtMs = now, notes = cleanNote)); true }
            }
            MetricCardType.CHOLESTEROL -> {
                val t = d(f1)
                if (t == null || t !in 50.0..600.0) { errorMsg = "Kolesterol total wajib diisi (50-600 mg/dL)."; false }
                else { db.saveCholesterolRecord(CholesterolRecord(id = editingId, totalMgDl = t, ldlMgDl = d(f2), hdlMgDl = d(f3), triglyceridesMgDl = d(f4), recordedAtMs = now, notes = cleanNote)); true }
            }
            MetricCardType.URIC_ACID -> {
                val v = d(f1)
                if (v == null || v !in 1.0..20.0) { errorMsg = "Masukkan asam urat 1.0 - 20.0 mg/dL."; false }
                else { db.saveUricAcidRecord(UricAcidRecord(id = editingId, valueMgDl = v, recordedAtMs = now, notes = cleanNote)); true }
            }
            MetricCardType.LIVER -> {
                val s1 = d(f1); val s2 = d(f2)
                if (s1 == null && s2 == null) { errorMsg = "Isi minimal salah satu SGOT atau SGPT."; false }
                else { db.saveLiverRecord(LiverRecord(id = editingId, sgot = s1, sgpt = s2, recordedAtMs = now, notes = cleanNote)); true }
            }
            MetricCardType.KIDNEY -> {
                val u = d(f1); val cr = d(f2)
                if (u == null && cr == null) { errorMsg = "Isi minimal salah satu Ureum atau Kreatinin."; false }
                else { db.saveKidneyRecord(KidneyRecord(id = editingId, ureum = u, creatinine = cr, recordedAtMs = now, notes = cleanNote)); true }
            }
            MetricCardType.HBA1C -> {
                val v = d(f1)
                if (v == null || v !in 3.0..18.0) { errorMsg = "Masukkan nilai HbA1c 3.0 - 18.0%."; false }
                else { db.saveHba1cRecord(Hba1cRecord(id = editingId, valuePercent = v, recordedAtMs = now, notes = cleanNote)); true }
            }
            MetricCardType.SPO2_TEMP -> {
                val s = d(f1); val t = d(f2)
                if (s == null && t == null) { errorMsg = "Isi minimal SpO2 atau Suhu Tubuh."; false }
                else { db.saveSpo2TempRecord(Spo2TempRecord(id = editingId, spo2Percent = s, tempCelsius = t, recordedAtMs = now, notes = cleanNote)); true }
            }
            MetricCardType.SLEEP -> {
                val h = i(f1) ?: 0; val m = i(f2) ?: 0
                val totalMin = h * 60 + m
                if (totalMin < 15) { errorMsg = "Durasi tidur minimal 15 menit."; false }
                else { db.saveSleepRecord(SleepRecord(id = editingId, durationMinutes = totalMin, quality = sleepQuality, recordedAtMs = now, notes = cleanNote)); true }
            }
            MetricCardType.WAIST -> {
                val cm = d(f1)
                if (cm == null || cm !in 40.0..200.0) { errorMsg = "Masukkan lingkar perut 40 - 200 cm."; false }
                else { db.saveWaistRecord(WaistRecord(id = editingId, circumferenceCm = cm, recordedAtMs = now, notes = cleanNote)); true }
            }
        }
        if (ok) onSave()
    }

    OuraFormBottomSheet(
        title = if (editingId != null) "Edit ${metricType.title}" else "Catat ${metricType.title}",
        onDismissRequest = onCancel,
        footer = {
            OuraSecondaryButton("Batal", onClick = onCancel, modifier = Modifier.weight(1f))
            OuraPrimaryButton(
                text = if (editingId != null) "Simpan Perubahan" else "Simpan Catatan",
                onClick = ::submit,
                modifier = Modifier.weight(2f)
            )
        }
    ) {

        when (metricType) {
            MetricCardType.BMI -> {
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    NumField("Berat (kg)", f1, { f1 = it }, "65.0", Modifier.weight(1f))
                    NumField("Tinggi (cm)", f2, { f2 = it }, "170", Modifier.weight(1f))
                }
            }
            MetricCardType.BLOOD_PRESSURE -> {
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    NumField("Sistolik (mmHg)", f1, { f1 = it }, "120", Modifier.weight(1f))
                    NumField("Diastolik (mmHg)", f2, { f2 = it }, "80", Modifier.weight(1f))
                }
                NumField("Detak Jantung / Nadi (bpm, opsional)", f3, { f3 = it }, "72", Modifier.fillMaxWidth())
            }
            MetricCardType.BLOOD_SUGAR -> {
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    BloodSugarType.entries.forEach { t ->
                        val sel = t == sugarType
                        Box(
                            modifier = Modifier
                                .weight(1f)
                                .clip(CircleShape)
                                .background(if (sel) p.stone else p.surfaceAlt)
                                .clickable { sugarType = t }
                                .padding(vertical = 10.dp),
                            contentAlignment = Alignment.Center
                        ) {
                            Text(t.label, fontSize = 12.5.sp, fontWeight = FontWeight.Bold, color = if (sel) p.card else p.textPrimary)
                        }
                    }
                }
                NumField("Kadar Gula Darah (mg/dL)", f1, { f1 = it }, "95", Modifier.fillMaxWidth())
            }
            MetricCardType.CHOLESTEROL -> {
                NumField("Kolesterol Total (mg/dL) *", f1, { f1 = it }, "185", Modifier.fillMaxWidth())
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    NumField("LDL (opsional)", f2, { f2 = it }, "100", Modifier.weight(1f))
                    NumField("HDL (opsional)", f3, { f3 = it }, "55", Modifier.weight(1f))
                }
                NumField("Trigliserida (opsional)", f4, { f4 = it }, "130", Modifier.fillMaxWidth())
            }
            MetricCardType.URIC_ACID -> NumField("Kadar Asam Urat (mg/dL)", f1, { f1 = it }, "5.6", Modifier.fillMaxWidth())
            MetricCardType.LIVER -> Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                NumField("SGOT / AST (U/L)", f1, { f1 = it }, "24", Modifier.weight(1f))
                NumField("SGPT / ALT (U/L)", f2, { f2 = it }, "28", Modifier.weight(1f))
            }
            MetricCardType.KIDNEY -> Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                NumField("Ureum (mg/dL)", f1, { f1 = it }, "28", Modifier.weight(1f))
                NumField("Kreatinin (mg/dL)", f2, { f2 = it }, "0.95", Modifier.weight(1f))
            }
            MetricCardType.HBA1C -> NumField("Nilai HbA1c (%)", f1, { f1 = it }, "5.4", Modifier.fillMaxWidth())
            MetricCardType.SPO2_TEMP -> Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                NumField("SpO2 (%)", f1, { f1 = it }, "98", Modifier.weight(1f))
                NumField("Suhu Tubuh (°C)", f2, { f2 = it }, "36.6", Modifier.weight(1f))
            }
            MetricCardType.SLEEP -> {
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    NumField("Jam Tidur", f1, { f1 = it }, "7", Modifier.weight(1f))
                    NumField("Menit Tambahan", f2, { f2 = it }, "30", Modifier.weight(1f))
                }
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    listOf("Kurang", "Cukup", "Baik", "Sangat Baik").forEachIndexed { idx, lbl ->
                        val sel = sleepQuality == idx + 1
                        Box(
                            modifier = Modifier
                                .weight(1f)
                                .clip(CircleShape)
                                .background(if (sel) p.stone else p.surfaceAlt)
                                .clickable { sleepQuality = idx + 1 }
                                .padding(vertical = 8.dp),
                            contentAlignment = Alignment.Center
                        ) {
                            Text(lbl, fontSize = 11.sp, fontWeight = FontWeight.Bold, color = if (sel) p.card else p.textPrimary)
                        }
                    }
                }
            }
            MetricCardType.WAIST -> NumField("Lingkar Perut (cm)", f1, { f1 = it }, "82.0", Modifier.fillMaxWidth())
        }

        OuraDateTimeRow(
            timestampMs = recordedAtMs,
            onTimestampChange = { recordedAtMs = it }
        )

        QuickNoteChips(notes = notes, onNotesChange = { notes = it })

        OutlinedTextField(
            value = notes,
            onValueChange = { notes = it },
            label = { Text("Catatan (opsional)") },
            shape = RoundedCornerShape(12.dp),
            modifier = Modifier.fillMaxWidth()
        )

        errorMsg?.let { Text(it, color = p.highFg, fontSize = 12.5.sp, fontWeight = FontWeight.SemiBold) }
    }
}

@Composable
private fun NumField(label: String, value: String, onValueChange: (String) -> Unit, hint: String, modifier: Modifier) {
    val p = LocalOuraPalette.current
    OutlinedTextField(
        value = value,
        onValueChange = onValueChange,
        label = { Text(label, fontSize = 12.5.sp) },
        placeholder = { Text(hint) },
        singleLine = true,
        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
        shape = RoundedCornerShape(12.dp),
        colors = OutlinedTextFieldDefaults.colors(focusedBorderColor = p.stone, unfocusedBorderColor = p.border),
        modifier = modifier
    )
}

@Composable
private fun StandardPickerContent(
    metricType: MetricCardType,
    profile: UserProfile,
    onSelected: (UserProfile) -> Unit
) {
    val p = LocalOuraPalette.current
    val options: List<Triple<String, String, () -> UserProfile>> = when (metricType) {
        MetricCardType.BMI -> BmiStandard.entries.map { s -> Triple(s.label, s.citation) { profile.copy(bmiStandard = s) } }
        MetricCardType.BLOOD_PRESSURE -> BpStandard.entries.map { s -> Triple(s.label, s.citation) { profile.copy(bpStandard = s) } }
        MetricCardType.BLOOD_SUGAR -> BloodSugarStandard.entries.map { s -> Triple(s.label, s.citation) { profile.copy(bloodSugarStandard = s) } }
        MetricCardType.CHOLESTEROL -> CholesterolStandard.entries.map { s -> Triple(s.label, s.citation) { profile.copy(cholesterolStandard = s) } }
        MetricCardType.URIC_ACID -> UricAcidStandard.entries.map { s -> Triple(s.label, s.citation) { profile.copy(uricAcidStandard = s) } }
        MetricCardType.LIVER -> LiverStandard.entries.map { s -> Triple(s.label, s.citation) { profile.copy(liverStandard = s) } }
        MetricCardType.KIDNEY -> KidneyStandard.entries.map { s -> Triple(s.label, s.citation) { profile.copy(kidneyStandard = s) } }
        else -> emptyList()
    }
    val currentLabel = when (metricType) {
        MetricCardType.BMI -> profile.bmiStandard.label
        MetricCardType.BLOOD_PRESSURE -> profile.bpStandard.label
        MetricCardType.BLOOD_SUGAR -> profile.bloodSugarStandard.label
        MetricCardType.CHOLESTEROL -> profile.cholesterolStandard.label
        MetricCardType.URIC_ACID -> profile.uricAcidStandard.label
        MetricCardType.LIVER -> profile.liverStandard.label
        MetricCardType.KIDNEY -> profile.kidneyStandard.label
        else -> ""
    }
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .navigationBarsPadding()
            .padding(horizontal = 20.dp, vertical = 12.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp)
    ) {
        Text("Pilih Standar Rujukan", style = OuraText.editorial(p.textPrimary, 20.sp))
        options.forEach { (lbl, cite, builder) ->
            val sel = lbl == currentLabel
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(16.dp))
                    .background(if (sel) p.card else p.surfaceAlt)
                    .border(if (sel) 1.6.dp else p.borderWidth, if (sel) p.stone else p.border, RoundedCornerShape(16.dp))
                    .clickable { onSelected(builder()) }
                    .padding(14.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Icon(
                    if (sel) Icons.Rounded.RadioButtonChecked else Icons.Rounded.RadioButtonUnchecked,
                    contentDescription = null,
                    tint = if (sel) p.stone else p.textMuted
                )
                Spacer(Modifier.width(10.dp))
                Column {
                    Text(lbl, fontSize = 13.5.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                    Text(cite, fontSize = 11.5.sp, color = p.textSecondary)
                }
            }
        }
        Spacer(Modifier.height(10.dp))
    }
}
