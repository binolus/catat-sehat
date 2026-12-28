package id.catatsehat.catat_sehat.ui.screens

import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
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
import java.util.Date
import java.util.Locale

@Composable
fun ProfileTabContent(
    profile: UserProfile,
    stats: ProfileStats,
    onProfileUpdated: (UserProfile) -> Unit,
    onOpenFamilyProfiles: () -> Unit,
    onMessage: (String) -> Unit
) {
    val ctx = LocalContext.current
    val db = remember { DatabaseHelper.getInstance(ctx) }
    val p = LocalOuraPalette.current
    val scope = rememberCoroutineScope()

    var name by remember(profile.id, profile.name) { mutableStateOf(profile.name) }
    var gender by remember(profile.id, profile.gender) { mutableStateOf(profile.gender) }
    var pendingPdfDays by remember { mutableStateOf<Int?>(90) }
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

    val pdfSaver = rememberLauncherForActivityResult(ActivityResultContracts.CreateDocument("application/pdf")) { uri: Uri? ->
        if (uri != null) {
            scope.launch {
                runCatching {
                    val bytes = withContext(Dispatchers.IO) { PdfReportService.generateSummaryPdf(ctx, pendingPdfDays) }
                    withContext(Dispatchers.IO) {
                        ctx.contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
                    }
                    onMessage("Ringkasan PDF dokter berhasil disimpan.")
                }.onFailure { onMessage("Gagal membuat PDF: ${it.message}") }
            }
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
                        Text("Ekspor Ringkasan PDF untuk Dokter", fontSize = 15.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                        Text("Buat ringkasan A4 (30 hari / 90 hari / seluruh riwayat)", fontSize = 12.sp, color = p.textMuted)
                    }
                    Icon(Icons.Rounded.ChevronRight, contentDescription = null, tint = p.stone)
                }
            }
        }

        // Clinical Reference Standards Overview
        item {
            OuraCard {
                Text("STANDAR RUJUKAN AKTIF", style = OuraText.eyebrow(p.textMuted))
                Spacer(Modifier.height(8.dp))
                val rows = listOf(
                    "IMT" to profile.bmiStandard.label,
                    "Tekanan Darah" to profile.bpStandard.label,
                    "Gula Darah" to profile.bloodSugarStandard.label,
                    "Kolesterol" to profile.cholesterolStandard.label,
                    "Asam Urat" to profile.uricAcidStandard.label,
                    "Fungsi Hati" to profile.liverStandard.label,
                    "Fungsi Ginjal" to profile.kidneyStandard.label
                )
                rows.forEachIndexed { idx, (k, v) ->
                    Row(
                        modifier = Modifier.fillMaxWidth().padding(vertical = 5.dp),
                        horizontalArrangement = Arrangement.SpaceBetween
                    ) {
                        Text(k, fontSize = 12.5.sp, color = p.textSecondary)
                        Spacer(Modifier.width(10.dp))
                        Text(v, fontSize = 12.sp, fontWeight = FontWeight.SemiBold, color = p.textPrimary)
                    }
                    if (idx < rows.lastIndex) HorizontalDivider(color = p.border)
                }
            }
        }
    }

    if (showPdfPicker) {
        AlertDialog(
            onDismissRequest = { showPdfPicker = false },
            title = { Text("Pilih Periode Laporan PDF") },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    listOf(30 to "30 Hari Terakhir", 90 to "90 Hari Terakhir", null to "Seluruh Riwayat").forEach { (days, lbl) ->
                        OuraSecondaryButton(
                            text = lbl,
                            onClick = {
                                pendingPdfDays = days
                                showPdfPicker = false
                                val stamp = SimpleDateFormat("yyyyMMdd", Locale.US).format(Date())
                                pdfSaver.launch("ringkasan_catat_sehat_$stamp.pdf")
                            },
                            modifier = Modifier.fillMaxWidth()
                        )
                    }
                }
            },
            confirmButton = {},
            dismissButton = { TextButton(onClick = { showPdfPicker = false }) { Text("Batal") } }
        )
    }
}

@Composable
fun SettingsTabContent(
    profile: UserProfile,
    availableUpdate: UpdateInfo?,
    onProfileUpdated: (UserProfile) -> Unit,
    onDataRestored: () -> Unit,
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
    var checkingUpdate by remember { mutableStateOf(false) }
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
                    text = if (checkingUpdate) "Memeriksa..." else (availableUpdate?.let { "Unduh v${it.latestVersion}" } ?: "Cek Pembaruan Aplikasi"),
                    enabled = !checkingUpdate,
                    icon = Icons.Rounded.SystemUpdate,
                    onClick = {
                        scope.launch {
                            checkingUpdate = true
                            runCatching {
                                val info = UpdateService.checkForUpdate()
                                if (info.hasUpdate && info.downloadUrl != null) {
                                    onMessage("Mengunduh v${info.latestVersion}...")
                                    UpdateService.downloadAndInstallApk(ctx, info.downloadUrl, info.latestVersion)
                                } else {
                                    onMessage("Aplikasi sudah versi terbaru (v${info.currentVersion}).")
                                }
                            }.onFailure { onMessage("Gagal memeriksa pembaruan (cek koneksi internet).") }
                            checkingUpdate = false
                        }
                    },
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
