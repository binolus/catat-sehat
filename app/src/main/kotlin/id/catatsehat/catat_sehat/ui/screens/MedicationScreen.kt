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
import id.catatsehat.catat_sehat.data.NotificationService
import id.catatsehat.catat_sehat.models.MedicationSchedule
import id.catatsehat.catat_sehat.models.PrnMedicationLog
import id.catatsehat.catat_sehat.ui.components.*
import id.catatsehat.catat_sehat.ui.theme.LocalOuraPalette
import id.catatsehat.catat_sehat.ui.theme.OuraText
import java.time.LocalDate

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun MedicationTabContent(
    onDataChanged: () -> Unit,
    onMessage: (String) -> Unit
) {
    val ctx = LocalContext.current
    val db = remember { DatabaseHelper.getInstance(ctx) }
    val p = LocalOuraPalette.current

    var refreshKey by remember { mutableStateOf(0) }
    var tabIndex by remember { mutableStateOf(0) } // 0=Hari Ini, 1=Jadwal, 2=Riwayat
    var showAddSchedule by remember { mutableStateOf(false) }
    var showAddPrn by remember { mutableStateOf(false) }

    val todayKey = remember { DatabaseHelper.formatDateKey() }
    val schedules = remember(refreshKey) { db.getMedicationSchedules() }
    val todayLogs = remember(refreshKey) { db.getMedicationLogs(todayKey) }
    val allLogs = remember(refreshKey) { db.getMedicationLogs(null, 150) }
    val prnLogs = remember(refreshKey) { db.getPrnMedicationLogs(150) }

    val activeToday = schedules.filter { it.isActiveOnDate() }
    val todaySlots = activeToday.flatMap { s -> s.times.map { t -> s to t } }.sortedBy { it.second }
    val takenKeys = todayLogs.map { "${it.scheduleId}|${it.scheduledTime}" }.toSet()

    Column(modifier = Modifier.fillMaxSize().background(p.canvas)) {
        // Header + Add Actions
        Row(
            modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 12.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.SpaceBetween
        ) {
            Text("Pengingat Obat", style = OuraText.editorial(p.textPrimary, 22.sp))
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedButton(
                    onClick = { showAddPrn = true },
                    shape = CircleShape,
                    contentPadding = PaddingValues(horizontal = 12.dp, vertical = 6.dp),
                    modifier = Modifier.height(38.dp)
                ) {
                    Text("+ Insidental", fontSize = 12.sp, fontWeight = FontWeight.Bold, color = p.stone)
                }
                Button(
                    onClick = { showAddSchedule = true },
                    shape = CircleShape,
                    colors = ButtonDefaults.buttonColors(containerColor = p.primary, contentColor = p.onPrimary),
                    contentPadding = PaddingValues(horizontal = 14.dp, vertical = 6.dp),
                    modifier = Modifier.height(38.dp)
                ) {
                    Text("+ Jadwal", fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
                }
            }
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
                                actionLabel = "Buat Jadwal Obat",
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
                                    if (s.active) {
                                        TextButton(onClick = {
                                            db.saveMedicationSchedule(s.copy(active = false))
                                            NotificationService.syncAllReminders(ctx)
                                            CatatSehatWidgetProvider.pushSnapshotFromDb(ctx)
                                            refreshKey++
                                            onDataChanged()
                                        }) {
                                            Text("Tandai Selesai", color = p.stone, fontWeight = FontWeight.Bold, fontSize = 12.5.sp)
                                        }
                                    }
                                    TextButton(onClick = {
                                        s.id?.let { db.deleteMedicationSchedule(it, deleteLogs = false) }
                                        NotificationService.syncAllReminders(ctx)
                                        CatatSehatWidgetProvider.pushSnapshotFromDb(ctx)
                                        refreshKey++
                                        onDataChanged()
                                    }) {
                                        Text("Hapus", color = p.highFg, fontWeight = FontWeight.Bold, fontSize = 12.5.sp)
                                    }
                                }
                            }
                        }
                    }
                }

                2 -> {
                    if (allLogs.isEmpty() && prnLogs.isEmpty()) {
                        item {
                            EditorialEmptyState(
                                icon = Icons.Outlined.History,
                                title = "Belum ada riwayat minum obat",
                                subtitle = "Setiap obat rutin atau insidental yang Anda catat akan muncul kronologis di sini."
                            )
                        }
                    } else {
                        val combined = (allLogs.map { Triple(it.takenAtMs, "${it.medicationName} (${it.scheduledTime})", "Rutin") } +
                            prnLogs.map { Triple(it.takenAtMs, "${it.medicationName} ${it.dosage}".trim(), "Insidental · ${it.reason.ifBlank { it.form }}") })
                            .sortedByDescending { it.first }
                        items(combined) { (ms, title, sub) ->
                            OuraCard(contentPadding = PaddingValues(14.dp)) {
                                Text(Formatters.dateTime(ms), fontSize = 11.5.sp, color = p.textMuted)
                                Spacer(Modifier.height(2.dp))
                                Text(title, fontSize = 14.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                                Text(sub, fontSize = 12.sp, color = p.textSecondary)
                            }
                        }
                    }
                }
            }
        }
    }

    // Modal Bottom Sheet: Add Routine Schedule
    if (showAddSchedule) {
        ModalBottomSheet(
            onDismissRequest = { showAddSchedule = false },
            containerColor = p.card,
            shape = RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp)
        ) {
            var name by remember { mutableStateOf("") }
            var dosage by remember { mutableStateOf("1 tablet") }
            var rule by remember { mutableStateOf("Sesudah Makan") }
            var timesCsv by remember { mutableStateOf("07:00, 19:00") }
            var stockStr by remember { mutableStateOf("") }
            var durationStr by remember { mutableStateOf("") }

            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .navigationBarsPadding()
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = 20.dp, vertical = 10.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Text("Tambah Jadwal Obat Rutin", style = OuraText.editorial(p.textPrimary, 20.sp))
                OutlinedTextField(value = name, onValueChange = { name = it }, label = { Text("Nama Obat") }, singleLine = true, modifier = Modifier.fillMaxWidth())
                OutlinedTextField(value = dosage, onValueChange = { dosage = it }, label = { Text("Dosis (misal: 500mg / 1 tablet)") }, singleLine = true, modifier = Modifier.fillMaxWidth())
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    listOf("Sebelum Makan", "Sesudah Makan", "Bebas").forEach { r ->
                        val sel = r == rule
                        Box(
                            modifier = Modifier
                                .weight(1f)
                                .clip(CircleShape)
                                .background(if (sel) p.stone else p.surfaceAlt)
                                .clickable { rule = r }
                                .padding(vertical = 8.dp),
                            contentAlignment = Alignment.Center
                        ) { Text(r, fontSize = 11.sp, fontWeight = FontWeight.Bold, color = if (sel) p.card else p.textPrimary) }
                    }
                }
                OutlinedTextField(value = timesCsv, onValueChange = { timesCsv = it }, label = { Text("Jam Minum (pisahkan koma, misal 07:00, 19:00)") }, singleLine = true, modifier = Modifier.fillMaxWidth())
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    OutlinedTextField(
                        value = stockStr,
                        onValueChange = { stockStr = it },
                        label = { Text("Stok Awal (opsional)") },
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                        singleLine = true,
                        modifier = Modifier.weight(1f)
                    )
                    OutlinedTextField(
                        value = durationStr,
                        onValueChange = { durationStr = it },
                        label = { Text("Durasi Hari (opsional)") },
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                        singleLine = true,
                        modifier = Modifier.weight(1f)
                    )
                }
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.padding(bottom = 12.dp)) {
                    OuraSecondaryButton("Batal", onClick = { showAddSchedule = false }, modifier = Modifier.weight(1f))
                    OuraPrimaryButton(
                        text = "Simpan Jadwal",
                        onClick = {
                            if (name.trim().isNotEmpty()) {
                                val parsedTimes = timesCsv.split(",").map { it.trim() }.filter { it.matches(Regex("\\d{1,2}:\\d{2}")) }.ifEmpty { listOf("08:00") }
                                val dur = durationStr.trim().toIntOrNull()
                                db.saveMedicationSchedule(
                                    MedicationSchedule(
                                        name = name.trim(),
                                        dosage = dosage.trim().ifEmpty { "1 dosis" },
                                        rule = rule,
                                        times = parsedTimes,
                                        stockCount = stockStr.trim().toIntOrNull(),
                                        startDateIso = if (dur != null && dur > 0) LocalDate.now().toString() else null,
                                        durationDays = dur
                                    )
                                )
                                NotificationService.syncAllReminders(ctx)
                                CatatSehatWidgetProvider.pushSnapshotFromDb(ctx)
                                showAddSchedule = false
                                refreshKey++
                                onDataChanged()
                            }
                        },
                        modifier = Modifier.weight(2f)
                    )
                }
            }
        }
    }

    // Modal Bottom Sheet: Add PRN (Incidental) Medication
    if (showAddPrn) {
        ModalBottomSheet(
            onDismissRequest = { showAddPrn = false },
            containerColor = p.card,
            shape = RoundedCornerShape(topStart = 24.dp, topEnd = 24.dp)
        ) {
            var name by remember { mutableStateOf("") }
            var dosage by remember { mutableStateOf("500mg") }
            var reason by remember { mutableStateOf("") }
            val recentNames = remember(prnLogs) { prnLogs.map { it.medicationName }.distinct().take(6) }

            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .navigationBarsPadding()
                    .padding(horizontal = 20.dp, vertical = 10.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Text("Catat Obat Insidental (PRN)", style = OuraText.editorial(p.textPrimary, 20.sp))
                OutlinedTextField(value = name, onValueChange = { name = it }, label = { Text("Nama Obat (misal: Parasetamol)") }, singleLine = true, modifier = Modifier.fillMaxWidth())
                if (recentNames.isNotEmpty()) {
                    Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                        recentNames.take(3).forEach { suggestion ->
                            Box(
                                modifier = Modifier
                                    .clip(CircleShape)
                                    .background(p.surfaceAlt)
                                    .clickable { name = suggestion }
                                    .padding(horizontal = 10.dp, vertical = 5.dp)
                            ) { Text(suggestion, fontSize = 11.5.sp, color = p.stone, fontWeight = FontWeight.SemiBold) }
                        }
                    }
                }
                OutlinedTextField(value = dosage, onValueChange = { dosage = it }, label = { Text("Dosis") }, singleLine = true, modifier = Modifier.fillMaxWidth())
                OutlinedTextField(value = reason, onValueChange = { reason = it }, label = { Text("Keluhan / Alasan (misal: Sakit kepala)") }, singleLine = true, modifier = Modifier.fillMaxWidth())
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.padding(bottom = 12.dp)) {
                    OuraSecondaryButton("Batal", onClick = { showAddPrn = false }, modifier = Modifier.weight(1f))
                    OuraPrimaryButton(
                        text = "Simpan",
                        onClick = {
                            if (name.trim().isNotEmpty()) {
                                db.savePrnMedicationLog(
                                    PrnMedicationLog(
                                        medicationName = name.trim(),
                                        dosage = dosage.trim(),
                                        reason = reason.trim(),
                                        dateKey = todayKey,
                                        takenAtMs = System.currentTimeMillis()
                                    )
                                )
                                showAddPrn = false
                                refreshKey++
                                onDataChanged()
                                onMessage("Obat insidental dicatat.")
                            }
                        },
                        modifier = Modifier.weight(2f)
                    )
                }
            }
        }
    }
}
