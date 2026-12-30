package id.catatsehat.catat_sehat.ui.screens

import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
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
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.health.connect.client.PermissionController
import id.catatsehat.catat_sehat.BuildConfig
import id.catatsehat.catat_sehat.CatatSehatWidgetProvider
import id.catatsehat.catat_sehat.data.*
import id.catatsehat.catat_sehat.models.*
import id.catatsehat.catat_sehat.ui.components.*
import id.catatsehat.catat_sehat.ui.theme.LocalOuraPalette
import id.catatsehat.catat_sehat.ui.theme.OuraText
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.TimeZone

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ProfileTabContent(
    profile: UserProfile,
    stats: ProfileStats,
    onProfileUpdated: (UserProfile) -> Unit,
    onOpenFamilyProfiles: () -> Unit,
    onOpenPdfPreview: (PdfPeriodSpec) -> Unit,
    onMessage: (String) -> Unit
) {
    val ctx = LocalContext.current
    val db = remember { DatabaseHelper.getInstance(ctx) }
    val p = LocalOuraPalette.current

    var name by remember(profile.id, profile.name) { mutableStateOf(profile.name) }
    var gender by remember(profile.id, profile.gender) { mutableStateOf(profile.gender) }
    var showPdfPicker by remember { mutableStateOf(false) }

    val photoPicker = rememberLauncherForActivityResult(ActivityResultContracts.GetContent()) { uri: Uri? ->
        if (uri != null) {
            runCatching {
                val dest = File(ctx.filesDir, "profile_avatar_${System.currentTimeMillis()}.jpg")
                ctx.contentResolver.openInputStream(uri)?.use { input ->
                    dest.outputStream().use { output -> input.copyTo(output) }
                }
                val updated = profile.copy(name = name.trim().ifEmpty { profile.name }, gender = gender, photoPath = dest.absolutePath)
                db.saveProfile(updated)
                onProfileUpdated(updated)
                onMessage("Foto profil disimpan secara lokal.")
            }.onFailure { onMessage("Gagal memilih foto.") }
        }
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize().background(p.canvas),
        contentPadding = PaddingValues(16.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item {
            Text("Profil Kesehatan", style = OuraText.editorial(p.textPrimary, 22.sp))
        }

        // Avatar & Stats Card
        item {
            OuraCard {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    ProfileAvatar(
                        name = profile.name,
                        photoPath = profile.photoPath,
                        size = 64.dp,
                        onClick = { photoPicker.launch("image/*") }
                    )
                    Spacer(Modifier.width(14.dp))
                    Column(modifier = Modifier.weight(1f)) {
                        Text(profile.name, style = OuraText.editorial(p.textPrimary, 20.sp))
                        Text("${profile.gender.label} · 100% Lokal & Privat", fontSize = 12.sp, color = p.textMuted)
                        Spacer(Modifier.height(6.dp))
                        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                            Text("${stats.totalRecords} catatan", style = OuraText.metricValue(p.stone, 12.5.sp))
                            Text("${stats.activeMedications} obat aktif", style = OuraText.metricValue(p.stone, 12.5.sp))
                        }
                    }
                }
                Spacer(Modifier.height(14.dp))
                OutlinedTextField(
                    value = name,
                    onValueChange = { name = it },
                    label = { Text("Nama Panggilan") },
                    singleLine = true,
                    shape = RoundedCornerShape(12.dp),
                    modifier = Modifier.fillMaxWidth()
                )
                Spacer(Modifier.height(10.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Gender.entries.forEach { g ->
                        val sel = g == gender
                        Box(
                            modifier = Modifier
                                .weight(1f)
                                .clip(CircleShape)
                                .background(if (sel) p.stone else p.surfaceAlt)
                                .border(p.borderWidth, if (sel) p.stone else p.border, CircleShape)
                                .clickable { gender = g }
                                .padding(vertical = 10.dp),
                            contentAlignment = Alignment.Center
                        ) {
                            Text(g.label, fontSize = 13.sp, fontWeight = FontWeight.Bold, color = if (sel) p.card else p.textPrimary)
                        }
                    }
                }
                Spacer(Modifier.height(14.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    OuraSecondaryButton("Ganti Foto", onClick = { photoPicker.launch("image/*") }, modifier = Modifier.weight(1f))
                    OuraPrimaryButton(
                        text = "Simpan Profil",
                        onClick = {
                            val updated = profile.copy(name = name.trim().ifEmpty { "Pengguna" }, gender = gender)
                            db.saveProfile(updated)
                            CatatSehatWidgetProvider.pushSnapshotFromDb(ctx)
                            onProfileUpdated(updated)
                            onMessage("Profil diperbarui.")
                        },
                        modifier = Modifier.weight(1.3f)
                    )
                }
            }
        }

        // Family Profiles Card
        item {
            OuraCard(onClick = onOpenFamilyProfiles) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Outlined.Group, contentDescription = null, tint = p.stone)
                    Spacer(Modifier.width(12.dp))
                    Column(modifier = Modifier.weight(1f)) {
                        Text("Multi-Profil Keluarga", fontSize = 15.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                        Text("Kelola catatan terpisah untuk anggota keluarga", fontSize = 12.sp, color = p.textMuted)
                    }
                    Icon(Icons.Rounded.ChevronRight, contentDescription = null, tint = p.stone)
                }
            }
        }

        // Doctor PDF Summary Card
        item {
            OuraCard(onClick = { showPdfPicker = true }) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Icon(Icons.Outlined.PictureAsPdf, contentDescription = null, tint = p.stone)
                    Spacer(Modifier.width(12.dp))
                    Column(modifier = Modifier.weight(1f)) {
                        Text("Ringkasan PDF untuk Dokter", fontSize = 15.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                        Text("Pratinjau halaman A4 sebelum simpan atau bagikan", fontSize = 12.sp, color = p.textMuted)
                    }
                    Icon(Icons.Rounded.ChevronRight, contentDescription = null, tint = p.stone)
                }
            }
        }
    }

    if (showPdfPicker) {
        val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
        val todayEnd = remember {
            Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, 23); set(Calendar.MINUTE, 59); set(Calendar.SECOND, 59); set(Calendar.MILLISECOND, 999)
            }.timeInMillis
        }
        val thirtyDaysAgoStart = remember {
            Calendar.getInstance().apply {
                add(Calendar.DAY_OF_YEAR, -29)
                set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0); set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
            }.timeInMillis
        }
        var customStartMs by remember { mutableStateOf(thirtyDaysAgoStart) }
        var customEndMs by remember { mutableStateOf(todayEnd) }
        var pickingStartDate by remember { mutableStateOf(false) }
        var pickingEndDate by remember { mutableStateOf(false) }

        ModalBottomSheet(
            onDismissRequest = { showPdfPicker = false },
            sheetState = sheetState,
            containerColor = p.card
        ) {
            Column(
                modifier = Modifier
                    .fillMaxWidth()
                    .navigationBarsPadding()
                    .padding(horizontal = 20.dp)
                    .padding(bottom = 20.dp)
                    .verticalScroll(rememberScrollState()),
                verticalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                Text("Pilih Periode Laporan PDF", style = OuraText.editorial(p.textPrimary, 20.sp))
                Text(
                    "Pratinjau halaman A4 akan tampil di layar sebelum Anda simpan atau bagikan.",
                    fontSize = 12.5.sp,
                    color = p.textMuted
                )
                Spacer(Modifier.height(2.dp))
                listOf(
                    PdfPeriodSpec(daysWindow = 30, label = "30 Hari Terakhir"),
                    PdfPeriodSpec(daysWindow = 90, label = "90 Hari Terakhir"),
                    PdfPeriodSpec(daysWindow = null, label = "Seluruh Riwayat")
                ).forEach { spec ->
                    OuraSecondaryButton(
                        text = spec.label,
                        onClick = {
                            showPdfPicker = false
                            onOpenPdfPreview(spec)
                        },
                        modifier = Modifier.fillMaxWidth()
                    )
                }

                Spacer(Modifier.height(4.dp))
                HorizontalDivider(color = p.border)
                Spacer(Modifier.height(2.dp))
                Text("RENTANG TANGGAL KUSTOM", style = OuraText.eyebrow(p.textMuted))

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    Column(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(12.dp))
                            .background(p.surfaceAlt)
                            .border(p.borderWidth, p.border, RoundedCornerShape(12.dp))
                            .clickable { pickingStartDate = true }
                            .padding(horizontal = 12.dp, vertical = 10.dp)
                    ) {
                        Text("Dari Tanggal", fontSize = 11.sp, color = p.textMuted)
                        Spacer(Modifier.height(2.dp))
                        Text(Formatters.shortDate(customStartMs), fontSize = 13.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                    }
                    Column(
                        modifier = Modifier
                            .weight(1f)
                            .clip(RoundedCornerShape(12.dp))
                            .background(p.surfaceAlt)
                            .border(p.borderWidth, p.border, RoundedCornerShape(12.dp))
                            .clickable { pickingEndDate = true }
                            .padding(horizontal = 12.dp, vertical = 10.dp)
                    ) {
                        Text("Sampai Tanggal", fontSize = 11.sp, color = p.textMuted)
                        Spacer(Modifier.height(2.dp))
                        Text(Formatters.shortDate(customEndMs), fontSize = 13.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                    }
                }

                OuraPrimaryButton(
                    text = "Lihat Pratinjau Rentang Ini",
                    onClick = {
                        val s = minOf(customStartMs, customEndMs)
                        val e = maxOf(customStartMs, customEndMs)
                        showPdfPicker = false
                        onOpenPdfPreview(
                            PdfPeriodSpec(
                                daysWindow = null,
                                startMs = s,
                                endMs = e,
                                label = "${Formatters.shortDate(s)} - ${Formatters.shortDate(e)}"
                            )
                        )
                    },
                    modifier = Modifier.fillMaxWidth()
                )
            }
        }

        if (pickingStartDate) {
            val dpState = rememberDatePickerState(initialSelectedDateMillis = customStartMs)
            DatePickerDialog(
                onDismissRequest = { pickingStartDate = false },
                confirmButton = {
                    TextButton(onClick = {
                        dpState.selectedDateMillis?.let { utcMs ->
                            val utcCal = Calendar.getInstance(TimeZone.getTimeZone("UTC")).apply { timeInMillis = utcMs }
                            customStartMs = Calendar.getInstance().apply {
                                set(utcCal.get(Calendar.YEAR), utcCal.get(Calendar.MONTH), utcCal.get(Calendar.DAY_OF_MONTH), 0, 0, 0)
                                set(Calendar.MILLISECOND, 0)
                            }.timeInMillis
                        }
                        pickingStartDate = false
                    }) { Text("Pilih") }
                },
                dismissButton = { TextButton(onClick = { pickingStartDate = false }) { Text("Batal") } }
            ) {
                DatePicker(state = dpState)
            }
        }

        if (pickingEndDate) {
            val dpState = rememberDatePickerState(initialSelectedDateMillis = customEndMs)
            DatePickerDialog(
                onDismissRequest = { pickingEndDate = false },
                confirmButton = {
                    TextButton(onClick = {
                        dpState.selectedDateMillis?.let { utcMs ->
                            val utcCal = Calendar.getInstance(TimeZone.getTimeZone("UTC")).apply { timeInMillis = utcMs }
                            customEndMs = Calendar.getInstance().apply {
                                set(utcCal.get(Calendar.YEAR), utcCal.get(Calendar.MONTH), utcCal.get(Calendar.DAY_OF_MONTH), 23, 59, 59)
                                set(Calendar.MILLISECOND, 999)
                            }.timeInMillis
                        }
                        pickingEndDate = false
                    }) { Text("Pilih") }
                },
                dismissButton = { TextButton(onClick = { pickingEndDate = false }) { Text("Batal") } }
            ) {
                DatePicker(state = dpState)
            }
        }
    }
}

@Composable
fun SettingsTabContent(
    profile: UserProfile,
    availableUpdate: UpdateInfo?,
    onProfileUpdated: (UserProfile) -> Unit,
    onDataRestored: () -> Unit,
    onOpenUpdateScreen: () -> Unit,
    onMessage: (String) -> Unit
) {
    val ctx = LocalContext.current
    val db = remember { DatabaseHelper.getInstance(ctx) }
    val p = LocalOuraPalette.current
    val scope = rememberCoroutineScope()

    var backupCfg by remember { mutableStateOf(db.getBackupReminderConfig()) }
    var showExportDialog by remember { mutableStateOf(false) }
    var exportPassword by remember { mutableStateOf("") }
    var exportAllProfiles by remember { mutableStateOf(false) }
    var pendingRestoreBytes by remember { mutableStateOf<ByteArray?>(null) }
    var restorePassword by remember { mutableStateOf("") }
    var restoreMode by remember { mutableStateOf(RestoreMode.MERGE) }
    var hcStatus by remember { mutableStateOf(HealthConnectManager.getStatus(ctx)) }
    var hcHasPerm by remember { mutableStateOf(false) }
    var hcLastSync by remember { mutableStateOf(db.getHealthConnectLastSyncMs()) }

    LaunchedEffect(Unit) {
        hcHasPerm = HealthConnectManager.hasPermissions(ctx)
    }

    val hcPermLauncher = rememberLauncherForActivityResult(
        PermissionController.createRequestPermissionResultContract()
    ) { granted ->
        hcHasPerm = granted.containsAll(HealthConnectManager.requiredPermissions)
        onMessage(if (hcHasPerm) "Izin Health Connect diberikan." else "Izin Health Connect belum lengkap.")
    }

    val backupSaver = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("application/octet-stream")) { uri: Uri? ->
        if (uri != null) {
            scope.launch {
                runCatching {
                    val bytes = withContext(Dispatchers.IO) {
                        val json = db.exportBackupJson(allProfiles = exportAllProfiles)
                        CatatSehatBackupCodec.encode(json, exportPassword.takeIf { it.isNotBlank() })
                    }
                    withContext(Dispatchers.IO) {
                        ctx.contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
                        db.markBackupCompleted()
                    }
                    backupCfg = db.getBackupReminderConfig()
                    exportPassword = ""
                    onMessage("Cadangan .catatsehat berhasil disimpan.")
                }.onFailure { onMessage("Gagal mengekspor cadangan: ${it.message}") }
            }
        }
    }

    val backupOpener = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { uri: Uri? ->
        if (uri != null) {
            scope.launch {
                runCatching {
                    val bytes = withContext(Dispatchers.IO) {
                        ctx.contentResolver.openInputStream(uri)?.use { it.readBytes() } ?: ByteArray(0)
                    }
                    pendingRestoreBytes = bytes
                    restorePassword = ""
                }.onFailure { onMessage("Gagal membaca file: ${it.message}") }
            }
        }
    }

    fun updateProfile(transform: (UserProfile) -> UserProfile) {
        val next = transform(profile)
        db.saveProfile(next)
        CatatSehatWidgetProvider.pushSnapshotFromDb(ctx)
        NotificationService.syncAllReminders(ctx)
        onProfileUpdated(next)
    }

    LazyColumn(
        modifier = Modifier.fillMaxSize().background(p.canvas),
        contentPadding = PaddingValues(16.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        item { Text("Pengaturan", style = OuraText.editorial(p.textPrimary, 22.sp)) }

        // 1. Tampilan & Aksesibilitas
        item {
            OuraCard {
                Text("TAMPILAN & AKSESIBILITAS", style = OuraText.eyebrow(p.textMuted))
                Spacer(Modifier.height(10.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    AppThemeMode.entries.forEach { mode ->
                        val sel = mode == profile.themeMode
                        Box(
                            modifier = Modifier
                                .weight(1f)
                                .clip(CircleShape)
                                .background(if (sel) p.stone else p.surfaceAlt)
                                .border(p.borderWidth, if (sel) p.stone else p.border, CircleShape)
                                .clickable { updateProfile { it.copy(themeMode = mode) } }
                                .padding(vertical = 10.dp),
                            contentAlignment = Alignment.Center
                        ) {
                            Text(mode.label, fontSize = 12.5.sp, fontWeight = FontWeight.Bold, color = if (sel) p.card else p.textPrimary)
                        }
                    }
                }
                Spacer(Modifier.height(12.dp))
                SettingsToggleRow("Teks Besar (Ramah Lansia)", "Perbesar ukuran tulisan di seluruh layar", profile.largeTextEnabled) { v ->
                    updateProfile { it.copy(largeTextEnabled = v) }
                }
                HorizontalDivider(color = p.border, modifier = Modifier.padding(vertical = 8.dp))
                SettingsToggleRow("Kontras Tinggi", "Garis batas dan kontras warna lebih tegas", profile.highContrastEnabled) { v ->
                    updateProfile { it.copy(highContrastEnabled = v) }
                }
            }
        }

        // 2. Privasi & Notifikasi
        item {
            OuraCard {
                Text("PRIVASI & NOTIFIKASI", style = OuraText.eyebrow(p.textMuted))
                Spacer(Modifier.height(10.dp))
                SettingsToggleRow("Kunci Aplikasi (Biometrik / PIN)", "Minta sidik jari atau PIN HP saat membuka aplikasi", profile.appLockEnabled) { v ->
                    updateProfile { it.copy(appLockEnabled = v) }
                }
                HorizontalDivider(color = p.border, modifier = Modifier.padding(vertical = 8.dp))
                SettingsToggleRow("Pengingat Minum Obat", "Aktifkan notifikasi lokal sesuai jadwal", profile.medReminderEnabled) { v ->
                    updateProfile { it.copy(medReminderEnabled = v) }
                }
                HorizontalDivider(color = p.border, modifier = Modifier.padding(vertical = 8.dp))
                SettingsToggleRow("Peringatan Stok Obat Menipis", "Beri tahu saat sisa obat mencapai batas minimum", profile.lowStockAlertEnabled) { v ->
                    updateProfile { it.copy(lowStockAlertEnabled = v) }
                }
            }
        }

        // 3. Cadangan .catatsehat (AES-256-GCM + Android SAF)
        item {
            OuraCard {
                Text("CADANGAN & PEMULIHAN (.CATATSEHAT)", style = OuraText.eyebrow(p.textMuted))
                Spacer(Modifier.height(6.dp))
                Text(
                    "Simpan langsung ke Google Drive, OneDrive, atau memori HP lewat Android SAF dengan enkripsi opsional AES-256-GCM. Kompatibel penuh dengan backup v1.x.",
                    fontSize = 12.5.sp,
                    color = p.textSecondary,
                    lineHeight = 18.sp
                )
                Spacer(Modifier.height(12.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    OuraPrimaryButton(
                        text = "Ekspor",
                        icon = Icons.Outlined.CloudUpload,
                        onClick = { showExportDialog = true },
                        modifier = Modifier.weight(1f)
                    )
                    OuraSecondaryButton(
                        text = "Pulihkan",
                        icon = Icons.Rounded.Restore,
                        onClick = { backupOpener.launch(arrayOf("*/*")) },
                        modifier = Modifier.weight(1f)
                    )
                }
                HorizontalDivider(color = p.border, modifier = Modifier.padding(vertical = 12.dp))
                SettingsToggleRow(
                    "Pengingat Cadangan Berkala",
                    "Ingatkan tiap ${backupCfg.intervalDays} hari${backupCfg.lastBackupAtMs?.let { " · Terakhir ${Formatters.shortDate(it)}" }.orEmpty()}",
                    backupCfg.enabled
                ) { v ->
                    db.saveBackupReminderConfig(v, backupCfg.intervalDays)
                    backupCfg = db.getBackupReminderConfig()
                }
            }
        }

        // 4. Android Health Connect
        item {
            OuraCard {
                Text("ANDROID HEALTH CONNECT", style = OuraText.eyebrow(p.textMuted))
                Spacer(Modifier.height(6.dp))
                val statusText = when {
                    hcStatus != HealthConnectStatus.AVAILABLE -> "Health Connect belum tersedia di perangkat ini."
                    hcHasPerm -> "Terhubung · Siap impor SpO2 & Durasi Tidur.${hcLastSync?.let { "\nSinkron terakhir: ${Formatters.dateTime(it)}" }.orEmpty()}"
                    else -> "Tersedia · Berikan izin baca lokal untuk impor data smartwatch."
                }
                Text(statusText, fontSize = 12.5.sp, color = p.textSecondary, lineHeight = 18.sp)
                Spacer(Modifier.height(10.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    if (hcStatus == HealthConnectStatus.AVAILABLE && !hcHasPerm) {
                        OuraSecondaryButton(
                            text = "Beri Izin",
                            onClick = { hcPermLauncher.launch(HealthConnectManager.requiredPermissions) },
                            modifier = Modifier.weight(1f)
                        )
                    } else if (hcStatus == HealthConnectStatus.AVAILABLE) {
                        OuraSecondaryButton(
                            text = "Sinkron 14 Hari",
                            icon = Icons.Rounded.Sync,
                            onClick = {
                                scope.launch {
                                    runCatching {
                                        val res = HealthConnectManager.syncRecentData(ctx, 14)
                                        hcLastSync = db.getHealthConnectLastSyncMs()
                                        onDataRestored()
                                        onMessage("Impor selesai: ${res.importedSpo2} SpO2, ${res.importedSleep} tidur.")
                                    }.onFailure { onMessage("Gagal sinkron: ${it.message}") }
                                }
                            },
                            modifier = Modifier.weight(1f)
                        )
                    }
                    OuraSecondaryButton(
                        text = "Buka HC",
                        onClick = { HealthConnectManager.openSettings(ctx) },
                        modifier = Modifier.weight(1f)
                    )
                }
            }
        }

        // 5. Pembaruan & Tentang Aplikasi
        item {
            OuraCard {
                Text("TENTANG & PEMBARUAN", style = OuraText.eyebrow(p.textMuted))
                Spacer(Modifier.height(6.dp))
                Text("Catat Sehat v${BuildConfig.VERSION_NAME} (Native Kotlin)", fontSize = 14.5.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                Text("Lisensi GPLv3 · 100% Offline & Privat", fontSize = 12.sp, color = p.textMuted)
                Spacer(Modifier.height(12.dp))
                OuraSecondaryButton(
                    text = availableUpdate?.let { "Pembaruan v${it.latestVersion} Tersedia" } ?: "Cek Pembaruan & Catatan Rilis",
                    icon = Icons.Rounded.SystemUpdate,
                    onClick = onOpenUpdateScreen,
                    modifier = Modifier.fillMaxWidth()
                )
            }
        }
    }

    // Export Options Dialog
    if (showExportDialog) {
        AlertDialog(
            onDismissRequest = { showExportDialog = false },
            title = { Text("Ekspor Cadangan .catatsehat") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        listOf(false to "Profil Aktif", true to "Semua Profil").forEach { (all, lbl) ->
                            val sel = exportAllProfiles == all
                            Box(
                                modifier = Modifier
                                    .weight(1f)
                                    .clip(RoundedCornerShape(12.dp))
                                    .background(if (sel) p.card else p.surfaceAlt)
                                    .border(if (sel) 1.5.dp else p.borderWidth, if (sel) p.stone else p.border, RoundedCornerShape(12.dp))
                                    .clickable { exportAllProfiles = all }
                                    .padding(10.dp),
                                contentAlignment = Alignment.Center
                            ) { Text(lbl, fontSize = 12.sp, fontWeight = FontWeight.Bold, color = p.textPrimary) }
                        }
                    }
                    OutlinedTextField(
                        value = exportPassword,
                        onValueChange = { exportPassword = it },
                        label = { Text("Kata Sandi Enkripsi (opsional)") },
                        visualTransformation = PasswordVisualTransformation(),
                        singleLine = true,
                        modifier = Modifier.fillMaxWidth()
                    )
                }
            },
            confirmButton = {
                Button(onClick = {
                    showExportDialog = false
                    val stamp = SimpleDateFormat("yyyyMMdd_HHmm", Locale.US).format(Date())
                    val suffix = if (exportAllProfiles) "_semua_profil" else ""
                    backupSaver.launch("catat_sehat_$stamp$suffix.catatsehat")
                }) { Text("Pilih Lokasi Simpan") }
            },
            dismissButton = { TextButton(onClick = { showExportDialog = false }) { Text("Batal") } }
        )
    }

    // Restore Confirmation Dialog
    pendingRestoreBytes?.let { bytes ->
        val encrypted = remember(bytes) { CatatSehatBackupCodec.isEncrypted(bytes) }
        AlertDialog(
            onDismissRequest = { pendingRestoreBytes = null },
            title = { Text("Pulihkan Cadangan") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    Text(
                        if (encrypted) "File ini terenkripsi AES-256-GCM. Masukkan kata sandinya."
                        else "Pilih mode pemulihan data:",
                        fontSize = 13.sp
                    )
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        listOf(RestoreMode.MERGE to "Gabungkan", RestoreMode.OVERWRITE to "Timpa").forEach { (m, lbl) ->
                            val sel = restoreMode == m
                            Box(
                                modifier = Modifier
                                    .weight(1f)
                                    .clip(CircleShape)
                                    .background(if (sel) p.stone else p.surfaceAlt)
                                    .clickable { restoreMode = m }
                                    .padding(vertical = 8.dp),
                                contentAlignment = Alignment.Center
                            ) { Text(lbl, fontSize = 12.sp, fontWeight = FontWeight.Bold, color = if (sel) p.card else p.textPrimary) }
                        }
                    }
                    if (encrypted) {
                        OutlinedTextField(
                            value = restorePassword,
                            onValueChange = { restorePassword = it },
                            label = { Text("Kata Sandi Backup") },
                            visualTransformation = PasswordVisualTransformation(),
                            singleLine = true,
                            modifier = Modifier.fillMaxWidth()
                        )
                    }
                }
            },
            confirmButton = {
                Button(onClick = {
                    scope.launch {
                        runCatching {
                            val res = withContext(Dispatchers.IO) {
                                val json = CatatSehatBackupCodec.decode(bytes, restorePassword.takeIf { it.isNotBlank() })
                                db.importBackupJson(json, restoreMode)
                            }
                            pendingRestoreBytes = null
                            NotificationService.syncAllReminders(ctx)
                            CatatSehatWidgetProvider.pushSnapshotFromDb(ctx)
                            onDataRestored()
                            onMessage("Pulih selesai: ${res.addedRecords} data ditambah (${res.skippedDuplicates} duplikat dilewati).")
                        }.onFailure { onMessage(it.message ?: "Gagal memulihkan cadangan.") }
                    }
                }) { Text("Pulihkan") }
            },
            dismissButton = { TextButton(onClick = { pendingRestoreBytes = null }) { Text("Batal") } }
        )
    }
}

@Composable
private fun SettingsToggleRow(title: String, subtitle: String, checked: Boolean, onCheckedChange: (Boolean) -> Unit) {
    val p = LocalOuraPalette.current
    Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.fillMaxWidth()) {
        Column(modifier = Modifier.weight(1f)) {
            Text(title, fontSize = 14.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
            Text(subtitle, fontSize = 12.sp, color = p.textMuted)
        }
        Spacer(Modifier.width(8.dp))
        Switch(checked = checked, onCheckedChange = onCheckedChange)
    }
}
