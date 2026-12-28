package id.catatsehat.catat_sehat.ui.screens

import android.content.Intent
import android.net.Uri
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.outlined.OpenInNew
import androidx.compose.material.icons.automirrored.rounded.ArrowBack
import androidx.compose.material.icons.automirrored.rounded.ArrowForward
import androidx.compose.material.icons.outlined.*
import androidx.compose.material.icons.rounded.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import androidx.core.graphics.drawable.toBitmap
import id.catatsehat.catat_sehat.BuildConfig
import id.catatsehat.catat_sehat.R
import id.catatsehat.catat_sehat.data.ReleaseBundle
import id.catatsehat.catat_sehat.data.ReleaseItem
import id.catatsehat.catat_sehat.data.UpdateService
import id.catatsehat.catat_sehat.ui.components.DetailScreenSkeleton
import id.catatsehat.catat_sehat.ui.components.EditorialEmptyState
import id.catatsehat.catat_sehat.ui.components.OuraCard
import id.catatsehat.catat_sehat.ui.components.OuraPrimaryButton
import id.catatsehat.catat_sehat.ui.components.OuraSecondaryButton
import id.catatsehat.catat_sehat.ui.theme.LocalOuraPalette
import id.catatsehat.catat_sehat.ui.theme.OuraText
import kotlinx.coroutines.launch
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.time.temporal.ChronoUnit
import java.util.Locale

/**
 * Full-screen update & changelog view modeled after Morphe Manager, styled in
 * Catat Sehat's Oura Warm Paper / Dark Ink-World palette.
 */
@OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)
@Composable
fun UpdateScreen(
    onBack: () -> Unit,
    onMessage: (String) -> Unit
) {
    val ctx = LocalContext.current
    val p = LocalOuraPalette.current
    val scope = rememberCoroutineScope()

    var loading by remember { mutableStateOf(true) }
    var errorMsg by remember { mutableStateOf<String?>(null) }
    var bundle by remember { mutableStateOf<ReleaseBundle?>(null) }
    var downloading by remember { mutableStateOf(false) }
    var dlBytes by remember { mutableStateOf(0L) }
    var totalBytes by remember { mutableStateOf(0L) }
    val expandedVersions = remember { mutableStateMapOf<String, Boolean>() }
    val snackbarHostState = remember { SnackbarHostState() }
    val appIconBitmap = remember(ctx) {
        runCatching {
            ContextCompat.getDrawable(ctx, R.mipmap.ic_launcher)
                ?.toBitmap(width = 144, height = 144)
                ?.asImageBitmap()
        }.getOrNull()
    }

    fun showLocalMessage(msg: String) {
        onMessage(msg)
        scope.launch { snackbarHostState.showSnackbar(msg, duration = SnackbarDuration.Short) }
    }

    fun loadReleases() {
        scope.launch {
            loading = true
            errorMsg = null
            runCatching { UpdateService.fetchReleaseBundle() }
                .onSuccess { b ->
                    bundle = b
                    b.displayReleases.firstOrNull()?.let { expandedVersions[it.version] = true }
                }
                .onFailure { errorMsg = "Gagal memuat informasi rilis. Periksa koneksi internet Anda." }
            loading = false
        }
    }

    LaunchedEffect(Unit) { loadReleases() }

    val latestRelease = bundle?.releases?.firstOrNull()
    val hasUpdate = bundle?.hasUpdate == true

    Scaffold(
        containerColor = p.canvas,
        snackbarHost = { SnackbarHost(snackbarHostState) },
        topBar = {
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(p.canvas)
                    .statusBarsPadding()
                    .padding(horizontal = 12.dp, vertical = 12.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                IconButton(onClick = onBack) {
                    Icon(Icons.AutoMirrored.Rounded.ArrowBack, contentDescription = "Kembali", tint = p.textPrimary)
                }
                Spacer(Modifier.width(4.dp))
                if (appIconBitmap != null) {
                    Image(
                        bitmap = appIconBitmap,
                        contentDescription = "Catat Sehat",
                        modifier = Modifier.size(38.dp).clip(RoundedCornerShape(10.dp))
                    )
                } else {
                    Box(
                        modifier = Modifier.size(38.dp).clip(RoundedCornerShape(10.dp)).background(p.primary),
                        contentAlignment = Alignment.Center
                    ) {
                        Icon(Icons.Rounded.Favorite, contentDescription = "Catat Sehat", tint = Color.White, modifier = Modifier.size(20.dp))
                    }
                }
                Spacer(Modifier.width(12.dp))
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        if (hasUpdate) "Pembaruan tersedia" else "Catatan Pembaruan",
                        style = OuraText.editorial(p.textPrimary, 21.sp)
                    )
                    Text(
                        "Catat Sehat · v${bundle?.latestVersion ?: BuildConfig.VERSION_NAME}",
                        fontSize = 12.5.sp,
                        color = p.textMuted
                    )
                }
            }
        },
        bottomBar = {
            if (bundle != null && latestRelease != null) {
                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .background(p.canvas)
                        .navigationBarsPadding()
                        .padding(horizontal = 16.dp, vertical = 12.dp),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    if (downloading) {
                        val frac = if (totalBytes > 0) (dlBytes.toFloat() / totalBytes).coerceIn(0f, 1f) else 0f
                        val dlMb = String.format(Locale.US, "%.1f", dlBytes / 1048576.0)
                        val totMb = if (totalBytes > 0) String.format(Locale.US, "%.1f", totalBytes / 1048576.0) else "?"
                        Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                            Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                                Text("Mengunduh v${latestRelease.version}...", fontSize = 12.5.sp, fontWeight = FontWeight.Bold, color = p.textPrimary)
                                Text("$dlMb / $totMb MB (${(frac * 100).toInt()}%)", style = OuraText.metricValue(p.textSecondary, 12.sp))
                            }
                            LinearProgressIndicator(
                                progress = { frac },
                                color = p.primary,
                                trackColor = p.surfaceAlt,
                                modifier = Modifier.fillMaxWidth().height(8.dp).clip(CircleShape)
                            )
                        }
                    }
                    OuraSecondaryButton(
                        text = "GitHub",
                        icon = Icons.AutoMirrored.Outlined.OpenInNew,
                        onClick = {
                            runCatching {
                                ctx.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(latestRelease.htmlUrl)))
                            }.onFailure {
                                showLocalMessage("Tidak dapat membuka tautan GitHub.")
                            }
                        },
                        modifier = Modifier.fillMaxWidth()
                    )
                    if (latestRelease.downloadUrl != null) {
                        val sizeStr = if (latestRelease.apkSizeBytes > 0) {
                            " (${String.format(Locale.US, "%.1f", latestRelease.apkSizeBytes / 1048576.0)} MB)"
                        } else ""
                        OuraPrimaryButton(
                            text = if (downloading) "Mengunduh..." else if (hasUpdate) "Unduh & Pasang$sizeStr" else "Unduh Ulang v${latestRelease.version}$sizeStr",
                            icon = Icons.Rounded.Download,
                            enabled = !downloading,
                            onClick = {
                                scope.launch {
                                    downloading = true
                                    dlBytes = 0L
                                    totalBytes = latestRelease.apkSizeBytes
                                    runCatching {
                                        UpdateService.downloadAndInstallApk(
                                            context = ctx,
                                            url = latestRelease.downloadUrl,
                                            version = latestRelease.version,
                                            onProgress = { d, t ->
                                                dlBytes = d
                                                if (t > 0) totalBytes = t
                                            }
                                        )
                                    }.onFailure {
                                        showLocalMessage("Gagal mengunduh APK: ${it.message}")
                                    }
                                    downloading = false
                                }
                            },
                            modifier = Modifier.fillMaxWidth()
                        )
                    }
                }
            }
        }
    ) { inner ->
        when {
            loading -> Box(Modifier.padding(inner)) { DetailScreenSkeleton() }
            errorMsg != null -> Box(Modifier.fillMaxSize().padding(inner).padding(16.dp)) {
                EditorialEmptyState(
                    icon = Icons.Outlined.CloudOff,
                    title = "Tidak dapat terhubung",
                    subtitle = errorMsg!!,
                    actionLabel = "Coba Lagi",
                    onAction = { loadReleases() }
                )
            }
            bundle != null -> {
                val b = bundle!!
                LazyColumn(
                    modifier = Modifier.fillMaxSize().padding(inner),
                    contentPadding = PaddingValues(horizontal = 16.dp, vertical = 10.dp),
                    verticalArrangement = Arrangement.spacedBy(16.dp)
                ) {
                    // Morphe-style Version Transition Summary Card
                    item {
                        OuraCard(
                            contentPadding = PaddingValues(horizontal = 18.dp, vertical = 20.dp)
                        ) {
                            Column(
                                modifier = Modifier.fillMaxWidth(),
                                horizontalAlignment = Alignment.CenterHorizontally,
                                verticalArrangement = Arrangement.spacedBy(12.dp)
                            ) {
                                Row(
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                                ) {
                                    VersionChip("v${b.currentVersion}", p.surfaceAlt, p.textSecondary)
                                    Icon(Icons.AutoMirrored.Rounded.ArrowForward, contentDescription = null, tint = p.stone, modifier = Modifier.size(18.dp))
                                    VersionChip(
                                        "v${b.latestVersion}",
                                        if (b.hasUpdate) p.primary.copy(alpha = 0.16f) else p.normalBg,
                                        if (b.hasUpdate) p.primary else p.normalFg
                                    )
                                }

                                val relCount = b.newerReleases.size
                                Text(
                                    if (relCount > 0) "$relCount rilis baru" else "Aplikasi sudah versi terbaru",
                                    fontSize = 15.5.sp,
                                    fontWeight = FontWeight.Bold,
                                    color = p.textPrimary
                                )

                                FlowRow(
                                    horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally),
                                    verticalArrangement = Arrangement.spacedBy(8.dp)
                                ) {
                                    if (b.totalFeatures > 0) {
                                        CategoryBadgePill(
                                            icon = Icons.Outlined.AutoAwesome,
                                            text = "${b.totalFeatures} fitur baru",
                                            bg = p.stone,
                                            fg = p.card
                                        )
                                    }
                                    if (b.totalFixes > 0) {
                                        CategoryBadgePill(
                                            icon = Icons.Outlined.BugReport,
                                            text = "${b.totalFixes} perbaikan",
                                            bg = p.riskBg,
                                            fg = p.riskFg
                                        )
                                    }
                                    if (b.totalOptimizations > 0) {
                                        CategoryBadgePill(
                                            icon = Icons.Outlined.Speed,
                                            text = "${b.totalOptimizations} optimasi",
                                            bg = p.normalBg,
                                            fg = p.normalFg
                                        )
                                    }
                                }
                            }
                        }
                    }

                    // Timeline Releases List
                    itemsIndexed(b.displayReleases, key = { idx, it -> "${idx}_${it.version}" }) { idx, rel ->
                        val isLatest = idx == 0
                        val expanded = expandedVersions[rel.version] ?: isLatest
                        ReleaseTimelineNode(
                            release = rel,
                            isLatest = isLatest,
                            isLast = idx == b.displayReleases.lastIndex,
                            expanded = expanded,
                            onToggle = { expandedVersions[rel.version] = !expanded }
                        )
                    }
                }
            }
        }
    }
}

@Composable
private fun VersionChip(text: String, bg: Color, fg: Color) {
    Box(
        modifier = Modifier
            .clip(CircleShape)
            .background(bg)
            .padding(horizontal = 13.dp, vertical = 6.dp)
    ) {
        Text(text, style = OuraText.metricValue(fg, 13.sp, FontWeight.Bold))
    }
}

@Composable
private fun CategoryBadgePill(icon: ImageVector, text: String, bg: Color, fg: Color) {
    Row(
        modifier = Modifier
            .clip(CircleShape)
            .background(bg)
            .padding(horizontal = 13.dp, vertical = 7.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(6.dp)
    ) {
        Icon(icon, contentDescription = null, tint = fg, modifier = Modifier.size(15.dp))
        Text(text, fontSize = 12.5.sp, fontWeight = FontWeight.Bold, color = fg)
    }
}

@Composable
private fun ReleaseTimelineNode(
    release: ReleaseItem,
    isLatest: Boolean,
    isLast: Boolean,
    expanded: Boolean,
    onToggle: () -> Unit
) {
    val p = LocalOuraPalette.current
    val dateLabel = remember(release.publishedAtIso) { formatRelativeDate(release.publishedAtIso) }
    val summaryParts = buildList {
        if (release.features.isNotEmpty()) add("${release.features.size} fitur")
        if (release.fixes.isNotEmpty()) add("${release.fixes.size} perbaikan")
        if (release.optimizations.isNotEmpty()) add("${release.optimizations.size} optimasi")
    }.joinToString(" · ")

    Row(modifier = Modifier.fillMaxWidth()) {
        // Vertical timeline track on left
        Column(
            horizontalAlignment = Alignment.CenterHorizontally,
            modifier = Modifier.width(24.dp).padding(top = 4.dp)
        ) {
            Box(
                modifier = Modifier
                    .size(14.dp)
                    .clip(CircleShape)
                    .background(if (isLatest) p.primary else p.stone.copy(alpha = 0.45f))
                    .border(2.5.dp, p.canvas, CircleShape)
            )
            if (!isLast) {
                Box(
                    modifier = Modifier
                        .width(2.dp)
                        .height(if (expanded) 180.dp else 44.dp)
                        .background(p.border)
                )
            }
        }
        Spacer(Modifier.width(10.dp))
        Column(modifier = Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Row(
                modifier = Modifier.fillMaxWidth().clickable(onClick = onToggle),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Column(modifier = Modifier.weight(1f)) {
                    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        Text("v${release.version}", style = OuraText.metricValue(p.textPrimary, 17.sp, FontWeight.ExtraBold))
                        if (isLatest) {
                            Box(
                                modifier = Modifier
                                    .clip(CircleShape)
                                    .background(p.primary.copy(alpha = 0.16f))
                                    .padding(horizontal = 9.dp, vertical = 3.dp)
                            ) {
                                Text("Terbaru", fontSize = 11.sp, fontWeight = FontWeight.Bold, color = p.primary)
                            }
                        }
                    }
                    Spacer(Modifier.height(2.dp))
                    Text(
                        listOfNotNull(dateLabel.takeIf { it.isNotBlank() }, summaryParts.takeIf { it.isNotBlank() }).joinToString(" · "),
                        fontSize = 12.sp,
                        color = p.textMuted
                    )
                }
                Icon(
                    if (expanded) Icons.Rounded.KeyboardArrowUp else Icons.Rounded.KeyboardArrowDown,
                    contentDescription = if (expanded) "Ciutkan" else "Buka",
                    tint = p.stone
                )
            }

            AnimatedVisibility(visible = expanded) {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    if (release.features.isNotEmpty()) {
                        ReleaseCategoryCard("Baru", Icons.Outlined.AutoAwesome, p.stone, p.card, release.features)
                    }
                    if (release.fixes.isNotEmpty()) {
                        ReleaseCategoryCard("Perbaikan", Icons.Outlined.BugReport, p.riskFg, p.riskBg, release.fixes)
                    }
                    if (release.optimizations.isNotEmpty()) {
                        ReleaseCategoryCard("Optimasi", Icons.Outlined.Speed, p.normalFg, p.normalBg, release.optimizations)
                    }
                }
            }
        }
    }
}

@Composable
private fun ReleaseCategoryCard(
    title: String,
    icon: ImageVector,
    accent: Color,
    iconBg: Color,
    items: List<String>
) {
    val p = LocalOuraPalette.current
    OuraCard(contentPadding = PaddingValues(0.dp)) {
        Row(
            modifier = Modifier.fillMaxWidth().padding(horizontal = 14.dp, vertical = 12.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Box(
                modifier = Modifier.size(30.dp).clip(RoundedCornerShape(9.dp)).background(if (iconBg == p.card) p.stone else iconBg),
                contentAlignment = Alignment.Center
            ) {
                Icon(icon, contentDescription = null, tint = if (iconBg == p.card) p.card else accent, modifier = Modifier.size(16.dp))
            }
            Spacer(Modifier.width(10.dp))
            Text(title, fontSize = 14.sp, fontWeight = FontWeight.Bold, color = p.textPrimary, modifier = Modifier.weight(1f))
            Box(
                modifier = Modifier.clip(CircleShape).background(p.surfaceAlt).padding(horizontal = 9.dp, vertical = 3.dp)
            ) {
                Text("${items.size}", style = OuraText.metricValue(p.textSecondary, 11.5.sp, FontWeight.Bold))
            }
        }
        items.forEach { bullet ->
            HorizontalDivider(color = p.border, thickness = p.borderWidth)
            Row(
                modifier = Modifier.fillMaxWidth().padding(horizontal = 14.dp, vertical = 11.dp),
                verticalAlignment = Alignment.Top
            ) {
                Box(
                    modifier = Modifier.padding(top = 7.dp).size(6.dp).clip(CircleShape).background(accent)
                )
                Spacer(Modifier.width(10.dp))
                Text(bullet, fontSize = 13.sp, color = p.textPrimary, lineHeight = 19.sp)
            }
        }
    }
}

private fun formatRelativeDate(iso: String): String {
    if (iso.isBlank()) return ""
    return runCatching {
        val date = Instant.parse(iso).atZone(ZoneId.systemDefault()).toLocalDate()
        val days = ChronoUnit.DAYS.between(date, LocalDate.now()).toInt()
        when {
            days <= 0 -> "Hari ini"
            days == 1 -> "Kemarin"
            days < 7 -> "$days hari lalu"
            else -> date.format(DateTimeFormatter.ofPattern("d MMM yyyy", Locale.forLanguageTag("id-ID")))
        }
    }.getOrDefault("")
}
