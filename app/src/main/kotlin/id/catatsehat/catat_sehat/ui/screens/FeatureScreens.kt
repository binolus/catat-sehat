package id.catatsehat.catat_sehat.ui.screens

import android.content.Context
import android.graphics.BitmapFactory
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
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
import androidx.compose.foundation.text.KeyboardOptions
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
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import androidx.core.content.FileProvider
import id.catatsehat.catat_sehat.CatatSehatWidgetProvider
import id.catatsehat.catat_sehat.data.DatabaseHelper
import id.catatsehat.catat_sehat.data.NotificationService
import id.catatsehat.catat_sehat.domain.HealthClassifier
import id.catatsehat.catat_sehat.domain.TrendAnalyzer
import id.catatsehat.catat_sehat.models.*
import id.catatsehat.catat_sehat.ui.components.*
import id.catatsehat.catat_sehat.ui.theme.LocalOuraPalette
import id.catatsehat.catat_sehat.ui.theme.OuraText
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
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

@OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)
@Composable
fun CheckupRemindersScreen(onBack: () -> Unit, onDataChanged: () -> Unit) {
    val ctx = LocalContext.current
    val db = remember { DatabaseHelper.getInstance(ctx) }
    val p = LocalOuraPalette.current

    var refreshKey by remember { mutableStateOf(0) }
    var showSheet by remember { mutableStateOf(false) }
    var editingItem by remember { mutableStateOf<CheckupReminder?>(null) }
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
                OuraPrimaryButton(
                    "Tambah Jadwal Kontrol",
                    icon = Icons.Rounded.Add,
                    onClick = { editingItem = null; showSheet = true },
                    modifier = Modifier.fillMaxWidth()
                )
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
                        onAction = { editingItem = null; showSheet = true }
                    )
                }
            } else {
                items(items, key = { it.id ?: 0 }) { r ->
                    OuraCard(onClick = { editingItem = r; showSheet = true }) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) {
                                Text(r.category.label.uppercase(), style = OuraText.eyebrow(p.textMuted))
                                Text(r.title, fontSize = 15.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                                Text(
                                    "${Formatters.fullDate(r.nextDateMs)} · ${Formatters.timeOnly(r.nextDateMs)}",
                                    fontSize = 12.5.sp,
                                    color = p.textSecondary
                                )
                                r.location?.takeIf { it.isNotBlank() }?.let { Text(it, fontSize = 12.sp, color = p.textMuted) }
                                Spacer(Modifier.height(2.dp))
                                Row(
                                    modifier = Modifier
                                        .clip(CircleShape)
                                        .background(p.surfaceAlt)
                                        .padding(horizontal = 9.dp, vertical = 4.dp),
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.spacedBy(4.dp)
                                ) {
                                    Icon(Icons.Outlined.NotificationsActive, contentDescription = null, tint = p.stone, modifier = Modifier.size(13.dp))
                                    Text(
                                        "Ingatkan: ${r.remindBeforeLabel()}",
                                        fontSize = 11.sp,
                                        fontWeight = FontWeight.SemiBold,
                                        color = p.stone
                                    )
                                }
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
        val initial = editingItem
        val presets = remember {
            listOf(
                0 to "Tepat waktu",
                30 to "30 menit",
                60 to "1 jam",
                180 to "3 jam",
                360 to "6 jam",
                1440 to "1 hari",
                2880 to "2 hari"
            )
        }
        val initialMinutes = initial?.remindBeforeMinutes ?: 60
        val initIsPreset = presets.any { it.first == initialMinutes }

        var title by remember(initial) { mutableStateOf(initial?.title.orEmpty()) }
        var location by remember(initial) { mutableStateOf(initial?.location.orEmpty()) }
        var selectedDateMs by remember(initial) {
            mutableStateOf(
                initial?.nextDateMs ?: Calendar.getInstance().apply {
                    add(Calendar.DAY_OF_YEAR, 7)
                    set(Calendar.HOUR_OF_DAY, 8)
                    set(Calendar.MINUTE, 0)
                    set(Calendar.SECOND, 0)
                    set(Calendar.MILLISECOND, 0)
                }.timeInMillis
            )
        }
        var category by remember(initial) { mutableStateOf(initial?.category ?: CheckupCategory.DOKTER) }
        var useCustomRemind by remember(initial) { mutableStateOf(!initIsPreset) }
        var remindBeforeMinutes by remember(initial) { mutableStateOf(initialMinutes) }
        var customValueStr by remember(initial) {
            mutableStateOf(
                when {
                    initIsPreset -> "6"
                    initialMinutes % 1440 == 0 -> (initialMinutes / 1440).toString()
                    initialMinutes % 60 == 0 -> (initialMinutes / 60).toString()
                    else -> initialMinutes.toString()
                }
            )
        }
        // 0 = Menit, 1 = Jam, 2 = Hari
        var customUnitIdx by remember(initial) {
            mutableStateOf(
                when {
                    initIsPreset -> 1
                    initialMinutes % 1440 == 0 -> 2
                    initialMinutes % 60 == 0 -> 1
                    else -> 0
                }
            )
        }

        val effectiveRemindMinutes = if (useCustomRemind) {
            val n = (customValueStr.trim().toIntOrNull() ?: 0).coerceIn(0, 999)
            val mult = when (customUnitIdx) {
                2 -> 1440
                1 -> 60
                else -> 1
            }
            n * mult
        } else {
            remindBeforeMinutes
        }
        val previewTriggerMs = selectedDateMs - effectiveRemindMinutes * 60_000L

        OuraFormBottomSheet(
            title = if (initial == null) "Jadwal Kontrol Baru" else "Ubah Jadwal Kontrol",
            onDismissRequest = { showSheet = false; editingItem = null },
            footer = {
                OuraSecondaryButton("Batal", onClick = { showSheet = false; editingItem = null }, modifier = Modifier.weight(1f))
                OuraPrimaryButton(
                    text = "Simpan",
                    onClick = {
                        if (title.trim().isNotEmpty()) {
                            db.saveCheckupReminder(
                                CheckupReminder(
                                    id = initial?.id,
                                    profileId = initial?.profileId,
                                    title = title.trim(),
                                    category = category,
                                    nextDateMs = selectedDateMs,
                                    remindBeforeMinutes = effectiveRemindMinutes,
                                    intervalMonths = initial?.intervalMonths ?: 0,
                                    location = location.trim().takeIf { it.isNotEmpty() },
                                    notes = initial?.notes,
                                    active = initial?.active ?: true,
                                    createdAtMs = initial?.createdAtMs ?: System.currentTimeMillis()
                                )
                            )
                            NotificationService.syncAllReminders(ctx)
                            showSheet = false
                            editingItem = null
                            refreshKey++
                            onDataChanged()
                        }
                    },
                    modifier = Modifier.weight(2f)
                )
            }
        ) {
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

            // Interactive Date + Time Picker Row + Quick Date Offsets
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                OuraDateTimeRow(
                    timestampMs = selectedDateMs,
                    onTimestampChange = { selectedDateMs = it },
                    dateLabel = "Tanggal Kontrol",
                    timeLabel = "Jam Kontrol"
                )
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    listOf("+1 Minggu" to 7, "+1 Bulan" to 30, "+3 Bulan" to 90).forEach { (lbl, days) ->
                        Box(
                            modifier = Modifier
                                .clip(CircleShape)
                                .background(p.surfaceAlt)
                                .border(p.borderWidth, p.border, CircleShape)
                                .clickable {
                                    val curCal = Calendar.getInstance().apply { timeInMillis = selectedDateMs }
                                    selectedDateMs = Calendar.getInstance().apply {
                                        add(Calendar.DAY_OF_YEAR, days)
                                        set(Calendar.HOUR_OF_DAY, curCal.get(Calendar.HOUR_OF_DAY))
                                        set(Calendar.MINUTE, curCal.get(Calendar.MINUTE))
                                        set(Calendar.SECOND, 0)
                                        set(Calendar.MILLISECOND, 0)
                                    }.timeInMillis
                                }
                                .padding(horizontal = 12.dp, vertical = 6.dp)
                        ) { Text(lbl, fontSize = 11.5.sp, fontWeight = FontWeight.SemiBold, color = p.stone) }
                    }
                }
            }

            // Flexible Reminder Lead-Time Selector (Presets + Free Custom)
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("Ingatkan Sebelumnya", fontSize = 12.5.sp, fontWeight = FontWeight.SemiBold, color = p.textSecondary)
                FlowRow(
                    horizontalArrangement = Arrangement.spacedBy(8.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    presets.forEach { (mins, lbl) ->
                        val sel = !useCustomRemind && remindBeforeMinutes == mins
                        Box(
                            modifier = Modifier
                                .clip(CircleShape)
                                .background(if (sel) p.stone else p.surfaceAlt)
                                .border(p.borderWidth, if (sel) p.stone else p.border, CircleShape)
                                .clickable {
                                    useCustomRemind = false
                                    remindBeforeMinutes = mins
                                }
                                .padding(horizontal = 12.dp, vertical = 7.dp)
                        ) {
                            Text(lbl, fontSize = 12.sp, fontWeight = FontWeight.Bold, color = if (sel) p.card else p.textPrimary)
                        }
                    }
                    Box(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(if (useCustomRemind) p.stone else p.card)
                            .border(p.borderWidth, p.stone, CircleShape)
                            .clickable { useCustomRemind = true }
                            .padding(horizontal = 12.dp, vertical = 7.dp)
                    ) {
                        Text(
                            "Kustom",
                            fontSize = 12.sp,
                            fontWeight = FontWeight.Bold,
                            color = if (useCustomRemind) p.card else p.stone
                        )
                    }
                }

                if (useCustomRemind) {
                    Row(
                        horizontalArrangement = Arrangement.spacedBy(8.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        modifier = Modifier.fillMaxWidth()
                    ) {
                        OutlinedTextField(
                            value = customValueStr,
                            onValueChange = { customValueStr = it.filter(Char::isDigit).take(3) },
                            label = { Text("Jumlah") },
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                            singleLine = true,
                            modifier = Modifier.width(100.dp)
                        )
                        Row(horizontalArrangement = Arrangement.spacedBy(6.dp), modifier = Modifier.weight(1f)) {
                            listOf("Menit", "Jam", "Hari").forEachIndexed { idx, unit ->
                                val sel = customUnitIdx == idx
                                Box(
                                    modifier = Modifier
                                        .weight(1f)
                                        .clip(CircleShape)
                                        .background(if (sel) p.stone else p.surfaceAlt)
                                        .border(p.borderWidth, if (sel) p.stone else p.border, CircleShape)
                                        .clickable { customUnitIdx = idx }
                                        .padding(vertical = 10.dp),
                                    contentAlignment = Alignment.Center
                                ) {
                                    Text(unit, fontSize = 12.sp, fontWeight = FontWeight.Bold, color = if (sel) p.card else p.textPrimary)
                                }
                            }
                        }
                    }
                }

                val isPastTrigger = previewTriggerMs <= System.currentTimeMillis()
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(12.dp))
                        .background(if (isPastTrigger) p.riskBg else p.surfaceAlt)
                        .padding(horizontal = 12.dp, vertical = 9.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Icon(
                        Icons.Outlined.NotificationsActive,
                        contentDescription = null,
                        tint = if (isPastTrigger) p.riskFg else p.stone,
                        modifier = Modifier.size(16.dp)
                    )
                    Text(
                        if (isPastTrigger) {
                            "Waktu pengingat (${CheckupReminder.formatRemindBefore(effectiveRemindMinutes)}) sudah lewat; notifikasi akan dikirim saat jam kontrol."
                        } else {
                            "Notifikasi: ${Formatters.dateTime(previewTriggerMs)} (${CheckupReminder.formatRemindBefore(effectiveRemindMinutes)})"
                        },
                        fontSize = 11.5.sp,
                        color = if (isPastTrigger) p.riskFg else p.textSecondary,
                        lineHeight = 16.sp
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
        var title by remember(path) { mutableStateOf("Hasil Lab ${Formatters.shortDate(System.currentTimeMillis())}") }
        var category by remember(path) { mutableStateOf(AttachmentCategory.LAB) }
        var notes by remember(path) { mutableStateOf("") }

        OuraFormBottomSheet(
            title = "Simpan Foto Lampiran",
            onDismissRequest = {
                runCatching { File(path).delete() }
                pendingFilePath = null
            },
            footer = {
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
        ) {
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
        var name by remember { mutableStateOf("") }
        var gender by remember { mutableStateOf(Gender.MALE) }
        OuraFormBottomSheet(
            title = "Tambah Profil Keluarga",
            onDismissRequest = { showAddSheet = false },
            footer = {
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
        ) {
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
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HbpmScreen(onBack: () -> Unit, onDataChanged: () -> Unit) {
    val ctx = LocalContext.current
    val db = remember { DatabaseHelper.getInstance(ctx) }
    val p = LocalOuraPalette.current
    val scope = rememberCoroutineScope()
    val snackbarHostState = remember { SnackbarHostState() }

    val profile = remember { db.getProfile() }
    var cfg by remember { mutableStateOf(db.getBpReminderSetting()) }
    var editingSlot by remember { mutableStateOf<String?>(null) } // "morning" | "evening"
    val bp7d = remember {
        val cut = System.currentTimeMillis() - 7L * 24L * 60L * 60L * 1000L
        db.getBloodPressureRecords().filter { it.recordedAtMs >= cut }
    }
    val zone = ZoneId.systemDefault()
    val morning = bp7d.filter { Instant.ofEpochMilli(it.recordedAtMs).atZone(zone).hour in 4..11 }
    val evening = bp7d.filter { Instant.ofEpochMilli(it.recordedAtMs).atZone(zone).hour in 17..23 }

    // HBPM pre-measurement checklist (InaSH / AHA / ESC)
    val checklistLabels = remember {
        listOf(
            "Sudah duduk tenang bersandar selama 5 menit",
            "Tidak minum kopi, teh kental, atau merokok 30 menit terakhir",
            "Kandung kemih sudah dikosongkan",
            "Kaki menapak lantai (tidak disilangkan) dan manset sejajar jantung"
        )
    }
    val checked = remember { mutableStateListOf(false, false, false, false) }

    // 2x measurement inputs + 1-minute rest timer
    var sys1 by remember { mutableStateOf("") }
    var dia1 by remember { mutableStateOf("") }
    var hr1 by remember { mutableStateOf("") }
    var sys2 by remember { mutableStateOf("") }
    var dia2 by remember { mutableStateOf("") }
    var hr2 by remember { mutableStateOf("") }
    var notes by remember { mutableStateOf("") }
    var secondsLeft by remember { mutableStateOf(0) }
    var timerRunning by remember { mutableStateOf(false) }

    fun notifyTimerDone() {
        runCatching {
            val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            RingtoneManager.getRingtone(ctx, uri)?.play()
        }
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = ctx.getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                vm?.defaultVibrator?.vibrate(VibrationEffect.createOneShot(450L, VibrationEffect.DEFAULT_AMPLITUDE))
            } else {
                @Suppress("DEPRECATION")
                val v = ctx.getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
                v?.vibrate(VibrationEffect.createOneShot(450L, VibrationEffect.DEFAULT_AMPLITUDE))
            }
        }
        scope.launch {
            snackbarHostState.showSnackbar("Jeda 1 menit selesai. Silakan lanjut pengukuran ke-2.")
        }
    }

    LaunchedEffect(timerRunning) {
        if (!timerRunning) return@LaunchedEffect
        while (secondsLeft > 0 && timerRunning) {
            delay(1000L)
            secondsLeft--
        }
        if (timerRunning && secondsLeft == 0) {
            timerRunning = false
            notifyTimerDone()
        }
    }

    val s1Val = sys1.trim().toIntOrNull()
    val d1Val = dia1.trim().toIntOrNull()
    val s2Val = sys2.trim().toIntOrNull()
    val d2Val = dia2.trim().toIntOrNull()
    val validAvg: Triple<Int, Int, Int?>? = if (
        s1Val != null && d1Val != null && s2Val != null && d2Val != null &&
        s1Val in 50..260 && s2Val in 50..260 && d1Val in 30..180 && d2Val in 30..180
    ) {
        val h1Val = hr1.trim().toIntOrNull()
        val h2Val = hr2.trim().toIntOrNull()
        val avgHr = when {
            h1Val != null && h2Val != null -> ((h1Val + h2Val) / 2.0).roundToInt()
            else -> h1Val ?: h2Val
        }
        Triple(((s1Val + s2Val) / 2.0).roundToInt(), ((d1Val + d2Val) / 2.0).roundToInt(), avgHr)
    } else null

    Scaffold(
        containerColor = p.canvas,
        snackbarHost = { SnackbarHost(snackbarHostState) },
        topBar = {
            TopAppBar(
                title = { Text("Mode HBPM & Pengingat Tensi", style = OuraText.editorial(p.textPrimary, 19.sp)) },
                navigationIcon = { IconButton(onClick = onBack) { Icon(Icons.AutoMirrored.Rounded.ArrowBack, "Kembali", tint = p.textPrimary) } },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = p.canvas)
            )
        }
    ) { inner ->
        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(inner)
                .imePadding(),
            contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 12.dp, bottom = 36.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            item {
                Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    OuraCard(modifier = Modifier.weight(1f)) {
                        Text("Rata-rata Pagi (7 hr)", fontSize = 12.sp, color = p.textMuted)
                        Spacer(Modifier.height(4.dp))
                        Text(
                            if (morning.isEmpty()) "-" else "${morning.map { it.systolic }.average().roundToInt()} / ${morning.map { it.diastolic }.average().roundToInt()}",
                            style = OuraText.metricValue(p.textPrimary, 21.sp)
                        )
                        Text("${morning.size}x ukur", fontSize = 11.5.sp, color = p.textSecondary)
                    }
                    OuraCard(modifier = Modifier.weight(1f)) {
                        Text("Rata-rata Malam (7 hr)", fontSize = 12.sp, color = p.textMuted)
                        Spacer(Modifier.height(4.dp))
                        Text(
                            if (evening.isEmpty()) "-" else "${evening.map { it.systolic }.average().roundToInt()} / ${evening.map { it.diastolic }.average().roundToInt()}",
                            style = OuraText.metricValue(p.textPrimary, 21.sp)
                        )
                        Text("${evening.size}x ukur", fontSize = 11.5.sp, color = p.textSecondary)
                    }
                }
            }

            // Reminder Configuration Card
            item {
                OuraCard {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text("Pengingat Cek Tensi Berkala", fontSize = 15.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                            Text("Atur jadwal pengingat sesuai fase pemantauan", fontSize = 12.sp, color = p.textMuted)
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
                    Text("POLA JADWAL", style = OuraText.eyebrow(p.textMuted))
                    Spacer(Modifier.height(6.dp))
                    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        BpReminderMode.entries.forEach { mode ->
                            val sel = cfg.mode == mode
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clip(RoundedCornerShape(12.dp))
                                    .background(if (sel) p.surfaceAlt else p.card)
                                    .border(if (sel) 1.5.dp else p.borderWidth, if (sel) p.stone else p.border, RoundedCornerShape(12.dp))
                                    .clickable {
                                        val updated = cfg.copy(mode = mode)
                                        cfg = updated
                                        db.saveBpReminderSetting(updated)
                                        NotificationService.syncAllReminders(ctx)
                                        onDataChanged()
                                    }
                                    .padding(horizontal = 12.dp, vertical = 9.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Icon(
                                    if (sel) Icons.Rounded.RadioButtonChecked else Icons.Rounded.RadioButtonUnchecked,
                                    contentDescription = null,
                                    tint = if (sel) p.stone else p.textMuted,
                                    modifier = Modifier.size(18.dp)
                                )
                                Spacer(Modifier.width(8.dp))
                                Text(mode.label, fontSize = 12.5.sp, fontWeight = if (sel) FontWeight.Bold else FontWeight.Medium, color = p.textPrimary)
                            }
                        }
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
                        if (cfg.mode == BpReminderMode.HBPM_7D) {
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

            // Pre-Measurement Checklist Card
            item {
                OuraCard {
                    Text("CHECKLIST SEBELUM UKUR (INASH / AHA / ESC)", style = OuraText.eyebrow(p.textMuted))
                    Spacer(Modifier.height(8.dp))
                    checklistLabels.forEachIndexed { idx, lbl ->
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clickable { checked[idx] = !checked[idx] }
                                .padding(vertical = 4.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Checkbox(
                                checked = checked[idx],
                                onCheckedChange = { checked[idx] = it }
                            )
                            Text(lbl, fontSize = 12.8.sp, color = p.textPrimary, lineHeight = 18.sp)
                        }
                    }
                }
            }

            // 2x Measurement + 1-Minute Rest Timer Card
            item {
                OuraCard {
                    Text("UKUR 2X & RATA-RATA OTOMATIS", style = OuraText.eyebrow(p.textMuted))
                    Spacer(Modifier.height(4.dp))
                    Text(
                        "Lakukan pengukuran pertama, tunggu jeda 1 menit dengan timer di bawah, lalu lakukan pengukuran kedua.",
                        fontSize = 12.5.sp,
                        color = p.textSecondary,
                        lineHeight = 18.sp
                    )
                    Spacer(Modifier.height(12.dp))

                    Text("Pengukuran 1", fontSize = 13.5.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                    Spacer(Modifier.height(6.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        OutlinedTextField(
                            value = sys1,
                            onValueChange = { sys1 = it },
                            label = { Text("Sistolik (mmHg)", fontSize = 12.5.sp, maxLines = 1) },
                            placeholder = { Text("120") },
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                            singleLine = true,
                            shape = RoundedCornerShape(12.dp),
                            modifier = Modifier.weight(1f)
                        )
                        OutlinedTextField(
                            value = dia1,
                            onValueChange = { dia1 = it },
                            label = { Text("Diastolik (mmHg)", fontSize = 12.5.sp, maxLines = 1) },
                            placeholder = { Text("80") },
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                            singleLine = true,
                            shape = RoundedCornerShape(12.dp),
                            modifier = Modifier.weight(1f)
                        )
                    }
                    Spacer(Modifier.height(8.dp))
                    OutlinedTextField(
                        value = hr1,
                        onValueChange = { hr1 = it },
                        label = { Text("Nadi / Detak Jantung (bpm, opsional)", fontSize = 12.5.sp) },
                        placeholder = { Text("72") },
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                        singleLine = true,
                        shape = RoundedCornerShape(12.dp),
                        modifier = Modifier.fillMaxWidth()
                    )

                    Spacer(Modifier.height(12.dp))
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(14.dp))
                            .background(p.surfaceAlt)
                            .border(p.borderWidth, p.border, RoundedCornerShape(14.dp))
                            .padding(horizontal = 14.dp, vertical = 10.dp),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(10.dp)
                    ) {
                        Column(modifier = Modifier.weight(1f)) {
                            Text("Timer Jeda 1 Menit", fontSize = 13.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                            Text(
                                if (timerRunning) "Sisa waktu: 00:${secondsLeft.toString().padStart(2, '0')}"
                                else "Berbunyi & bergetar saat jeda selesai",
                                fontSize = 12.sp,
                                color = if (timerRunning) p.primary else p.textMuted
                            )
                        }
                        if (timerRunning) {
                            OuraSecondaryButton(
                                text = "Hentikan",
                                onClick = { timerRunning = false; secondsLeft = 0 }
                            )
                        } else {
                            OuraSecondaryButton(
                                text = "Mulai 1 Menit",
                                icon = Icons.Outlined.Timer,
                                onClick = { secondsLeft = 60; timerRunning = true }
                            )
                        }
                    }

                    Spacer(Modifier.height(12.dp))
                    Text("Pengukuran 2", fontSize = 13.5.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                    Spacer(Modifier.height(6.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                        OutlinedTextField(
                            value = sys2,
                            onValueChange = { sys2 = it },
                            label = { Text("Sistolik (mmHg)", fontSize = 12.5.sp, maxLines = 1) },
                            placeholder = { Text("120") },
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                            singleLine = true,
                            shape = RoundedCornerShape(12.dp),
                            modifier = Modifier.weight(1f)
                        )
                        OutlinedTextField(
                            value = dia2,
                            onValueChange = { dia2 = it },
                            label = { Text("Diastolik (mmHg)", fontSize = 12.5.sp, maxLines = 1) },
                            placeholder = { Text("80") },
                            keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                            singleLine = true,
                            shape = RoundedCornerShape(12.dp),
                            modifier = Modifier.weight(1f)
                        )
                    }
                    Spacer(Modifier.height(8.dp))
                    OutlinedTextField(
                        value = hr2,
                        onValueChange = { hr2 = it },
                        label = { Text("Nadi / Detak Jantung (bpm, opsional)", fontSize = 12.5.sp) },
                        placeholder = { Text("72") },
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number),
                        singleLine = true,
                        shape = RoundedCornerShape(12.dp),
                        modifier = Modifier.fillMaxWidth()
                    )

                    Spacer(Modifier.height(10.dp))
                    OutlinedTextField(
                        value = notes,
                        onValueChange = { notes = it },
                        label = { Text("Catatan tambahan (opsional)", fontSize = 12.5.sp) },
                        singleLine = true,
                        shape = RoundedCornerShape(12.dp),
                        modifier = Modifier.fillMaxWidth()
                    )

                    if (validAvg != null) {
                        val st = HealthClassifier.classifyBloodPressure(validAvg.first, validAvg.second, profile.bpStandard)
                        val (fg, bg) = p.statusColors(st.level)
                        Spacer(Modifier.height(12.dp))
                        Column(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clip(RoundedCornerShape(14.dp))
                                .background(bg)
                                .border(1.dp, fg.copy(alpha = 0.28f), RoundedCornerShape(14.dp))
                                .padding(horizontal = 14.dp, vertical = 12.dp),
                            verticalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            Row(
                                modifier = Modifier.fillMaxWidth(),
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalArrangement = Arrangement.SpaceBetween
                            ) {
                                Text(
                                    "Rata-rata 2x Pengukuran",
                                    fontSize = 12.sp,
                                    color = fg,
                                    fontWeight = FontWeight.SemiBold,
                                    modifier = Modifier.weight(1f)
                                )
                                Spacer(Modifier.width(8.dp))
                                StatusPill(st)
                            }
                            Row(
                                verticalAlignment = Alignment.Bottom,
                                horizontalArrangement = Arrangement.spacedBy(8.dp)
                            ) {
                                Text(
                                    "${validAvg.first} / ${validAvg.second} mmHg",
                                    style = OuraText.metricValue(p.textPrimary, 19.sp)
                                )
                                validAvg.third?.let { avgHr ->
                                    Text(
                                        "♥ $avgHr bpm",
                                        style = OuraText.metricValue(p.heartFg, 13.sp, FontWeight.SemiBold)
                                    )
                                }
                            }
                        }
                    }

                    Spacer(Modifier.height(14.dp))
                    OuraPrimaryButton(
                        text = "Simpan Rata-rata HBPM",
                        enabled = validAvg != null,
                        onClick = {
                            val avg = validAvg ?: return@OuraPrimaryButton
                            val extra = notes.trim()
                            val fullNote = "[HBPM 2x ukur: ${sys1.trim()}/${dia1.trim()} & ${sys2.trim()}/${dia2.trim()}]" +
                                if (extra.isNotEmpty()) " $extra" else ""
                            db.saveBloodPressureRecord(
                                BloodPressureRecord(
                                    systolic = avg.first,
                                    diastolic = avg.second,
                                    heartRate = avg.third,
                                    recordedAtMs = System.currentTimeMillis(),
                                    notes = fullNote
                                )
                            )
                            CatatSehatWidgetProvider.pushSnapshotFromDb(ctx)
                            onDataChanged()
                            onBack()
                        },
                        modifier = Modifier.fillMaxWidth()
                    )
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
