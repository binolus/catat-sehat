package id.catatsehat.catat_sehat.ui.screens

import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.outlined.Settings
import androidx.compose.material.icons.outlined.VerifiedUser
import androidx.compose.material.icons.rounded.OpenInNew
import androidx.compose.material.icons.rounded.Sync
import androidx.compose.material.icons.rounded.Visibility
import androidx.compose.material.icons.rounded.Watch
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.health.connect.client.PermissionController
import id.catatsehat.catat_sehat.data.DatabaseHelper
import id.catatsehat.catat_sehat.data.HealthConnectManager
import id.catatsehat.catat_sehat.data.HealthConnectStatus
import id.catatsehat.catat_sehat.data.HealthConnectSyncResult
import id.catatsehat.catat_sehat.models.MetricCardType
import id.catatsehat.catat_sehat.ui.components.Formatters
import id.catatsehat.catat_sehat.ui.components.OuraCard
import id.catatsehat.catat_sehat.ui.components.OuraPrimaryButton
import id.catatsehat.catat_sehat.ui.components.OuraSecondaryButton
import id.catatsehat.catat_sehat.ui.theme.LocalOuraPalette
import id.catatsehat.catat_sehat.ui.theme.OuraText
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HealthConnectScreen(
    onBack: () -> Unit,
    onDataChanged: () -> Unit,
    onMessage: (String) -> Unit
) {
    val ctx = LocalContext.current
    val db = remember { DatabaseHelper.getInstance(ctx) }
    val p = LocalOuraPalette.current
    val scope = rememberCoroutineScope()

    var status by remember { mutableStateOf(HealthConnectManager.getStatus(ctx)) }
    var hasPerm by remember { mutableStateOf(false) }
    var syncing by remember { mutableStateOf(false) }
    var selectedDays by remember { mutableStateOf(14) }
    var lastSyncMs by remember { mutableStateOf(db.getHealthConnectLastSyncMs()) }
    var lastResult by remember { mutableStateOf<HealthConnectSyncResult?>(null) }
    var hasHiddenSyncedCards by remember { mutableStateOf(false) }

    LaunchedEffect(Unit) {
        status = HealthConnectManager.getStatus(ctx)
        hasPerm = HealthConnectManager.hasPermissions(ctx)
    }

    val permLauncher = rememberLauncherForActivityResult(
        PermissionController.createRequestPermissionResultContract()
    ) { granted ->
        hasPerm = granted.containsAll(HealthConnectManager.requiredPermissions)
        onMessage(
            if (hasPerm) "Izin baca Health Connect disetujui."
            else "Izin belum lengkap. Pastikan Detak Jantung, SpO2, dan Tidur diizinkan."
        )
    }

    fun checkHiddenCards(res: HealthConnectSyncResult) {
        val cards = db.getCardSettings()
        val needSpo2 = res.importedSpo2 > 0 && cards.any { it.type == MetricCardType.SPO2_TEMP && !it.visible }
        val needSleep = res.importedSleep > 0 && cards.any { it.type == MetricCardType.SLEEP && !it.visible }
        hasHiddenSyncedCards = needSpo2 || needSleep
    }

    fun enableSyncedCards() {
        val res = lastResult ?: return
        val updated = db.getCardSettings().map { c ->
            when {
                c.type == MetricCardType.SPO2_TEMP && res.importedSpo2 > 0 -> c.copy(visible = true)
                c.type == MetricCardType.SLEEP && res.importedSleep > 0 -> c.copy(visible = true)
                else -> c
            }
        }
        db.saveCardSettings(updated)
        hasHiddenSyncedCards = false
        onDataChanged()
        onMessage("Kartu SpO2/Tidur sekarang ditampilkan di Beranda.")
    }

    val statusOk = status == HealthConnectStatus.AVAILABLE
    val statusLabel = when (status) {
        HealthConnectStatus.AVAILABLE -> "Health Connect Tersedia"
        HealthConnectStatus.UPDATE_REQUIRED -> "Perlu Instal / Perbarui Health Connect"
        HealthConnectStatus.UNAVAILABLE -> "Tidak Didukung di Perangkat Ini"
    }

    Scaffold(
        containerColor = p.canvas,
        topBar = {
            TopAppBar(
                title = { Text("Android Health Connect", style = OuraText.editorial(p.textPrimary, 20.sp)) },
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(Icons.AutoMirrored.Rounded.ArrowBack, "Kembali", tint = p.textPrimary)
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = p.canvas)
            )
        }
    ) { inner ->
        LazyColumn(
            modifier = Modifier.fillMaxSize().padding(inner),
            contentPadding = PaddingValues(16.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp)
        ) {
            // Status Card
            item {
                OuraCard {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Box(
                            modifier = Modifier
                                .size(42.dp)
                                .clip(RoundedCornerShape(12.dp))
                                .background(if (statusOk) p.normalBg else p.riskBg),
                            contentAlignment = Alignment.Center
                        ) {
                            Icon(
                                Icons.Rounded.Watch,
                                contentDescription = null,
                                tint = if (statusOk) p.normalFg else p.riskFg
                            )
                        }
                        Spacer(Modifier.width(12.dp))
                        Column(modifier = Modifier.weight(1f)) {
                            Text(statusLabel, fontSize = 15.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                            Text(
                                lastSyncMs?.let { "Sinkron terakhir: ${Formatters.dateTime(it)}" }
                                    ?: "Belum pernah disinkronkan",
                                fontSize = 12.sp,
                                color = p.textMuted
                            )
                        }
                    }
                    Spacer(Modifier.height(10.dp))
                    Text(
                        "Baca data Detak Jantung, SpO2, dan Durasi Tidur dari smartwatch atau gelang pintar secara 100% lokal di perangkat tanpa akun dan tanpa server cloud.",
                        fontSize = 12.5.sp,
                        color = p.textSecondary,
                        lineHeight = 18.sp
                    )
                }
            }

            // Range Selector & Sync Actions
            item {
                OuraCard {
                    Text("RENTANG DATA SINKRONISASI", style = OuraText.eyebrow(p.textMuted))
                    Spacer(Modifier.height(8.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        listOf(7, 14, 30).forEach { days ->
                            val sel = selectedDays == days
                            Box(
                                modifier = Modifier
                                    .weight(1f)
                                    .clip(CircleShape)
                                    .background(if (sel) p.stone else p.surfaceAlt)
                                    .border(p.borderWidth, if (sel) p.stone else p.border, CircleShape)
                                    .clickable { selectedDays = days }
                                    .padding(vertical = 9.dp),
                                contentAlignment = Alignment.Center
                            ) {
                                Text(
                                    "$days Hari",
                                    fontSize = 12.5.sp,
                                    fontWeight = FontWeight.Bold,
                                    color = if (sel) p.card else p.textPrimary
                                )
                            }
                        }
                    }
                    Spacer(Modifier.height(14.dp))
                    if (!statusOk) {
                        OuraPrimaryButton(
                            text = "Buka Health Connect",
                            icon = Icons.Rounded.OpenInNew,
                            onClick = { HealthConnectManager.openSettings(ctx) },
                            modifier = Modifier.fillMaxWidth()
                        )
                    } else if (!hasPerm) {
                        OuraPrimaryButton(
                            text = "Berikan Izin Baca Health Connect",
                            icon = Icons.Outlined.VerifiedUser,
                            onClick = { permLauncher.launch(HealthConnectManager.requiredPermissions) },
                            modifier = Modifier.fillMaxWidth()
                        )
                    } else {
                        OuraPrimaryButton(
                            text = if (syncing) "Menyinkronkan..." else "Sinkronkan Sekarang",
                            icon = Icons.Rounded.Sync,
                            enabled = !syncing,
                            onClick = {
                                scope.launch {
                                    syncing = true
                                    runCatching {
                                        val res = HealthConnectManager.syncRecentData(ctx, selectedDays)
                                        lastResult = res
                                        lastSyncMs = db.getHealthConnectLastSyncMs()
                                        checkHiddenCards(res)
                                        onDataChanged()
                                        onMessage("Sinkronisasi selesai: ${res.importedSpo2} SpO2, ${res.importedSleep} tidur baru.")
                                    }.onFailure {
                                        onMessage("Gagal sinkronisasi: ${it.message}")
                                    }
                                    syncing = false
                                }
                            },
                            modifier = Modifier.fillMaxWidth()
                        )
                    }
                    Spacer(Modifier.height(8.dp))
                    OuraSecondaryButton(
                        text = "Kelola Izin di Health Connect",
                        icon = Icons.Outlined.Settings,
                        onClick = { HealthConnectManager.openSettings(ctx) },
                        modifier = Modifier.fillMaxWidth()
                    )
                }
            }

            // Sync Summary Result
            lastResult?.let { res ->
                item {
                    OuraCard {
                        Text("HASIL SINKRONISASI TERAKHIR", style = OuraText.eyebrow(p.normalFg))
                        Spacer(Modifier.height(8.dp))
                        Text(
                            buildString {
                                append("• SpO2 tersimpan baru: ${res.importedSpo2}\n")
                                append("• Durasi tidur tersimpan baru: ${res.importedSleep}\n")
                                append("• Data detak jantung dibaca: ${res.heartRateRead}")
                                if (res.latestHeartRateBpm != null) append(" (terakhir ${res.latestHeartRateBpm} bpm)")
                                append("\n• Duplikat dilewati otomatis: ${res.skippedDuplicates}")
                            },
                            fontSize = 13.sp,
                            color = p.textPrimary,
                            lineHeight = 20.sp
                        )
                        if (hasHiddenSyncedCards) {
                            Spacer(Modifier.height(12.dp))
                            OuraSecondaryButton(
                                text = "Tampilkan Kartu SpO2 / Tidur di Beranda",
                                icon = Icons.Rounded.Visibility,
                                tint = p.normalFg,
                                onClick = ::enableSyncedCards,
                                modifier = Modifier.fillMaxWidth()
                            )
                        }
                    }
                }
            }

            // Smartwatch Connection Guide
            item {
                OuraCard {
                    Text("PANDUAN MENGHUBUNGKAN SMARTWATCH", style = OuraText.eyebrow(p.textMuted))
                    Spacer(Modifier.height(8.dp))
                    Text(
                        "1. Buka aplikasi smartwatch Anda (Samsung Health, Mi Fitness, Zepp, Fitbit, atau Realme Link lewat Google Fit).\n" +
                            "2. Aktifkan sinkronisasi ke Health Connect pada pengaturan aplikasi smartwatch.\n" +
                            "3. Kembali ke halaman ini, berikan izin baca, lalu ketuk Sinkronkan Sekarang.",
                        fontSize = 12.5.sp,
                        color = p.textSecondary,
                        lineHeight = 19.sp
                    )
                }
            }
        }
    }
}
