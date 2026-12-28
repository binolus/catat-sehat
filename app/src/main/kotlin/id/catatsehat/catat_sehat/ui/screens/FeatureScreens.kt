package id.catatsehat.catat_sehat.ui.screens

import android.graphics.BitmapFactory
import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.gestures.detectTransformGestures
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.outlined.EventNote
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.outlined.*
import androidx.compose.material.icons.rounded.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.core.content.FileProvider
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
import java.util.Calendar
import java.util.Locale
import java.util.TimeZone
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
                navigationIcon = { IconButton(onClick = onBack) { Icon(Icons.AutoMirrored.Rounded.ArrowBack, "Kembali", tint = p.textPrimary) } },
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
                navigationIcon = { IconButton(onClick = onBack) { Icon(Icons.AutoMirrored.Rounded.ArrowBack, "Kembali", tint = p.textPrimary) } },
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
                        icon = Icons.AutoMirrored.Outlined.EventNote,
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
            var selectedDateMs by remember {
                mutableStateOf(
                    Calendar.getInstance().apply {
                        add(Calendar.DAY_OF_YEAR, 7)
                        set(Calendar.HOUR_OF_DAY, 8)
                        set(Calendar.MINUTE, 0)
                        set(Calendar.SECOND, 0)
                    }.timeInMillis
                )
            }
            var showDatePicker by remember { mutableStateOf(false) }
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

                // Interactive Calendar Date Picker Tile
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(14.dp))
                            .background(p.surfaceAlt)
                            .border(p.borderWidth, p.border, RoundedCornerShape(14.dp))
                            .clickable { showDatePicker = true }
                            .padding(horizontal = 14.dp, vertical = 12.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Icon(Icons.Outlined.CalendarToday, contentDescription = null, tint = p.stone, modifier = Modifier.size(19.dp))
                        Spacer(Modifier.width(12.dp))
                        Column(modifier = Modifier.weight(1f)) {
                            Text("Tanggal Kontrol", fontSize = 11.sp, color = p.textMuted)
                            Text(Formatters.fullDate(selectedDateMs), fontSize = 14.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                        }
                        Text("Pilih", fontSize = 12.5.sp, fontWeight = FontWeight.Bold, color = p.stone)
                    }
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        listOf("+1 Minggu" to 7, "+1 Bulan" to 30, "+3 Bulan" to 90).forEach { (lbl, days) ->
                            Box(
                                modifier = Modifier
                                    .clip(CircleShape)
                                    .background(p.surfaceAlt)
                                    .border(p.borderWidth, p.border, CircleShape)
                                    .clickable {
                                        selectedDateMs = Calendar.getInstance().apply {
                                            add(Calendar.DAY_OF_YEAR, days)
                                            set(Calendar.HOUR_OF_DAY, 8)
                                            set(Calendar.MINUTE, 0)
                                        }.timeInMillis
                                    }
                                    .padding(horizontal = 12.dp, vertical = 6.dp)
                            ) { Text(lbl, fontSize = 11.5.sp, fontWeight = FontWeight.SemiBold, color = p.stone) }
                        }
                    }
                }

                Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.padding(bottom = 12.dp)) {
                    OuraSecondaryButton("Batal", onClick = { showSheet = false }, modifier = Modifier.weight(1f))
                    OuraPrimaryButton(
                        text = "Simpan",
                        onClick = {
                            if (title.trim().isNotEmpty()) {
                                db.saveCheckupReminder(
                                    CheckupReminder(
                                        title = title.trim(),
                                        category = category,
                                        nextDateMs = selectedDateMs,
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

            if (showDatePicker) {
                OuraDatePickerDialog(
                    initialDateMs = selectedDateMs,
                    onDismiss = { showDatePicker = false },
                    onConfirm = { pickedUtcMs ->
                        val utcCal = Calendar.getInstance(TimeZone.getTimeZone("UTC")).apply { timeInMillis = pickedUtcMs }
                        selectedDateMs = Calendar.getInstance().apply {
                            set(Calendar.YEAR, utcCal.get(Calendar.YEAR))
                            set(Calendar.MONTH, utcCal.get(Calendar.MONTH))
                            set(Calendar.DAY_OF_MONTH, utcCal.get(Calendar.DAY_OF_MONTH))
                            set(Calendar.HOUR_OF_DAY, 8)
                            set(Calendar.MINUTE, 0)
                            set(Calendar.SECOND, 0)
                        }.timeInMillis
                        showDatePicker = false
                    }
                )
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
    var viewingAttachment by remember { mutableStateOf<LabAttachment?>(null) }
    var pendingFilePath by remember { mutableStateOf<String?>(null) }
    var deleteCandidate by remember { mutableStateOf<LabAttachment?>(null) }
    var cameraTempFile by remember { mutableStateOf<File?>(null) }

    val galleryPicker = rememberLauncherForActivityResult(ActivityResultContracts.GetContent()) { uri: Uri? ->
        if (uri != null) {
            runCatching {
                val dir = File(ctx.filesDir, "lab_attachments").apply { mkdirs() }
                val dest = File(dir, "lab_${System.currentTimeMillis()}.jpg")
                ctx.contentResolver.openInputStream(uri)?.use { input ->
                    dest.outputStream().use { output -> input.copyTo(output) }
                }
                pendingFilePath = dest.absolutePath
            }
        }
    }

    val cameraLauncher = rememberLauncherForActivityResult(ActivityResultContracts.TakePicture()) { ok ->
        val file = cameraTempFile
        if (ok && file != null && file.exists() && file.length() > 0L) {
            pendingFilePath = file.absolutePath
        } else {
            runCatching { file?.delete() }
        }
        cameraTempFile = null
    }

    fun launchCamera() {
        runCatching {
            val dir = File(ctx.filesDir, "lab_attachments").apply { mkdirs() }
            val file = File(dir, "lab_cam_${System.currentTimeMillis()}.jpg")
            cameraTempFile = file
            val uri = FileProvider.getUriForFile(ctx, "${ctx.packageName}.fileprovider", file)
            cameraLauncher.launch(uri)
        }
    }

    Scaffold(
        containerColor = p.canvas,
        topBar = {
            TopAppBar(
                title = { Text("Foto Lab & Resep", style = OuraText.editorial(p.textPrimary, 20.sp)) },
                navigationIcon = { IconButton(onClick = onBack) { Icon(Icons.AutoMirrored.Rounded.ArrowBack, "Kembali", tint = p.textPrimary) } },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = p.canvas)
            )
        },
        bottomBar = {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(p.canvas)
                    .navigationBarsPadding()
                    .padding(16.dp),
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                OuraSecondaryButton("Kamera", icon = Icons.Outlined.PhotoCamera, onClick = { launchCamera() }, modifier = Modifier.weight(1f))
                OuraPrimaryButton("Pilih Galeri", icon = Icons.Outlined.PhotoLibrary, onClick = { galleryPicker.launch("image/*") }, modifier = Modifier.weight(1.3f))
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
                        onAction = { galleryPicker.launch("image/*") }
                    )
                }
            } else {
                items(attachments, key = { it.id ?: 0 }) { att ->
                    val bmp = remember(att.filePath) {
                        if (File(att.filePath).exists()) runCatching { BitmapFactory.decodeFile(att.filePath)?.asImageBitmap() }.getOrNull() else null
                    }
                    OuraCard(onClick = { viewingAttachment = att }) {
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
                                att.notes?.takeIf { it.isNotBlank() }?.let {
                                    Text(it, fontSize = 11.5.sp, color = p.textSecondary, maxLines = 1)
                                }
                            }
                            IconButton(onClick = { deleteCandidate = att }) {
                                Icon(Icons.Outlined.DeleteOutline, "Hapus foto", tint = p.textMuted)
                            }
                        }
                    }
                }
            }
        }
    }

    // Full-Screen Zoomable Photo Viewer (Pinch-to-Zoom + Pan + Double-Tap Reset)
    viewingAttachment?.let { att ->
        val bmp = remember(att.filePath) {
            if (File(att.filePath).exists()) runCatching { BitmapFactory.decodeFile(att.filePath)?.asImageBitmap() }.getOrNull() else null
        }
        var scale by remember { mutableStateOf(1f) }
        var offset by remember { mutableStateOf(Offset.Zero) }

        Dialog(
            onDismissRequest = { viewingAttachment = null },
            properties = DialogProperties(usePlatformDefaultWidth = false)
        ) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .background(Color.Black)
                    .statusBarsPadding()
                    .navigationBarsPadding()
            ) {
                if (bmp != null) {
                    Image(
                        bitmap = bmp,
                        contentDescription = att.title,
                        contentScale = ContentScale.Fit,
                        modifier = Modifier
                            .fillMaxSize()
                            .pointerInput(Unit) {
                                detectTransformGestures { _, pan, zoom, _ ->
                                    val nextScale = (scale * zoom).coerceIn(1f, 5f)
                                    scale = nextScale
                                    offset = if (nextScale > 1f) offset + pan else Offset.Zero
                                }
                            }
                            .pointerInput(Unit) {
                                detectTapGestures(onDoubleTap = {
                                    scale = if (scale > 1.2f) 1f else 2.5f
                                    if (scale == 1f) offset = Offset.Zero
                                })
                            }
                            .graphicsLayer(
                                scaleX = scale,
                                scaleY = scale,
                                translationX = offset.x,
                                translationY = offset.y
                            )
                    )
                } else {
                    Text("File gambar tidak ditemukan di perangkat.", color = Color.White, modifier = Modifier.align(Alignment.Center))
                }

                // Top Overlay Bar
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .align(Alignment.TopCenter)
                        .background(Color.Black.copy(alpha = 0.6f))
                        .padding(horizontal = 12.dp, vertical = 10.dp),
                    verticalAlignment = Alignment.CenterVertically
                ) {
                    IconButton(onClick = { viewingAttachment = null }) {
                        Icon(Icons.Rounded.Close, contentDescription = "Tutup", tint = Color.White)
                    }
                    Column(modifier = Modifier.weight(1f)) {
                        Text(att.title, color = Color.White, fontWeight = FontWeight.Bold, fontSize = 15.sp, maxLines = 1)
                        Text("${att.category.label} · ${Formatters.shortDate(att.recordedAtMs)} · Cubit untuk perbesar", color = Color.White.copy(alpha = 0.78f), fontSize = 11.5.sp)
                    }
                }

                att.notes?.takeIf { it.isNotBlank() }?.let { note ->
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .align(Alignment.BottomCenter)
                            .background(Color.Black.copy(alpha = 0.65f))
                            .padding(16.dp)
                    ) {
                        Text(note, color = Color.White, fontSize = 13.sp)
                    }
                }
            }
        }
    }

    // Save Attachment Metadata Sheet
    pendingFilePath?.let { path ->
        ModalBottomSheet(
            onDismissRequest = {
                runCatching { File(path).delete() }
                pendingFilePath = null
            },
            containerColor = p.card
        ) {
            var title by remember { mutableStateOf("Hasil Lab ${Formatters.shortDate(System.currentTimeMillis())}") }
            var category by remember { mutableStateOf(AttachmentCategory.LAB) }
            var notes by remember { mutableStateOf("") }

            Column(
                modifier = Modifier.fillMaxWidth().navigationBarsPadding().padding(horizontal = 20.dp, vertical = 10.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                Text("Simpan Foto Lampiran", style = OuraText.editorial(p.textPrimary, 20.sp))
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    AttachmentCategory.entries.forEach { cat ->
                        val sel = cat == category
                        Box(
                            modifier = Modifier.weight(1f).clip(CircleShape).background(if (sel) p.stone else p.surfaceAlt).clickable { category = cat }.padding(vertical = 8.dp),
                            contentAlignment = Alignment.Center
                        ) { Text(cat.label, fontSize = 11.sp, fontWeight = FontWeight.Bold, color = if (sel) p.card else p.textPrimary) }
                    }
                }
                OutlinedTextField(value = title, onValueChange = { title = it }, label = { Text("Judul Lampiran") }, singleLine = true, modifier = Modifier.fillMaxWidth())
                OutlinedTextField(value = notes, onValueChange = { notes = it }, label = { Text("Catatan (opsional)") }, modifier = Modifier.fillMaxWidth())
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp), modifier = Modifier.padding(bottom = 12.dp)) {
                    OuraSecondaryButton(
                        text = "Batal",
                        onClick = {
                            runCatching { File(path).delete() }
                            pendingFilePath = null
                        },
                        modifier = Modifier.weight(1f)
                    )
                    OuraPrimaryButton(
                        text = "Simpan Foto",
                        onClick = {
                            db.saveLabAttachment(
                                LabAttachment(
                                    title = title.trim().ifEmpty { "Lampiran" },
                                    category = category,
                                    filePath = path,
                                    recordedAtMs = System.currentTimeMillis(),
                                    notes = notes.trim().takeIf { it.isNotEmpty() }
                                )
                            )
                            pendingFilePath = null
                            refreshKey++
                        },
                        modifier = Modifier.weight(2f)
                    )
                }
            }
        }
    }

    // Delete Confirmation Dialog
    deleteCandidate?.let { att ->
        AlertDialog(
            onDismissRequest = { deleteCandidate = null },
            title = { Text("Hapus Foto Lampiran?") },
            text = { Text("Foto \"${att.title}\" akan dihapus permanen dari penyimpanan lokal aplikasi.") },
            confirmButton = {
                Button(
                    onClick = {
                        att.id?.let { db.deleteLabAttachment(it) }
                        runCatching { File(att.filePath).delete() }
                        deleteCandidate = null
                        refreshKey++
                    },
                    colors = ButtonDefaults.buttonColors(containerColor = p.highFg, contentColor = p.card)
                ) { Text("Hapus") }
            },
            dismissButton = { TextButton(onClick = { deleteCandidate = null }) { Text("Batal") } }
        )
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
                navigationIcon = { IconButton(onClick = onBack) { Icon(Icons.AutoMirrored.Rounded.ArrowBack, "Kembali", tint = p.textPrimary) } },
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
    var editingSlot by remember { mutableStateOf<String?>(null) } // "morning" | "evening"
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
                navigationIcon = { IconButton(onClick = onBack) { Icon(Icons.AutoMirrored.Rounded.ArrowBack, "Kembali", tint = p.textPrimary) } },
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
                            Text("Ketuk jam di bawah untuk mengubah waktu", fontSize = 12.sp, color = p.textMuted)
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
                    Spacer(Modifier.height(10.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        Row(
                            modifier = Modifier
                                .weight(1f)
                                .clip(RoundedCornerShape(12.dp))
                                .background(p.surfaceAlt)
                                .border(p.borderWidth, p.border, RoundedCornerShape(12.dp))
                                .clickable { editingSlot = "morning" }
                                .padding(horizontal = 12.dp, vertical = 10.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Icon(Icons.Outlined.WbSunny, null, tint = p.stone, modifier = Modifier.size(17.dp))
                            Spacer(Modifier.width(8.dp))
                            Column {
                                Text("Pagi", fontSize = 11.sp, color = p.textMuted)
                                Text(cfg.morningTime, style = OuraText.metricValue(p.textPrimary, 14.sp))
                            }
                        }
                        Row(
                            modifier = Modifier
                                .weight(1f)
                                .clip(RoundedCornerShape(12.dp))
                                .background(p.surfaceAlt)
                                .border(p.borderWidth, p.border, RoundedCornerShape(12.dp))
                                .clickable { editingSlot = "evening" }
                                .padding(horizontal = 12.dp, vertical = 10.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Icon(Icons.Outlined.NightsStay, null, tint = p.stone, modifier = Modifier.size(17.dp))
                            Spacer(Modifier.width(8.dp))
                            Column {
                                Text("Malam", fontSize = 11.sp, color = p.textMuted)
                                Text(cfg.eveningTime, style = OuraText.metricValue(p.textPrimary, 14.sp))
                            }
                        }
                    }
                }
            }
        }
    }

    editingSlot?.let { slot ->
        val raw = if (slot == "morning") cfg.morningTime else cfg.eveningTime
        val parts = raw.split(":")
        OuraTimePickerDialog(
            initialHour = parts.getOrNull(0)?.toIntOrNull() ?: if (slot == "morning") 7 else 20,
            initialMinute = parts.getOrNull(1)?.toIntOrNull() ?: 0,
            title = if (slot == "morning") "Jam Ukur Pagi" else "Jam Ukur Malam",
            onDismiss = { editingSlot = null },
            onConfirm = { h, m ->
                val fmt = String.format(Locale.US, "%02d:%02d", h, m)
                val updated = if (slot == "morning") cfg.copy(morningTime = fmt) else cfg.copy(eveningTime = fmt)
                cfg = updated
                db.saveBpReminderSetting(updated)
                NotificationService.syncAllReminders(ctx)
                editingSlot = null
                onDataChanged()
            }
        )
    }
}
