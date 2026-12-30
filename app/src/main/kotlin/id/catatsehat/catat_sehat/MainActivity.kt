package id.catatsehat.catat_sehat

import android.app.Activity
import android.os.Build
import android.os.Bundle
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.*
import androidx.compose.material.icons.rounded.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import androidx.fragment.app.FragmentActivity
import id.catatsehat.catat_sehat.data.CatatSehatBackupCodec
import id.catatsehat.catat_sehat.data.DatabaseHelper
import id.catatsehat.catat_sehat.data.NotificationService
import id.catatsehat.catat_sehat.data.PdfPeriodSpec
import id.catatsehat.catat_sehat.data.UpdateService
import id.catatsehat.catat_sehat.models.*
import id.catatsehat.catat_sehat.ui.screens.*
import id.catatsehat.catat_sehat.ui.theme.CatatSehatTheme
import id.catatsehat.catat_sehat.ui.theme.LocalOuraPalette
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.time.LocalDate
import java.time.ZoneId
import kotlin.math.abs

fun applyPreferredRefreshRate(activity: Activity, targetHz: Double) {
    runCatching {
        val display = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            activity.display
        } else {
            @Suppress("DEPRECATION")
            activity.windowManager.defaultDisplay
        } ?: return
        val modes = display.supportedModes ?: return
        val current = display.mode
        val sameRes = modes.filter {
            it.physicalWidth == current.physicalWidth && it.physicalHeight == current.physicalHeight
        }.ifEmpty { modes.toList() }
        val best = sameRes.minByOrNull { abs(it.refreshRate - targetHz.toFloat()) } ?: return
        val lp = activity.window.attributes
        lp.preferredDisplayModeId = best.modeId
        lp.preferredRefreshRate = best.refreshRate
        activity.window.attributes = lp
    }
}

private sealed interface AppRoute {
    data object MainTabs : AppRoute
    data class MetricDetail(val type: MetricCardType) : AppRoute
    data object CustomizeCards : AppRoute
    data object TrendSummary : AppRoute
    data object CheckupReminders : AppRoute
    data object LabAttachments : AppRoute
    data object FamilyProfiles : AppRoute
    data object Hbpm : AppRoute
    data object UpdateCheck : AppRoute
    data object HealthConnect : AppRoute
    data class PdfPreview(val period: PdfPeriodSpec) : AppRoute
}

class MainActivity : FragmentActivity() {
    private var pausedAtMs: Long? = null
    private var lockState by mutableStateOf(false)
    private var authenticating by mutableStateOf(false)
    private var resumeTick by mutableStateOf(0)

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        val db = DatabaseHelper.getInstance(this)
        val initialProfile = db.getProfile()
        applyPreferredRefreshRate(this, initialProfile.preferredRefreshRate)
        lockState = initialProfile.appLockEnabled
        if (lockState) triggerBiometricUnlock()

        setContent {
            CatatSehatRoot(
                locked = lockState,
                authenticating = authenticating,
                resumeTick = resumeTick,
                onUnlockClick = { triggerBiometricUnlock() }
            )
        }
    }

    override fun onPause() {
        super.onPause()
        pausedAtMs = System.currentTimeMillis()
    }

    override fun onResume() {
        super.onResume()
        resumeTick++
        val prof = DatabaseHelper.getInstance(this).getProfile()
        applyPreferredRefreshRate(this, prof.preferredRefreshRate)
        val paused = pausedAtMs
        pausedAtMs = null
        if (paused != null && System.currentTimeMillis() - paused >= 15_000L) {
            if (prof.appLockEnabled && !lockState) {
                lockState = true
                triggerBiometricUnlock()
            }
        }
    }

    private fun triggerBiometricUnlock() {
        if (authenticating) return
        val authenticators = BiometricManager.Authenticators.BIOMETRIC_WEAK or
            BiometricManager.Authenticators.DEVICE_CREDENTIAL
        val bm = BiometricManager.from(this)
        if (bm.canAuthenticate(authenticators) != BiometricManager.BIOMETRIC_SUCCESS) {
            lockState = false
            return
        }
        authenticating = true
        val executor = ContextCompat.getMainExecutor(this)
        val prompt = BiometricPrompt(
            this,
            executor,
            object : BiometricPrompt.AuthenticationCallback() {
                override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
                    authenticating = false
                    lockState = false
                }
                override fun onAuthenticationError(errorCode: Int, errString: CharSequence) {
                    authenticating = false
                }
                override fun onAuthenticationFailed() {
                    authenticating = false
                }
            }
        )
        val info = BiometricPrompt.PromptInfo.Builder()
            .setTitle("Buka Catat Sehat")
            .setSubtitle("Verifikasi untuk melihat catatan kesehatan Anda")
            .setAllowedAuthenticators(authenticators)
            .build()
        prompt.authenticate(info)
    }
}

@Composable
private fun CatatSehatRoot(
    locked: Boolean,
    authenticating: Boolean,
    resumeTick: Int,
    onUnlockClick: () -> Unit
) {
    val ctx = LocalContext.current
    val db = remember { DatabaseHelper.getInstance(ctx) }
    val scope = rememberCoroutineScope()
    val snackbarHostState = remember { SnackbarHostState() }

    var dashState by remember { mutableStateOf(DashboardState(loading = true, profile = db.getProfile())) }
    var activeDateKey by remember { mutableStateOf(DatabaseHelper.formatDateKey()) }
    var isRefreshing by remember { mutableStateOf(false) }
    var manualRefreshTick by remember { mutableStateOf(0) }
    var currentTab by remember { mutableStateOf(0) }
    var route by remember { mutableStateOf<AppRoute>(AppRoute.MainTabs) }
    var showOnboarding by remember { mutableStateOf(!dashState.profile.onboardingCompleted) }

    fun showMessage(msg: String) {
        scope.launch { snackbarHostState.showSnackbar(msg, duration = SnackbarDuration.Short) }
    }

    suspend fun reloadAllSuspend() {
        val loaded = withContext(Dispatchers.IO) {
            CatatSehatWidgetProvider.syncPendingTogglesToDb(ctx)
            val todayKey = DatabaseHelper.formatDateKey()
            val profile = db.getProfile()
            DashboardState(
                loading = false,
                profile = profile,
                familyProfiles = db.getFamilyProfiles(),
                cardSettings = db.getCardSettings(),
                latestBmi = db.getBmiRecords(1).firstOrNull(),
                latestBp = db.getBloodPressureRecords(1).firstOrNull(),
                latestBs = db.getBloodSugarRecords(1).firstOrNull(),
                latestChol = db.getCholesterolRecords(1).firstOrNull(),
                latestUric = db.getUricAcidRecords(1).firstOrNull(),
                latestLiver = db.getLiverRecords(1).firstOrNull(),
                latestKidney = db.getKidneyRecords(1).firstOrNull(),
                latestHba1c = db.getHba1cRecords(1).firstOrNull(),
                latestSpo2Temp = db.getSpo2TempRecords(1).firstOrNull(),
                latestSleep = db.getSleepRecords(1).firstOrNull(),
                latestWaist = db.getWaistRecords(1).firstOrNull(),
                medSchedules = db.getMedicationSchedules(),
                todayMedLogs = db.getMedicationLogs(todayKey),
                stats = db.getProfileStats(),
                availableUpdate = dashState.availableUpdate
            )
        }
        dashState = loaded
        withContext(Dispatchers.IO) {
            CatatSehatWidgetProvider.pushSnapshotFromDb(ctx)
        }
    }

    fun reloadAll() {
        scope.launch { reloadAllSuspend() }
    }

    fun handlePullToRefresh() {
        if (isRefreshing) return
        scope.launch {
            isRefreshing = true
            try {
                val nowKey = DatabaseHelper.formatDateKey()
                if (nowKey != activeDateKey) {
                    activeDateKey = nowKey
                    NotificationService.syncAllReminders(ctx)
                }
                reloadAllSuspend()
                manualRefreshTick++
                delay(260L)
            } finally {
                isRefreshing = false
            }
        }
    }

    LaunchedEffect(Unit) {
        NotificationService.syncAllReminders(ctx)
        if (db.getProfile().bgUpdateCheckEnabled) {
            runCatching {
                val info = UpdateService.checkForUpdate()
                if (info.hasUpdate) {
                    dashState = dashState.copy(availableUpdate = info)
                }
            }
        }
    }

    // Refresh dashboard & medication state every time the activity resumes (including day rollover or widget toggle)
    LaunchedEffect(resumeTick) {
        val nowKey = DatabaseHelper.formatDateKey()
        val dayChanged = nowKey != activeDateKey
        if (dayChanged) {
            activeDateKey = nowKey
            NotificationService.syncAllReminders(ctx)
        }
        reloadAll()
    }

    // Auto-refresh at midnight if the app stays open in foreground across 00:00
    LaunchedEffect(activeDateKey) {
        val zone = ZoneId.systemDefault()
        val nextMidnightMs = LocalDate.now(zone).plusDays(1).atStartOfDay(zone).toInstant().toEpochMilli()
        val waitMs = (nextMidnightMs - System.currentTimeMillis() + 1_500L).coerceAtLeast(1_500L)
        delay(waitMs)
        val freshKey = DatabaseHelper.formatDateKey()
        if (freshKey != activeDateKey) {
            activeDateKey = freshKey
            NotificationService.syncAllReminders(ctx)
            reloadAll()
        }
    }

    val onboardingRestoreLauncher = rememberLauncherForActivityResult(ActivityResultContracts.OpenDocument()) { uri ->
        if (uri != null) {
            scope.launch {
                runCatching {
                    withContext(Dispatchers.IO) {
                        val bytes = ctx.contentResolver.openInputStream(uri)?.use { it.readBytes() } ?: ByteArray(0)
                        val json = CatatSehatBackupCodec.decode(bytes)
                        db.importBackupJson(json, RestoreMode.OVERWRITE)
                        db.saveProfile(db.getProfile().copy(onboardingCompleted = true))
                    }
                    showOnboarding = false
                    reloadAll()
                    showMessage("Cadangan berhasil dipulihkan.")
                }.onFailure { showMessage(it.message ?: "Gagal memulihkan cadangan.") }
            }
        }
    }

    CatatSehatTheme(
        themeMode = dashState.profile.themeMode,
        highContrast = dashState.profile.highContrastEnabled,
        largeText = dashState.profile.largeTextEnabled
    ) {
        val p = LocalOuraPalette.current

        if (locked) {
            AppLockScreen(authenticating = authenticating, onUnlockClick = onUnlockClick)
            return@CatatSehatTheme
        }

        if (showOnboarding) {
            OnboardingScreen(
                initialProfile = dashState.profile,
                onCompleted = { saved ->
                    db.saveProfile(saved)
                    showOnboarding = false
                    reloadAll()
                },
                onRestoreBackupClick = { onboardingRestoreLauncher.launch(arrayOf("*/*")) }
            )
            return@CatatSehatTheme
        }

        BackHandler(enabled = route != AppRoute.MainTabs || currentTab != 0) {
            if (route != AppRoute.MainTabs) {
                route = AppRoute.MainTabs
            } else if (currentTab != 0) {
                currentTab = 0
            }
        }

        when (val active = route) {
            is AppRoute.MetricDetail -> MetricDetailScreen(
                metricType = active.type,
                onBack = { route = AppRoute.MainTabs; reloadAll() },
                onOpenHbpm = { route = AppRoute.Hbpm },
                onDataChanged = { reloadAll() }
            )
            AppRoute.CustomizeCards -> CustomizeCardsScreen(
                initialSettings = dashState.cardSettings,
                onSave = { next ->
                    db.saveCardSettings(next)
                    route = AppRoute.MainTabs
                    reloadAll()
                },
                onBack = { route = AppRoute.MainTabs }
            )
            AppRoute.TrendSummary -> TrendSummaryScreen(onBack = { route = AppRoute.MainTabs })
            AppRoute.CheckupReminders -> CheckupRemindersScreen(onBack = { route = AppRoute.MainTabs }, onDataChanged = { reloadAll() })
            AppRoute.LabAttachments -> LabAttachmentsScreen(onBack = { route = AppRoute.MainTabs })
            AppRoute.FamilyProfiles -> FamilyProfilesScreen(onBack = { route = AppRoute.MainTabs }, onProfileChanged = { reloadAll() })
            AppRoute.Hbpm -> HbpmScreen(onBack = { route = AppRoute.MetricDetail(MetricCardType.BLOOD_PRESSURE) }, onDataChanged = { reloadAll() })
            AppRoute.UpdateCheck -> UpdateScreen(onBack = { route = AppRoute.MainTabs }, onMessage = ::showMessage)
            AppRoute.HealthConnect -> HealthConnectScreen(
                onBack = { route = AppRoute.MainTabs },
                onDataChanged = { reloadAll() },
                onMessage = ::showMessage
            )
            is AppRoute.PdfPreview -> PdfPreviewScreen(
                period = active.period,
                onBack = { route = AppRoute.MainTabs },
                onMessage = ::showMessage
            )
            AppRoute.MainTabs -> {
                Scaffold(
                    containerColor = p.canvas,
                    snackbarHost = { SnackbarHost(snackbarHostState) },
                    bottomBar = {
                        OuraBottomNavBar(
                            currentTab = currentTab,
                            hasLowStockBadge = dashState.medSchedules.any { it.active && it.isLowStock },
                            hasUpdateBadge = dashState.availableUpdate != null,
                            onSelectTab = { currentTab = it }
                        )
                    }
                ) { innerPadding ->
                    Box(
                        modifier = Modifier
                            .fillMaxSize()
                            .background(p.canvas)
                            .statusBarsPadding()
                            .padding(bottom = innerPadding.calculateBottomPadding())
                    ) {
                        when (currentTab) {
                            0 -> HomeTabContent(
                                state = dashState,
                                isRefreshing = isRefreshing,
                                onRefresh = ::handlePullToRefresh,
                                onOpenProfileTab = { currentTab = 2 },
                                onOpenFamilyProfiles = { route = AppRoute.FamilyProfiles },
                                onOpenMedTab = { currentTab = 1 },
                                onTakeMed = { sched, time ->
                                    val res = db.toggleMedicationTaken(sched, time)
                                    if (res.taken && res.isLowStock && res.remainingStock != null) {
                                        NotificationService.showLowStockAlert(ctx, sched, res.remainingStock)
                                        showMessage("Stok ${sched.name} menipis: sisa ${res.remainingStock}.")
                                    } else {
                                        showMessage("${sched.name} ditandai sudah diminum.")
                                    }
                                    reloadAll()
                                },
                                onOpenTrendSummary = { route = AppRoute.TrendSummary },
                                onOpenCheckups = { route = AppRoute.CheckupReminders },
                                onOpenLabAttachments = { route = AppRoute.LabAttachments },
                                onOpenCustomizeCards = { route = AppRoute.CustomizeCards },
                                onOpenMetric = { route = AppRoute.MetricDetail(it) },
                                onOpenUpdateDialog = { route = AppRoute.UpdateCheck }
                            )
                            1 -> MedicationTabContent(
                                dayKey = activeDateKey,
                                externalRefreshTick = resumeTick + manualRefreshTick,
                                isRefreshing = isRefreshing,
                                onRefresh = ::handlePullToRefresh,
                                onDataChanged = { reloadAll() },
                                onMessage = ::showMessage
                            )
                            2 -> ProfileTabContent(
                                profile = dashState.profile,
                                stats = dashState.stats,
                                onProfileUpdated = { updated ->
                                    dashState = dashState.copy(profile = updated)
                                    reloadAll()
                                },
                                onOpenFamilyProfiles = { route = AppRoute.FamilyProfiles },
                                onOpenPdfPreview = { period -> route = AppRoute.PdfPreview(period) },
                                onMessage = ::showMessage
                            )
                            3 -> SettingsTabContent(
                                profile = dashState.profile,
                                availableUpdate = dashState.availableUpdate,
                                resumeTick = resumeTick,
                                onProfileUpdated = { updated ->
                                    dashState = dashState.copy(profile = updated)
                                    (ctx as? Activity)?.let { act ->
                                        applyPreferredRefreshRate(act, updated.preferredRefreshRate)
                                    }
                                },
                                onDataRestored = { reloadAll() },
                                onOpenHealthConnect = { route = AppRoute.HealthConnect },
                                onOpenUpdateScreen = { route = AppRoute.UpdateCheck },
                                onMessage = ::showMessage
                            )
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun OuraBottomNavBar(
    currentTab: Int,
    hasLowStockBadge: Boolean,
    hasUpdateBadge: Boolean,
    onSelectTab: (Int) -> Unit
) {
    val p = LocalOuraPalette.current
    val haptic = LocalHapticFeedback.current
    val items: List<Triple<String, Pair<ImageVector, ImageVector>, Boolean>> = listOf(
        Triple("Beranda", Icons.Outlined.Home to Icons.Rounded.Home, false),
        Triple("Obat", Icons.Outlined.Medication to Icons.Rounded.Medication, hasLowStockBadge),
        Triple("Profil", Icons.Outlined.Person to Icons.Rounded.Person, false),
        Triple("Pengaturan", Icons.Outlined.Settings to Icons.Rounded.Settings, hasUpdateBadge)
    )

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .background(p.card)
            .navigationBarsPadding()
    ) {
        HorizontalDivider(color = p.border, thickness = p.borderWidth)
        Row(
            modifier = Modifier.fillMaxWidth().padding(horizontal = 8.dp, vertical = 6.dp)
        ) {
            items.forEachIndexed { idx, (label, icons, showBadge) ->
                val active = currentTab == idx
                Column(
                    modifier = Modifier
                        .weight(1f)
                        .clip(CircleShape)
                        .semantics { selected = active }
                        .clickable(role = Role.Tab) {
                            if (!active) {
                                haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                                onSelectTab(idx)
                            }
                        }
                        .padding(vertical = 4.dp),
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Box(
                        modifier = Modifier
                            .clip(CircleShape)
                            .background(if (active) p.surfaceAlt else p.card)
                            .padding(horizontal = 18.dp, vertical = 5.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Box {
                            Icon(
                                if (active) icons.second else icons.first,
                                contentDescription = label,
                                tint = if (active) p.textPrimary else p.textMuted,
                                modifier = Modifier.size(22.dp)
                            )
                            if (showBadge) {
                                Box(
                                    modifier = Modifier
                                        .size(8.dp)
                                        .align(Alignment.TopEnd)
                                        .clip(CircleShape)
                                        .background(p.highFg)
                                )
                            }
                        }
                    }
                    Spacer(Modifier.height(2.dp))
                    Text(
                        label,
                        fontSize = 11.5.sp,
                        fontWeight = if (active) FontWeight.Bold else FontWeight.Medium,
                        color = if (active) p.textPrimary else p.textMuted
                    )
                }
            }
        }
    }
}
