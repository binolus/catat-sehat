package id.catatsehat.catat_sehat.ui.screens

import android.graphics.BitmapFactory
import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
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
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import id.catatsehat.catat_sehat.CatatSehatWidgetProvider
import id.catatsehat.catat_sehat.data.DatabaseHelper
import id.catatsehat.catat_sehat.data.NotificationService
import id.catatsehat.catat_sehat.domain.TrendAnalyzer
import id.catatsehat.catat_sehat.models.*
import id.catatsehat.catat_sehat.ui.components.*
import id.catatsehat.catat_sehat.ui.theme.LocalOuraPalette
import id.catatsehat.catat_sehat.ui.theme.OuraText
import java.io.File
import java.time.Instant
import java.time.ZoneId
import kotlin.math.roundToInt

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun TrendSummaryScreen(onBack: () -> Unit) {
    val ctx = LocalContext.current
    val db = remember { DatabaseHelper.getInstance(ctx) }
    val p = LocalOuraPalette.current

    val summary = remember {
        TrendAnalyzer.analyze(
            bpRecords = db.getBloodPressureRecords(),
            bsRecords = db.getBloodSugarRecords(),
            bmiRecords = db.getBmiRecords(),
            schedules = db.getMedicationSchedules(),
            medLogs = db.getMedicationLogs(),
            prnLogs = db.getPrnMedicationLogs(),
            checkups = db.getCheckupReminders()
        )
    }

    Scaffold(
        containerColor = p.canvas,
        topBar = {
            TopAppBar(
                title = { Text("Ringkasan Tren 30 Hari", style = OuraText.editorial(p.textPrimary, 20.sp)) },
                navigationIcon = { IconButton(onClick = onBack) { Icon(Icons.Rounded.ArrowBack, "Kembali", tint = p.textPrimary) } },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = p.canvas)
            )
        }
    ) { inner ->
        LazyColumn(
            modifier = Modifier.fillMaxSize().padding(inner),
            contentPadding = PaddingValues(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            if (summary.insights.isEmpty()) {
                item {
                    EditorialEmptyState(
                        icon = Icons.Rounded.Insights,
                        title = "Belum cukup data untuk analisis tren",
                        subtitle = "Catat tekanan darah, gula darah, berat badan, atau minum obat secara rutin untuk melihat ringkasan otomatis."
                    )
                }
            } else {
                items(summary.insights) { insight ->
                    OuraCard {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Icon(
                                if (insight.isWarning) Icons.Outlined.WarningAmber else Icons.Rounded.Insights,
                                contentDescription = null,
                                tint = if (insight.isWarning) p.riskFg else p.normalFg,
                                modifier = Modifier.size(18.dp)
                            )
                            Spacer(Modifier.width(8.dp))
                            Text(insight.title, fontSize = 12.sp, fontWeight = FontWeight.Bold, color = p.textSecondary)
                        }
                        Spacer(Modifier.height(6.dp))
                        Text(insight.headline, style = OuraText.metricValue(p.textPrimary, 18.sp))
                        Spacer(Modifier.height(4.dp))
                        Text(insight.detail, fontSize = 13.sp, color = p.textSecondary, lineHeight = 19.sp)
                    }
                }
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun CheckupRemindersScreen(onBack: () -> Unit, onDataChanged: () -> Unit) {
    val ctx = LocalContext.current
    val db = remember { DatabaseHelper.getInstance(ctx) }
    val p = LocalOuraPalette.current

    var refreshKey by remember { mutableStateOf(0) }
    var showSheet by remember { mutableStateOf(false) }
    val items = remember(refreshKey) { db.getCheckupReminders() }

    Scaffold(
        containerColor = p.canvas,
        topBar = {
            TopAppBar(
                title = { Text("Kontrol & Cek Lab", style = OuraText.editorial(p.textPrimary, 20.sp)) },
                navigationIcon = { IconButton(onClick = onBack) { Icon(Icons.Rounded.ArrowBack, "Kembali", tint = p.textPrimary) } },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = p.canvas)
            )
        },
        bottomBar = {
            Box(Modifier.fillMaxWidth().background(p.canvas).navigationBarsPadding().padding(16.dp)) {
                OuraPrimaryButton("Tambah Jadwal Kontrol", icon = Icons.Rounded.Add, onClick = { showSheet = true }, modifier = Modifier.fillMaxWidth())
            }
        }
    ) { inner ->
        LazyColumn(
            modifier = Modifier.fillMaxSize().padding(inner),
            contentPadding = PaddingValues(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            if (items.isEmpty()) {
                item {
                    EditorialEmptyState(
                        icon = Icons.Outlined.EventNote,
                        title = "Belum ada jadwal kontrol",
                        subtitle = "Simpan jadwal kunjungan dokter atau cek lab berkala agar tidak terlewat.",
                        actionLabel = "Tambah Jadwal",
                        onAction = { showSheet = true }
                    )
                }
            } else {
                items(items, key = { it.id ?: 0 }) { r ->
                    OuraCard {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Column(modifier = Modifier.weight(1f)) {
                                Text(r.category.label.uppercase(), style = OuraText.eyebrow(p.textMuted))
                                Spacer(Modifier.height(3.dp))
                                Text(r.title, fontSize = 15.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                                Text(Formatters.fullDate(r.nextDateMs), fontSize = 12.5.sp, color = p.textSecondary)
                                r.location?.takeIf { it.isNotBlank() }?.let { Text(it, fontSize = 12.sp, color = p.textMuted) }
                            }
                            IconButton(onClick = {
                                r.id?.let { db.deleteCheckupReminder(it) }
                                NotificationService.syncAllReminders(ctx)
                                refreshKey++
                                onDataChanged()
                            }) {
                                Icon(Icons.Outlined.DeleteOutline, "Hapus jadwal", tint = p.textMuted)
                            }
                        }
                    }
                }
            }
        }
    }

    if (showSheet) {
        ModalBottomSheet(onDismissRequest = { showSheet = false }, containerColor = p.card) {
            var title by remember { mutableStateOf("") }
            var location by remember { mutableStateOf("") }
            var daysAhead by remember { mutableStateOf("7") }
            var category by remember { mutableStateOf(CheckupCategory.DOKTER) }

            Column(
                modifier = Modifier.fillMaxWidth().navigationBarsPadding().padding(horizontal = 20.dp, vertical = 10.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Text("Jadwal Kontrol Baru", style = OuraText.editorial(p.textPrimary, 20.sp))
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    CheckupCategory.entries.forEach { cat ->
                        val sel = cat == category
                        Box(
                            modifier = Modifier.weight(1f).clip(CircleShape).background(if (sel) p.stone else p.surfaceAlt).clickable { category = cat }.padding(vertical = 8.dp),
                            contentAlignment = Alignment.Center
                        ) { Text(cat.label, fontSize = 11.sp, fontWeight = FontWeight.Bold, color = if (sel) p.card else p.textPrimary) }
                    }
                }
                OutlinedTextField(value = title, onValueChange = { title = it }, label = { Text("Judul (misal: Kontrol Poli Penyakit Dalam)") }, singleLine = true, modifier = Modifier.fillMaxWidth())
                OutlinedTextField(value = location, onValueChange = { location = it }, label = { Text("Lokasi / Klinik / Lab (opsional)") }, singleLine = true, modifier = Modifier.fillMaxWidth())
                OutlinedTextField(value = daysAhead, onValueChange = { daysAhead = it }, label = { Text("Berapa hari dari hari ini?") }, singleLine = true, modifier = Modifier.fillMaxWidth())
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.padding(bottom = 12.dp)) {
                    OuraSecondaryButton("Batal", onClick = { showSheet = false }, modifier = Modifier.weight(1f))
                    OuraPrimaryButton(
                        text = "Simpan",
                        onClick = {
                            if (title.trim().isNotEmpty()) {
                                val d = daysAhead.trim().toLongOrNull()?.coerceAtLeast(1L) ?: 7L
                                val targetMs = System.currentTimeMillis() + d * 24L * 60L * 60L * 1000L
                                db.saveCheckupReminder(
                                    CheckupReminder(
                                        title = title.trim(),
                                        category = category,
                                        nextDateMs = targetMs,
                                        location = location.trim().takeIf { it.isNotEmpty() }
                                    )
                                )
                                NotificationService.syncAllReminders(ctx)
                                showSheet = false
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
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun LabAttachmentsScreen(onBack: () -> Unit) {
    val ctx = LocalContext.current
    val db = remember { DatabaseHelper.getInstance(ctx) }
    val p = LocalOuraPalette.current

    var refreshKey by remember { mutableStateOf(0) }
    val attachments = remember(refreshKey) { db.getLabAttachments() }

    val picker = rememberLauncherForActivityResult(ActivityResultContracts.GetContent()) { uri: Uri? ->
        if (uri != null) {
            runCatching {
                val dir = File(ctx.filesDir, "lab_attachments").apply { mkdirs() }
                val dest = File(dir, "lab_${System.currentTimeMillis()}.jpg")
                ctx.contentResolver.openInputStream(uri)?.use { input ->
                    dest.outputStream().use { output -> input.copyTo(output) }
                }
                db.saveLabAttachment(
                    LabAttachment(
                        title = "Lampiran ${Formatters.shortDate(System.currentTimeMillis())}",
                        category = AttachmentCategory.LAB,
                        filePath = dest.absolutePath,
                        recordedAtMs = System.currentTimeMillis()
                    )
                )
                refreshKey++
            }
        }
    }

    Scaffold(
        containerColor = p.canvas,
        topBar = {
            TopAppBar(
                title = { Text("Foto Lab & Resep", style = OuraText.editorial(p.textPrimary, 20.sp)) },
                navigationIcon = { IconButton(onClick = onBack) { Icon(Icons.Rounded.ArrowBack, "Kembali", tint = p.textPrimary) } },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = p.canvas)
            )
        },
        bottomBar = {
            Box(Modifier.fillMaxWidth().background(p.canvas).navigationBarsPadding().padding(16.dp)) {
                OuraPrimaryButton("Tambah Foto dari Galeri", icon = Icons.Outlined.PhotoLibrary, onClick = { picker.launch("image/*") }, modifier = Modifier.fillMaxWidth())
            }
        }
    ) { inner ->
        LazyColumn(
            modifier = Modifier.fillMaxSize().padding(inner),
            contentPadding = PaddingValues(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            if (attachments.isEmpty()) {
                item {
                    EditorialEmptyState(
                        icon = Icons.Outlined.PhotoLibrary,
                        title = "Belum ada foto lembar lab atau resep",
                        subtitle = "Simpan foto hasil lab dan resep dokter secara lokal di perangkat ini agar mudah ditunjukkan saat kontrol.",
                        actionLabel = "Pilih Foto",
                        onAction = { picker.launch("image/*") }
                    )
                }
            } else {
                items(attachments, key = { it.id ?: 0 }) { att ->
                    val bmp = remember(att.filePath) {
                        if (File(att.filePath).exists()) runCatching { BitmapFactory.decodeFile(att.filePath)?.asImageBitmap() }.getOrNull() else null
                    }
                    OuraCard {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            if (bmp != null) {
                                Image(
                                    bitmap = bmp,
                                    contentDescription = att.title,
                                    contentScale = ContentScale.Crop,
                                    modifier = Modifier.size(64.dp).clip(RoundedCornerShape(12.dp))
                                )
                                Spacer(Modifier.width(12.dp))
                            }
                            Column(modifier = Modifier.weight(1f)) {
                                Text(att.title, fontSize = 14.5.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                                Text("${att.category.label} · ${Formatters.shortDate(att.recordedAtMs)}", fontSize = 12.sp, color = p.textMuted)
                            }
                            IconButton(onClick = {
                                att.id?.let { db.deleteLabAttachment(it) }
                                runCatching { File(att.filePath).delete() }
                                refreshKey++
                            }) {
                                Icon(Icons.Outlined.DeleteOutline, "Hapus foto", tint = p.textMuted)
                            }
                        }
                    }
                }
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun FamilyProfilesScreen(onBack: () -> Unit, onProfileChanged: () -> Unit) {
    val ctx = LocalContext.current
    val db = remember { DatabaseHelper.getInstance(ctx) }
    val p = LocalOuraPalette.current

    var refreshKey by remember { mutableStateOf(0) }
    var showAddSheet by remember { mutableStateOf(false) }
    val profiles = remember(refreshKey) { db.getFamilyProfiles() }
    val activeId = remember(refreshKey) { db.activeProfileId }

    Scaffold(
        containerColor = p.canvas,
        topBar = {
            TopAppBar(
                title = { Text("Profil Keluarga", style = OuraText.editorial(p.textPrimary, 20.sp)) },
                navigationIcon = { IconButton(onClick = onBack) { Icon(Icons.Rounded.ArrowBack, "Kembali", tint = p.textPrimary) } },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = p.canvas)
            )
        },
        bottomBar = {
            Box(Modifier.fillMaxWidth().background(p.canvas).navigationBarsPadding().padding(16.dp)) {
                OuraPrimaryButton("Tambah Anggota Keluarga", icon = Icons.Rounded.PersonAdd, onClick = { showAddSheet = true }, modifier = Modifier.fillMaxWidth())
            }
        }
    ) { inner ->
        LazyColumn(
            modifier = Modifier.fillMaxSize().padding(inner),
            contentPadding = PaddingValues(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            items(profiles, key = { it.id ?: 0 }) { fp ->
                val isActive = fp.id == activeId
                OuraCard(
                    onClick = {
                        fp.id?.let {
                            db.switchProfile(it)
                            CatatSehatWidgetProvider.pushSnapshotFromDb(ctx)
                            refreshKey++
                            onProfileChanged()
                        }
                    }
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        ProfileAvatar(name = fp.name, photoPath = fp.photoPath, size = 44.dp)
                        Spacer(Modifier.width(12.dp))
                        Column(modifier = Modifier.weight(1f)) {
                            Text(fp.name, fontSize = 15.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                            Text(fp.gender.label, fontSize = 12.sp, color = p.textMuted)
                        }
                        if (isActive) {
                            Box(
                                modifier = Modifier.clip(CircleShape).background(p.normalBg).padding(horizontal = 10.dp, vertical = 4.dp)
                            ) { Text("Aktif", fontSize = 11.5.sp, fontWeight = FontWeight.Bold, color = p.normalFg) }
                        } else if (profiles.size > 1) {
                            IconButton(onClick = {
                                fp.id?.let { db.deleteFamilyProfile(it) }
                                refreshKey++
                                onProfileChanged()
                            }) {
                                Icon(Icons.Outlined.DeleteOutline, "Hapus profil", tint = p.textMuted)
                            }
                        }
                    }
                }
            }
        }
    }

    if (showAddSheet) {
        ModalBottomSheet(onDismissRequest = { showAddSheet = false }, containerColor = p.card) {
            var name by remember { mutableStateOf("") }
            var gender by remember { mutableStateOf(Gender.MALE) }
            Column(
                modifier = Modifier.fillMaxWidth().navigationBarsPadding().padding(horizontal = 20.dp, vertical = 10.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Text("Tambah Profil Keluarga", style = OuraText.editorial(p.textPrimary, 20.sp))
                OutlinedTextField(value = name, onValueChange = { name = it }, label = { Text("Nama (misal: Ibu, Ayah, Kakak)") }, singleLine = true, modifier = Modifier.fillMaxWidth())
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Gender.entries.forEach { g ->
                        val sel = g == gender
                        Box(
                            modifier = Modifier.weight(1f).clip(CircleShape).background(if (sel) p.stone else p.surfaceAlt).clickable { gender = g }.padding(vertical = 10.dp),
                            contentAlignment = Alignment.Center
                        ) { Text(g.label, fontSize = 13.sp, fontWeight = FontWeight.Bold, color = if (sel) p.card else p.textPrimary) }
                    }
                }
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.padding(bottom = 12.dp)) {
                    OuraSecondaryButton("Batal", onClick = { showAddSheet = false }, modifier = Modifier.weight(1f))
                    OuraPrimaryButton(
                        text = "Tambah & Aktifkan",
                        onClick = {
                            if (name.trim().isNotEmpty()) {
                                val newId = db.addFamilyProfile(name.trim(), gender)
                                db.switchProfile(newId)
                                CatatSehatWidgetProvider.pushSnapshotFromDb(ctx)
                                showAddSheet = false
                                refreshKey++
                                onProfileChanged()
                            }
                        },
                        modifier = Modifier.weight(2f)
                    )
                }
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HbpmScreen(onBack: () -> Unit, onDataChanged: () -> Unit) {
    val ctx = LocalContext.current
    val db = remember { DatabaseHelper.getInstance(ctx) }
    val p = LocalOuraPalette.current

    var cfg by remember { mutableStateOf(db.getBpReminderSetting()) }
    val bp7d = remember {
        val cut = System.currentTimeMillis() - 7L * 24L * 60L * 60L * 1000L
        db.getBloodPressureRecords().filter { it.recordedAtMs >= cut }
    }
    val zone = ZoneId.systemDefault()
    val morning = bp7d.filter { Instant.ofEpochMilli(it.recordedAtMs).atZone(zone).hour in 4..11 }
    val evening = bp7d.filter { Instant.ofEpochMilli(it.recordedAtMs).atZone(zone).hour in 17..23 }

    Scaffold(
        containerColor = p.canvas,
        topBar = {
            TopAppBar(
                title = { Text("Mode HBPM 7 Hari", style = OuraText.editorial(p.textPrimary, 20.sp)) },
                navigationIcon = { IconButton(onClick = onBack) { Icon(Icons.Rounded.ArrowBack, "Kembali", tint = p.textPrimary) } },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = p.canvas)
            )
        }
    ) { inner ->
        LazyColumn(
            modifier = Modifier.fillMaxSize().padding(inner),
            contentPadding = PaddingValues(16.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            item {
                OuraCard {
                    Text("PROTOKOL INA-SH / ESC-ESH", style = OuraText.eyebrow(p.textMuted))
                    Spacer(Modifier.height(6.dp))
                    Text("Pemantauan Tensi Rumah (7 Hari)", style = OuraText.editorial(p.textPrimary, 20.sp))
                    Spacer(Modifier.height(6.dp))
                    Text(
                        "Ukur tekanan darah 2x sehari (pagi sebelum obat & makan, malam sebelum tidur) selama 7 hari berturut-turut untuk rata-rata klinis yang akurat.",
                        fontSize = 13.sp,
                        color = p.textSecondary,
                        lineHeight = 19.sp
                    )
                }
            }
            item {
                Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    OuraCard(modifier = Modifier.weight(1f)) {
                        Text("Rata-rata Pagi", fontSize = 12.sp, color = p.textMuted)
                        Spacer(Modifier.height(4.dp))
                        Text(
                            if (morning.isEmpty()) "-" else "${morning.map { it.systolic }.average().roundToInt()} / ${morning.map { it.diastolic }.average().roundToInt()}",
                            style = OuraText.metricValue(p.textPrimary, 22.sp)
                        )
                        Text("${morning.size}x ukur", fontSize = 11.5.sp, color = p.textSecondary)
                    }
                    OuraCard(modifier = Modifier.weight(1f)) {
                        Text("Rata-rata Malam", fontSize = 12.sp, color = p.textMuted)
                        Spacer(Modifier.height(4.dp))
                        Text(
                            if (evening.isEmpty()) "-" else "${evening.map { it.systolic }.average().roundToInt()} / ${evening.map { it.diastolic }.average().roundToInt()}",
                            style = OuraText.metricValue(p.textPrimary, 22.sp)
                        )
                        Text("${evening.size}x ukur", fontSize = 11.5.sp, color = p.textSecondary)
                    }
                }
            }
            item {
                OuraCard {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text("Pengingat Ukur Tensi", fontSize = 14.5.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                            Text("Pagi ${cfg.morningTime} · Malam ${cfg.eveningTime}", fontSize = 12.5.sp, color = p.textMuted)
                        }
                        Switch(
                            checked = cfg.enabled,
                            onCheckedChange = { enabled ->
                                val updated = cfg.copy(enabled = enabled, hbpmStartAtMs = if (enabled) System.currentTimeMillis() else cfg.hbpmStartAtMs)
                                cfg = updated
                                db.saveBpReminderSetting(updated)
                                NotificationService.syncAllReminders(ctx)
                                onDataChanged()
                            }
                        )
                    }
                }
            }
        }
    }
}
