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
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import id.catatsehat.catat_sehat.CatatSehatWidgetProvider
import id.catatsehat.catat_sehat.data.DatabaseHelper
import id.catatsehat.catat_sehat.data.NotificationService
import id.catatsehat.catat_sehat.models.MedicationSchedule
import id.catatsehat.catat_sehat.models.PrnMedicationLog
import id.catatsehat.catat_sehat.ui.components.*
import id.catatsehat.catat_sehat.ui.theme.LocalOuraPalette
import id.catatsehat.catat_sehat.ui.theme.OuraText
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.util.Calendar
import java.util.Locale
import java.util.TimeZone

private data class MedHistoryEntry(
    val id: Int?,
    val isRoutine: Boolean,
    val takenAtMs: Long,
    val title: String,
    val subtitle: String
)

private fun formatHistoryDateHeader(date: LocalDate, sampleMs: Long): String {
    val today = LocalDate.now()
    val short = Formatters.shortDate(sampleMs)
    return when (date) {
        today -> "HARI INI · ${short.uppercase(Locale.forLanguageTag("id-ID"))}"
        today.minusDays(1) -> "KEMARIN · ${short.uppercase(Locale.forLanguageTag("id-ID"))}"
        else -> short.uppercase(Locale.forLanguageTag("id-ID"))
    }
}

@OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)
@Composable
fun MedicationTabContent(
    dayKey: String = DatabaseHelper.formatDateKey(),
    externalRefreshTick: Int = 0,
    isRefreshing: Boolean = false,
    onRefresh: () -> Unit = {},
    onDataChanged: () -> Unit,
    onMessage: (String) -> Unit
) {
    val ctx = LocalContext.current
    val db = remember { DatabaseHelper.getInstance(ctx) }
    val p = LocalOuraPalette.current
    val haptic = LocalHapticFeedback.current
    val pullState = rememberPullToRefreshState()

    var refreshKey by remember { mutableStateOf(0) }
    var tabIndex by remember { mutableStateOf(0) } // 0=Hari Ini, 1=Jadwal, 2=Riwayat
    var showAddSchedule by remember { mutableStateOf(false) }
    var editingSchedule by remember { mutableStateOf<MedicationSchedule?>(null) }
    var deleteScheduleCandidate by remember { mutableStateOf<MedicationSchedule?>(null) }
    var deleteScheduleAlsoLogs by remember { mutableStateOf(false) }
    var showAddPrn by remember { mutableStateOf(false) }
    var selectedHistory by remember { mutableStateOf<MedHistoryEntry?>(null) }
    var editingHistoryTime by remember { mutableStateOf<MedHistoryEntry?>(null) }
    var deletingHistory by remember { mutableStateOf<MedHistoryEntry?>(null) }

    val todayKey = remember(dayKey, refreshKey, externalRefreshTick) { DatabaseHelper.formatDateKey() }
    val schedules = remember(refreshKey, todayKey, externalRefreshTick) { db.getMedicationSchedules() }
    val todayLogs = remember(refreshKey, todayKey, externalRefreshTick) { db.getMedicationLogs(todayKey) }
    val allLogs = remember(refreshKey, todayKey, externalRefreshTick) { db.getMedicationLogs(null, 150) }
    val prnLogs = remember(refreshKey, todayKey, externalRefreshTick) { db.getPrnMedicationLogs(150) }

    val activeToday = schedules.filter { it.isActiveOnDate() }
    val todaySlots = activeToday.flatMap { s -> s.times.map { t -> s to t } }.sortedBy { it.second }
    val takenKeys = todayLogs.map { "${it.scheduleId}|${it.scheduledTime}" }.toSet()
    val groupedHistory = remember(todayKey, schedules, allLogs, prnLogs) {
        val zone = ZoneId.systemDefault()
        val schedById = schedules.mapNotNull { s -> s.id?.let { it to s } }.toMap()
        val combined = (allLogs.map { log ->
            val dosage = schedById[log.scheduleId]?.dosage?.takeIf { it.isNotBlank() }
            val sub = listOfNotNull(
                log.scheduledTime.takeIf { it.isNotBlank() }?.let { "Jadwal $it" },
                dosage
            ).joinToString(" · ").ifBlank { "Obat rutin" }
            MedHistoryEntry(
                id = log.id,
                isRoutine = true,
                takenAtMs = log.takenAtMs,
                title = log.medicationName,
                subtitle = sub
            )
        } + prnLogs.map { prn ->
            val sub = listOfNotNull(
                prn.dosage.takeIf { it.isNotBlank() },
                prn.reason.takeIf { it.isNotBlank() } ?: prn.form.takeIf { it.isNotBlank() }
            ).joinToString(" · ").ifBlank { "Sesuai kebutuhan" }
            MedHistoryEntry(
                id = prn.id,
                isRoutine = false,
                takenAtMs = prn.takenAtMs,
                title = prn.medicationName,
                subtitle = sub
            )
        }).sortedByDescending { it.takenAtMs }
        combined.groupBy { entry ->
            Instant.ofEpochMilli(entry.takenAtMs).atZone(zone).toLocalDate()
        }.entries.sortedByDescending { it.key }
    }

    Column(modifier = Modifier.fillMaxSize().background(p.canvas)) {
        // Clean editorial header (actions moved to bottom thumb-zone like v1.5.4)
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp, vertical = 14.dp)
        ) {
            Text("Pengingat Obat", style = OuraText.editorial(p.textPrimary, 22.sp))
        }

        // Oura Ink/Stone Sub Tabs
        Row(modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp)) {
            listOf("Hari Ini", "Jadwal", "Riwayat").forEachIndexed { idx, label ->
                val active = tabIndex == idx
                Column(
                    modifier = Modifier.weight(1f).clickable { tabIndex = idx },
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Text(
                        label,
                        fontSize = 13.5.sp,
                        fontWeight = if (active) FontWeight.Bold else FontWeight.Medium,
                        color = if (active) p.textPrimary else p.textMuted,
                        modifier = Modifier.padding(vertical = 10.dp)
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

        PullToRefreshBox(
            isRefreshing = isRefreshing,
            onRefresh = {
                haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                refreshKey++
                onRefresh()
            },
            state = pullState,
            modifier = Modifier.weight(1f).fillMaxWidth(),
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
                modifier = Modifier.fillMaxSize(),
                contentPadding = PaddingValues(16.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
            when (tabIndex) {
                0 -> {
                    if (todaySlots.isEmpty()) {
                        item {
                            EditorialEmptyState(
                                icon = Icons.Outlined.Medication,
                                title = "Belum ada jadwal obat hari ini",
                                subtitle = "Tambahkan jadwal obat rutin agar Catat Sehat dapat mengingatkan tepat waktu.",
                                actionLabel = "Tambah Jadwal",
                                onAction = { showAddSchedule = true }
                            )
                        }
                    } else {
                        val takenCount = todaySlots.count { "${it.first.id}|${it.second}" in takenKeys }
                        item {
                            OuraCard {
                                Row(
                                    modifier = Modifier.fillMaxWidth(),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Text("Kepatuhan Hari Ini", fontSize = 13.5.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                                    Text("$takenCount / ${todaySlots.size} dosis", style = OuraText.metricValue(p.normalFg, 14.sp))
                                }
                                Spacer(Modifier.height(10.dp))
                                LinearProgressIndicator(
                                    progress = { if (todaySlots.isEmpty()) 0f else takenCount.toFloat() / todaySlots.size },
                                    color = p.normalFg,
                                    trackColor = p.surfaceAlt,
                                    modifier = Modifier.fillMaxWidth().height(8.dp).clip(CircleShape)
                                )
                            }
                        }

                        items(todaySlots) { (sched, time) ->
                            val isTaken = "${sched.id}|$time" in takenKeys
                            OuraCard(contentPadding = PaddingValues(14.dp)) {
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    Box(
                                        modifier = Modifier
                                            .clip(RoundedCornerShape(10.dp))
                                            .background(if (isTaken) p.normalBg else p.surfaceAlt)
                                            .border(p.borderWidth, if (isTaken) p.normalFg.copy(alpha = 0.3f) else p.border, RoundedCornerShape(10.dp))
                                            .padding(horizontal = 10.dp, vertical = 7.dp)
                                    ) {
                                        Text(time, style = OuraText.metricValue(if (isTaken) p.normalFg else p.textPrimary, 13.sp))
                                    }
                                    Spacer(Modifier.width(12.dp))
                                    Column(modifier = Modifier.weight(1f)) {
                                        Text("${sched.name} ${sched.dosage}", fontSize = 14.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                                        val progress = sched.dayProgressLabel()
                                        Text(
                                            listOfNotNull(sched.rule, progress, sched.stockCount?.let { "Sisa $it ${sched.form.lowercase()}" }).joinToString(" · "),
                                            fontSize = 12.sp,
                                            color = if (sched.isLowStock) p.riskFg else p.textMuted
                                        )
                                    }
                                    Spacer(Modifier.width(8.dp))
                                    if (isTaken) {
                                        OuraSecondaryButton(
                                            text = "Sudah",
                                            tint = p.normalFg,
                                            onClick = {
                                                db.toggleMedicationTaken(sched, time, todayKey)
                                                refreshKey++
                                                CatatSehatWidgetProvider.pushSnapshotFromDb(ctx)
                                                onDataChanged()
                                            }
                                        )
                                    } else {
                                        Button(
                                            onClick = {
                                                val res = db.toggleMedicationTaken(sched, time, todayKey)
                                                if (res.taken && res.isLowStock && res.remainingStock != null) {
                                                    NotificationService.showLowStockAlert(ctx, sched, res.remainingStock)
                                                    onMessage("Stok ${sched.name} tersisa ${res.remainingStock}.")
                                                }
                                                refreshKey++
                                                CatatSehatWidgetProvider.pushSnapshotFromDb(ctx)
                                                onDataChanged()
                                            },
                                            shape = CircleShape,
                                            colors = ButtonDefaults.buttonColors(containerColor = p.primary, contentColor = p.onPrimary),
                                            contentPadding = PaddingValues(horizontal = 14.dp, vertical = 8.dp),
                                            modifier = Modifier.heightIn(min = 40.dp)
                                        ) {
                                            Text("Minum", fontSize = 12.5.sp, fontWeight = FontWeight.SemiBold)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                1 -> {
                    if (schedules.isEmpty()) {
                        item {
                            EditorialEmptyState(
                                icon = Icons.Outlined.Schedule,
                                title = "Belum ada jadwal tersimpan",
                                subtitle = "Atur jadwal obat rutin atau durasi terbatas seperti antibiotik 5 hari.",
                                actionLabel = "Tambah Jadwal",
                                onAction = { showAddSchedule = true }
                            )
                        }
                    } else {
                        items(schedules, key = { it.id ?: 0 }) { s ->
                            OuraCard {
                                Row(verticalAlignment = Alignment.CenterVertically) {
                                    Column(modifier = Modifier.weight(1f)) {
                                        Text("${s.name} ${s.dosage}", fontSize = 15.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                                        Text("${s.form} · ${s.rule} · Jam: ${s.times.joinToString(", ")}", fontSize = 12.sp, color = p.textSecondary)
                                        s.dayProgressLabel()?.let { Text(it, fontSize = 11.5.sp, fontWeight = FontWeight.SemiBold, color = p.stone) }
                                        s.stockCount?.let {
                                            Text(
                                                "Stok tersisa: $it ${s.form.lowercase()}",
                                                fontSize = 12.sp,
                                                fontWeight = FontWeight.SemiBold,
                                                color = if (s.isLowStock) p.highFg else p.textMuted
                                            )
                                        }
                                    }
                                    Switch(
                                        checked = s.active,
                                        onCheckedChange = { next ->
                                            db.saveMedicationSchedule(s.copy(active = next))
                                            NotificationService.syncAllReminders(ctx)
                                            CatatSehatWidgetProvider.pushSnapshotFromDb(ctx)
                                            refreshKey++
                                            onDataChanged()
                                        }
                                    )
                                }
                                Spacer(Modifier.height(8.dp))
                                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                                    TextButton(onClick = {
                                        editingSchedule = s
                                        showAddSchedule = true
                                    }) {
                                        Text("Edit", color = p.primary, fontWeight = FontWeight.Bold, fontSize = 12.5.sp)
                                    }
                                    if (s.active) {
                                        TextButton(onClick = {
                                            db.saveMedicationSchedule(s.copy(active = false))
                                            NotificationService.syncAllReminders(ctx)
                                            CatatSehatWidgetProvider.pushSnapshotFromDb(ctx)
                                            refreshKey++
                                            onDataChanged()
                                            onMessage("Jadwal ${s.name} ditandai selesai.")
                                        }) {
                                            Text("Tandai Selesai", color = p.stone, fontWeight = FontWeight.Bold, fontSize = 12.5.sp)
                                        }
                                    }
                                    TextButton(onClick = {
                                        deleteScheduleAlsoLogs = false
                                        deleteScheduleCandidate = s
                                    }) {
                                        Text("Hapus", color = p.highFg, fontWeight = FontWeight.Bold, fontSize = 12.5.sp)
                                    }
                                }
                            }
                        }
                    }
                }

                2 -> {
                    if (groupedHistory.isEmpty()) {
                        item {
                            EditorialEmptyState(
                                icon = Icons.Outlined.History,
                                title = "Belum ada riwayat minum obat",
                                subtitle = "Setiap obat rutin atau insidental yang Anda catat akan muncul kronologis di sini."
                            )
                        }
                    } else {
                        items(groupedHistory, key = { it.key.toString() }) { (date, entries) ->
                            Column(
                                modifier = Modifier.fillMaxWidth(),
                                verticalArrangement = Arrangement.spacedBy(8.dp)
                            ) {
                                Row(
                                    modifier = Modifier.fillMaxWidth().padding(horizontal = 4.dp),
                                    horizontalArrangement = Arrangement.SpaceBetween,
                                    verticalAlignment = Alignment.CenterVertically
                                ) {
                                    Text(
                                        formatHistoryDateHeader(date, entries.first().takenAtMs),
                                        style = OuraText.eyebrow(p.textMuted)
                                    )
                                    Text(
                                        "${entries.size} catatan",
                                        style = OuraText.metricValue(p.textMuted, 11.5.sp, FontWeight.Medium)
                                    )
                                }
                                OuraCard(contentPadding = PaddingValues(0.dp)) {
                                    entries.forEachIndexed { idx, entry ->
                                        val pillBg = if (entry.isRoutine) p.normalBg else p.riskBg
                                        val pillFg = if (entry.isRoutine) p.normalFg else p.riskFg
                                        Row(
                                            modifier = Modifier
                                                .fillMaxWidth()
                                                .clickable { selectedHistory = entry }
                                                .padding(horizontal = 14.dp, vertical = 12.dp),
                                            verticalAlignment = Alignment.CenterVertically
                                        ) {
                                            Box(
                                                modifier = Modifier
                                                    .clip(RoundedCornerShape(10.dp))
                                                    .background(pillBg)
                                                    .padding(horizontal = 10.dp, vertical = 6.dp)
                                            ) {
                                                Text(
                                                    Formatters.timeOnly(entry.takenAtMs),
                                                    style = OuraText.metricValue(pillFg, 12.5.sp, FontWeight.Bold)
                                                )
                                            }
                                            Spacer(Modifier.width(12.dp))
                                            Column(modifier = Modifier.weight(1f)) {
                                                Text(
                                                    entry.title,
                                                    fontSize = 14.sp,
                                                    lineHeight = 18.sp,
                                                    fontWeight = FontWeight.Bold,
                                                    color = p.textPrimary,
                                                    maxLines = 2
                                                )
                                                Spacer(Modifier.height(1.dp))
                                                Text(
                                                    entry.subtitle,
                                                    fontSize = 12.sp,
                                                    lineHeight = 16.sp,
                                                    color = p.textMuted,
                                                    maxLines = 2
                                                )
                                            }
                                            Spacer(Modifier.width(8.dp))
                                            Box(
                                                modifier = Modifier
                                                    .clip(CircleShape)
                                                    .background(pillBg)
                                                    .padding(horizontal = 9.dp, vertical = 4.dp)
                                            ) {
                                                Text(
                                                    if (entry.isRoutine) "Rutin" else "Insidental",
                                                    fontSize = 11.sp,
                                                    fontWeight = FontWeight.Bold,
                                                    color = pillFg
                                                )
                                            }
                                        }
                                        if (idx < entries.lastIndex) {
                                            HorizontalDivider(color = p.border, thickness = p.borderWidth)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        }

        // Bottom Action Bar (like v1.5.4: Catat Obat + Tambah Jadwal in thumb zone)
        HorizontalDivider(color = p.border, thickness = p.borderWidth)
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .background(p.canvas)
                .padding(horizontal = 16.dp, vertical = 10.dp),
            horizontalArrangement = Arrangement.spacedBy(10.dp)
        ) {
            OuraSecondaryButton(
                text = "Catat Obat",
                icon = Icons.Outlined.Medication,
                onClick = { showAddPrn = true },
                modifier = Modifier.weight(1f)
            )
            OuraPrimaryButton(
                text = "Tambah Jadwal",
                icon = Icons.Rounded.Add,
                onClick = {
                    editingSchedule = null
                    showAddSchedule = true
                },
                modifier = Modifier.weight(1.2f)
            )
        }
    }

    // Delete Schedule Confirmation Dialog (keeps history intact by default, optional delete logs)
    deleteScheduleCandidate?.let { sched ->
        AlertDialog(
            onDismissRequest = { deleteScheduleCandidate = null },
            title = { Text("Hapus Jadwal Obat?") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Text(
                        "Jadwal \"${sched.name}\" akan dihapus. Secara default, riwayat minum obat sebelumnya tetap disimpan.",
                        fontSize = 13.5.sp
                    )
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clickable { deleteScheduleAlsoLogs = !deleteScheduleAlsoLogs },
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Checkbox(
                            checked = deleteScheduleAlsoLogs,
                            onCheckedChange = { deleteScheduleAlsoLogs = it }
                        )
                        Text("Ikut hapus seluruh riwayat minum obat ini", fontSize = 12.5.sp)
                    }
                }
            },
            confirmButton = {
                Button(
                    onClick = {
                        sched.id?.let { db.deleteMedicationSchedule(it, deleteLogs = deleteScheduleAlsoLogs) }
                        NotificationService.syncAllReminders(ctx)
                        CatatSehatWidgetProvider.pushSnapshotFromDb(ctx)
                        deleteScheduleCandidate = null
                        refreshKey++
                        onDataChanged()
                        onMessage("Jadwal ${sched.name} dihapus.")
                    },
                    colors = ButtonDefaults.buttonColors(containerColor = p.highFg, contentColor = p.card)
                ) { Text("Hapus") }
            },
            dismissButton = {
                TextButton(onClick = { deleteScheduleCandidate = null }) { Text("Batal") }
            }
        )
    }

    // Modal Bottom Sheet: Add or Edit Routine Schedule (form/unit, start date, limited duration, TimePicker chips)
    if (showAddSchedule) {
        val editTarget = editingSchedule
        val formOptions = listOf("Tablet", "Kapsul", "Sirup", "Tetes", "Injeksi", "Lainnya")
        var name by remember(editTarget?.id) { mutableStateOf(editTarget?.name ?: "") }
        var dosage by remember(editTarget?.id) { mutableStateOf(editTarget?.dosage ?: "1") }
        var form by remember(editTarget?.id) { mutableStateOf(editTarget?.form ?: "Tablet") }
        var rule by remember(editTarget?.id) { mutableStateOf(editTarget?.rule ?: "Sesudah Makan") }
        var times by remember(editTarget?.id) { mutableStateOf(editTarget?.times?.ifEmpty { listOf("07:00", "19:00") } ?: listOf("07:00", "19:00")) }
        var editingTimeIndex by remember { mutableStateOf<Int?>(null) } // null = closed, -1 = adding new
        var stockStr by remember(editTarget?.id) { mutableStateOf(editTarget?.stockCount?.toString() ?: "") }
        var isLimited by remember(editTarget?.id) { mutableStateOf(editTarget?.isLimitedDuration == true) }
        var startDate by remember(editTarget?.id) { mutableStateOf(editTarget?.effectiveStartDate() ?: LocalDate.now()) }
        var pickingStartDate by remember { mutableStateOf(false) }
        var durationStr by remember(editTarget?.id) { mutableStateOf(editTarget?.durationDays?.toString() ?: "5") }

        OuraFormBottomSheet(
            title = if (editTarget != null) "Edit Jadwal Obat" else "Tambah Jadwal Obat Rutin",
            onDismissRequest = {
                showAddSchedule = false
                editingSchedule = null
            },
            footer = {
                OuraSecondaryButton(
                    "Batal",
                    onClick = {
                        showAddSchedule = false
                        editingSchedule = null
                    },
                    modifier = Modifier.weight(1f)
                )
                OuraPrimaryButton(
                    text = if (editTarget != null) "Simpan Perubahan" else "Simpan Jadwal",
                    onClick = {
                        if (name.trim().isNotEmpty()) {
                            val dur = if (isLimited) durationStr.trim().toIntOrNull()?.takeIf { it > 0 } else null
                            db.saveMedicationSchedule(
                                MedicationSchedule(
                                    id = editTarget?.id,
                                    profileId = editTarget?.profileId,
                                    name = name.trim(),
                                    dosage = dosage.trim().ifEmpty { "1" },
                                    form = form,
                                    rule = rule,
                                    times = times.distinct().sorted().ifEmpty { listOf("08:00") },
                                    active = editTarget?.active ?: true,
                                    notes = editTarget?.notes,
                                    stockCount = stockStr.trim().toIntOrNull(),
                                    dosePerIntake = editTarget?.dosePerIntake ?: 1,
                                    lowStockThreshold = editTarget?.lowStockThreshold ?: 5,
                                    startDateIso = if (dur != null) startDate.toString() else null,
                                    durationDays = dur,
                                    createdAtMs = editTarget?.createdAtMs ?: System.currentTimeMillis()
                                )
                            )
                            NotificationService.syncAllReminders(ctx)
                            CatatSehatWidgetProvider.pushSnapshotFromDb(ctx)
                            showAddSchedule = false
                            editingSchedule = null
                            refreshKey++
                            onDataChanged()
                            onMessage(if (editTarget != null) "Jadwal obat diperbarui." else "Jadwal obat ditambahkan.")
                        }
                    },
                    modifier = Modifier.weight(2f)
                )
            }
        ) {
            OutlinedTextField(value = name, onValueChange = { name = it }, label = { Text("Nama & Kekuatan Obat") }, placeholder = { Text("Misal: Amlodipine 5 mg") }, singleLine = true, modifier = Modifier.fillMaxWidth())
            OutlinedTextField(value = dosage, onValueChange = { dosage = it }, label = { Text("Jumlah Minum") }, placeholder = { Text("Misal: 1, 0.5, 5 ml") }, singleLine = true, modifier = Modifier.fillMaxWidth())

            Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Text("Bentuk / Satuan", fontSize = 12.5.sp, fontWeight = FontWeight.SemiBold, color = p.textSecondary)
                FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    formOptions.forEach { opt ->
                        val sel = opt == form
                        Box(
                            modifier = Modifier
                                .clip(CircleShape)
                                .background(if (sel) p.stone else p.surfaceAlt)
                                .border(p.borderWidth, if (sel) p.stone else p.border, CircleShape)
                                .clickable { form = opt }
                                .padding(horizontal = 12.dp, vertical = 7.dp)
                        ) {
                            Text(opt, fontSize = 12.sp, fontWeight = FontWeight.Bold, color = if (sel) p.card else p.textPrimary)
                        }
                    }
                }
            }

            Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Text("Aturan Minum", fontSize = 12.5.sp, fontWeight = FontWeight.SemiBold, color = p.textSecondary)
                FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                    listOf("Sebelum Makan", "Sesudah Makan", "Bebas").forEach { r ->
                        val sel = r == rule
                        Box(
                            modifier = Modifier
                                .clip(CircleShape)
                                .background(if (sel) p.stone else p.surfaceAlt)
                                .border(p.borderWidth, if (sel) p.stone else p.border, CircleShape)
                                .clickable { rule = r }
                                .padding(horizontal = 13.dp, vertical = 8.dp),
                            contentAlignment = Alignment.Center
                        ) { Text(r, fontSize = 12.sp, fontWeight = FontWeight.Bold, color = if (sel) p.card else p.textPrimary) }
                    }
                }
            }

            // Interactive Time Picker Chips
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("Jam Minum (ketuk untuk ubah)", fontSize = 12.5.sp, fontWeight = FontWeight.SemiBold, color = p.textSecondary)
                FlowRow(
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    times.forEachIndexed { idx, t ->
                        Row(
                            modifier = Modifier
                                .clip(CircleShape)
                                .background(p.surfaceAlt)
                                .border(p.borderWidth, p.border, CircleShape)
                                .clickable { editingTimeIndex = idx }
                                .padding(start = 12.dp, end = if (times.size > 1) 6.dp else 12.dp, top = 8.dp, bottom = 8.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Icon(Icons.Outlined.AccessTime, contentDescription = null, tint = p.stone, modifier = Modifier.size(15.dp))
                            Spacer(Modifier.width(5.dp))
                            Text(t, style = OuraText.metricValue(p.textPrimary, 13.5.sp))
                            if (times.size > 1) {
                                Spacer(Modifier.width(4.dp))
                                Icon(
                                    Icons.Rounded.Close,
                                    contentDescription = "Hapus jam $t",
                                    tint = p.textMuted,
                                    modifier = Modifier
                                        .size(18.dp)
                                        .clip(CircleShape)
                                        .clickable { times = times.filterIndexed { i, _ -> i != idx } }
                                )
                            }
                        }
                    }
                    Row(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(p.card)
                            .border(p.borderWidth, p.stone, CircleShape)
                            .clickable { editingTimeIndex = -1 }
                            .padding(horizontal = 12.dp, vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Icon(Icons.Rounded.Add, contentDescription = null, tint = p.stone, modifier = Modifier.size(16.dp))
                        Spacer(Modifier.width(4.dp))
                        Text("Tambah Jam", fontSize = 12.5.sp, fontWeight = FontWeight.Bold, color = p.stone)
                    }
                }
            }

            // Duration mode: Rutin vs Durasi Terbatas
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("Lama Konsumsi", fontSize = 12.5.sp, fontWeight = FontWeight.SemiBold, color = p.textSecondary)
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    listOf(false to "Rutin Terus", true to "Durasi Terbatas").forEach { (lim, lbl) ->
                        val sel = isLimited == lim
                        Box(
                            modifier = Modifier
                                .weight(1f)
                                .clip(CircleShape)
                                .background(if (sel) p.stone else p.surfaceAlt)
                                .clickable { isLimited = lim }
                                .padding(vertical = 9.dp),
                            contentAlignment = Alignment.Center
                        ) { Text(lbl, fontSize = 12.sp, fontWeight = FontWeight.Bold, color = if (sel) p.card else p.textPrimary) }
                    }
                }
                if (isLimited) {
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
                        Column(
                            modifier = Modifier
                                .weight(1f)
                                .clip(RoundedCornerShape(12.dp))
                                .background(p.surfaceAlt)
                                .border(p.borderWidth, p.border, RoundedCornerShape(12.dp))
                                .clickable { pickingStartDate = true }
                                .padding(horizontal = 12.dp, vertical = 10.dp)
                        ) {
                            Text("Tanggal Mulai", fontSize = 11.sp, color = p.textMuted)
                            val startMs = startDate.atStartOfDay(ZoneId.systemDefault()).toInstant().toEpochMilli()
                            Text(Formatters.shortDate(startMs), fontSize = 13.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                        }
                        OutlinedTextField(
                            value = durationStr,
                            onValueChange = { durationStr = it },
                            label = { Text("Jumlah Hari") },
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                            singleLine = true,
                            modifier = Modifier.weight(1f)
                        )
                    }
                    Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        listOf("3", "5", "7", "14").forEach { preset ->
                            val sel = durationStr.trim() == preset
                            Box(
                                modifier = Modifier
                                    .weight(1f)
                                    .clip(CircleShape)
                                    .background(if (sel) p.stone else p.surfaceAlt)
                                    .clickable { durationStr = preset }
                                    .padding(vertical = 6.dp),
                                contentAlignment = Alignment.Center
                            ) { Text("$preset hr", fontSize = 11.5.sp, fontWeight = FontWeight.Bold, color = if (sel) p.card else p.textPrimary) }
                        }
                    }
                }
            }

            OutlinedTextField(
                value = stockStr,
                onValueChange = { stockStr = it },
                label = { Text("Stok Tersedia (opsional, dalam ${form.lowercase()})") },
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                singleLine = true,
                modifier = Modifier.fillMaxWidth()
            )
        }

        if (pickingStartDate) {
            val initUtcMs = startDate.atStartOfDay(ZoneId.of("UTC")).toInstant().toEpochMilli()
            val dpState = rememberDatePickerState(initialSelectedDateMillis = initUtcMs)
            DatePickerDialog(
                onDismissRequest = { pickingStartDate = false },
                confirmButton = {
                    TextButton(onClick = {
                        dpState.selectedDateMillis?.let { utcMs ->
                            val cal = Calendar.getInstance(TimeZone.getTimeZone("UTC")).apply { timeInMillis = utcMs }
                            startDate = LocalDate.of(cal.get(Calendar.YEAR), cal.get(Calendar.MONTH) + 1, cal.get(Calendar.DAY_OF_MONTH))
                        }
                        pickingStartDate = false
                    }) { Text("Pilih") }
                },
                dismissButton = { TextButton(onClick = { pickingStartDate = false }) { Text("Batal") } }
            ) {
                DatePicker(state = dpState)
            }
        }

        editingTimeIndex?.let { idx ->
            val cur = if (idx in times.indices) times[idx] else "12:00"
            val parts = cur.split(":")
            val initH = parts.getOrNull(0)?.toIntOrNull() ?: 8
            val initM = parts.getOrNull(1)?.toIntOrNull() ?: 0
            OuraTimePickerDialog(
                initialHour = initH,
                initialMinute = initM,
                title = if (idx < 0) "Tambah Jam Minum" else "Ubah Jam Minum",
                onDismiss = { editingTimeIndex = null },
                onConfirm = { h, m ->
                    val formatted = String.format(Locale.US, "%02d:%02d", h, m)
                    times = if (idx < 0) {
                        (times + formatted).distinct().sorted()
                    } else {
                        times.mapIndexed { i, old -> if (i == idx) formatted else old }.distinct().sorted()
                    }
                    editingTimeIndex = null
                }
            )
        }
    }

    // Modal Bottom Sheet: Catat Obat (PRN / Insidental) keyboard-safe with Form/Unit & Date & Time Picker
    if (showAddPrn) {
        val prnForms = listOf("Tablet", "Kapsul", "Sirup", "Tetes", "Lainnya")
        var name by remember { mutableStateOf("") }
        var dosage by remember { mutableStateOf("1") }
        var form by remember { mutableStateOf("Tablet") }
        var reason by remember { mutableStateOf("") }
        var takenAtMs by remember { mutableStateOf(System.currentTimeMillis()) }
        val recentNames = remember(prnLogs) { prnLogs.map { it.medicationName }.distinct() }
        val suggestions = remember(name, recentNames) {
            val q = name.trim().lowercase()
            if (q.isEmpty()) emptyList() else recentNames.filter { it.lowercase().contains(q) && !it.equals(name.trim(), true) }.take(3)
        }

        OuraFormBottomSheet(
            title = "Catat Obat (Sesuai Kebutuhan)",
            onDismissRequest = { showAddPrn = false },
            footer = {
                OuraSecondaryButton("Batal", onClick = { showAddPrn = false }, modifier = Modifier.weight(1f))
                OuraPrimaryButton(
                    text = "Simpan",
                    onClick = {
                        if (name.trim().isNotEmpty()) {
                            val dKey = Instant.ofEpochMilli(takenAtMs).atZone(ZoneId.systemDefault()).toLocalDate().toString()
                            db.savePrnMedicationLog(
                                PrnMedicationLog(
                                    medicationName = name.trim(),
                                    dosage = dosage.trim().ifEmpty { "1" },
                                    form = form,
                                    reason = reason.trim(),
                                    dateKey = dKey,
                                    takenAtMs = takenAtMs
                                )
                            )
                            showAddPrn = false
                            refreshKey++
                            onDataChanged()
                            onMessage("Catatan obat berhasil disimpan.")
                        }
                    },
                    modifier = Modifier.weight(2f)
                )
            }
        ) {
            OutlinedTextField(value = name, onValueChange = { name = it }, label = { Text("Nama & Kekuatan Obat") }, placeholder = { Text("Misal: Parasetamol 500 mg") }, singleLine = true, modifier = Modifier.fillMaxWidth())
            if (suggestions.isNotEmpty()) {
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    suggestions.forEach { s ->
                        Box(
                            modifier = Modifier
                                .clip(CircleShape)
                                .background(p.surfaceAlt)
                                .clickable {
                                    name = s
                                    prnLogs.firstOrNull { it.medicationName == s }?.let { prev ->
                                        if (prev.dosage.isNotBlank()) dosage = prev.dosage
                                        if (prev.form.isNotBlank()) form = prev.form
                                    }
                                }
                                .padding(horizontal = 10.dp, vertical = 6.dp)
                        ) { Text(s, fontSize = 12.sp, color = p.stone, fontWeight = FontWeight.SemiBold) }
                    }
                }
            }
            OutlinedTextField(value = dosage, onValueChange = { dosage = it }, label = { Text("Jumlah Minum") }, placeholder = { Text("Misal: 1, 0.5, 5 ml") }, singleLine = true, modifier = Modifier.fillMaxWidth())
            FlowRow(horizontalArrangement = Arrangement.spacedBy(6.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                prnForms.forEach { opt ->
                    val sel = opt == form
                    Box(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(if (sel) p.stone else p.surfaceAlt)
                            .border(p.borderWidth, if (sel) p.stone else p.border, CircleShape)
                            .clickable { form = opt }
                            .padding(horizontal = 11.dp, vertical = 6.dp)
                    ) { Text(opt, fontSize = 11.5.sp, fontWeight = FontWeight.Bold, color = if (sel) p.card else p.textPrimary) }
                }
            }
            OutlinedTextField(value = reason, onValueChange = { reason = it }, label = { Text("Keluhan / Alasan (misal: Sakit kepala)") }, singleLine = true, modifier = Modifier.fillMaxWidth())
            OuraDateTimeRow(
                timestampMs = takenAtMs,
                onTimestampChange = { takenAtMs = it },
                dateLabel = "Tanggal Minum",
                timeLabel = "Jam Minum"
            )
        }
    }

    // Action Sheet for Tapped Medication History Row (Edit Time / Delete)
    selectedHistory?.let { entry ->
        val actionSheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
        ModalBottomSheet(
            onDismissRequest = { selectedHistory = null },
            sheetState = actionSheetState,
            containerColor = p.card,
            shape = RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp)
        ) {
            Column(
                modifier = Modifier.fillMaxWidth().navigationBarsPadding().padding(horizontal = 20.dp, vertical = 10.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Text(entry.title, style = OuraText.editorial(p.textPrimary, 20.sp))
                Text(
                    "${entry.subtitle} · Diminum ${Formatters.dateTime(entry.takenAtMs)}",
                    fontSize = 12.5.sp,
                    color = p.textSecondary
                )
                Row(
                    horizontalArrangement = Arrangement.spacedBy(10.dp),
                    modifier = Modifier.fillMaxWidth().padding(bottom = 12.dp)
                ) {
                    OuraSecondaryButton(
                        text = "Ubah Jam",
                        icon = Icons.Outlined.AccessTime,
                        onClick = {
                            selectedHistory = null
                            editingHistoryTime = entry
                        },
                        modifier = Modifier.weight(1f)
                    )
                    OuraSecondaryButton(
                        text = "Hapus",
                        icon = Icons.Outlined.DeleteOutline,
                        tint = p.highFg,
                        onClick = {
                            selectedHistory = null
                            deletingHistory = entry
                        },
                        modifier = Modifier.weight(1f)
                    )
                }
            }
        }
    }

    // TimePicker for Updating History Intake Time
    editingHistoryTime?.let { entry ->
        val cal = remember(entry.takenAtMs) { Calendar.getInstance().apply { timeInMillis = entry.takenAtMs } }
        OuraTimePickerDialog(
            initialHour = cal.get(Calendar.HOUR_OF_DAY),
            initialMinute = cal.get(Calendar.MINUTE),
            title = "Ubah Jam Minum",
            onDismiss = { editingHistoryTime = null },
            onConfirm = { h, m ->
                val updatedMs = Calendar.getInstance().apply {
                    timeInMillis = entry.takenAtMs
                    set(Calendar.HOUR_OF_DAY, h)
                    set(Calendar.MINUTE, m)
                }.timeInMillis
                entry.id?.let { id ->
                    if (entry.isRoutine) db.updateMedicationLogTime(id, updatedMs)
                    else db.updatePrnMedicationLogTime(id, updatedMs)
                }
                editingHistoryTime = null
                refreshKey++
                onDataChanged()
                onMessage("Jam minum obat diperbarui.")
            }
        )
    }

    // Delete Confirmation for History Entry
    deletingHistory?.let { entry ->
        AlertDialog(
            onDismissRequest = { deletingHistory = null },
            title = { Text("Hapus Catatan Riwayat?") },
            text = { Text("Catatan minum \"${entry.title}\" pada ${Formatters.dateTime(entry.takenAtMs)} akan dihapus tanpa mengubah sisa stok obat.") },
            confirmButton = {
                Button(
                    onClick = {
                        entry.id?.let { id ->
                            if (entry.isRoutine) db.deleteMedicationLog(id)
                            else db.deletePrnMedicationLog(id)
                        }
                        deletingHistory = null
                        refreshKey++
                        onDataChanged()
                        onMessage("Catatan riwayat dihapus.")
                    },
                    colors = ButtonDefaults.buttonColors(containerColor = p.highFg, contentColor = p.card)
                ) { Text("Hapus") }
            },
            dismissButton = { TextButton(onClick = { deletingHistory = null }) { Text("Batal") } }
        )
    }
}
