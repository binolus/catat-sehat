import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../data/background_update_checker.dart';
import '../data/home_widget_service.dart';
import '../data/notification_service.dart';
import '../data/update_service.dart';
import '../domain/health_classifier.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import '../widgets/bmi_gauge.dart';
import '../widgets/common_widgets.dart';
import '../widgets/status_range_bar.dart';
import 'bmi_detail_screen.dart';
import 'bp_detail_screen.dart';
import 'bs_detail_screen.dart';
import 'cholesterol_detail_screen.dart';
import 'checkup_reminders_screen.dart';
import 'customize_cards_screen.dart';
import 'kidney_detail_screen.dart';
import 'lab_attachments_screen.dart';
import 'liver_detail_screen.dart';
import 'medication_screen.dart';
import 'optional_metrics_screen.dart';
import 'family_profiles_screen.dart';
import 'profile_tab.dart';
import 'settings_tab.dart';
import 'trend_summary_screen.dart';
import 'uric_acid_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  final bool checkUpdateOnInit;

  const DashboardScreen({super.key, this.checkUpdateOnInit = true});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  UserProfile _profile = const UserProfile(name: 'Pengguna', gender: Gender.male);
  List<FamilyProfile> _familyProfiles = [];
  int _activeProfileId = 1;
  List<CardSetting> _cardSettings = [];
  BmiRecord? _latestBmi;
  BloodPressureRecord? _latestBp;
  BloodSugarRecord? _latestBs;
  CholesterolRecord? _latestChol;
  UricAcidRecord? _latestUric;
  LiverRecord? _latestLiver;
  KidneyRecord? _latestKidney;
  Hba1cRecord? _latestHba1c;
  Spo2TempRecord? _latestSpo2Temp;
  SleepRecord? _latestSleep;
  WaistRecord? _latestWaist;
  List<MedicationSchedule> _medSchedules = [];
  List<MedicationLog> _todayMedLogs = [];
  ProfileStats _stats = const ProfileStats(totalRecords: 0, activeMedications: 0);
  UpdateInfo? _availableUpdate;
  int _currentTab = 0; // 0 = Beranda, 1 = Obat, 2 = Profil, 3 = Pengaturan
  int _medTabVersion = 0;
  bool _loading = true;



  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadAll();
    if (widget.checkUpdateOnInit) {
      _checkUpdateSilently();
    }
    UpdateService.cleanupOldApks();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadAll();
    }
  }

  Future<void> _checkUpdateSilently() async {
    try {
      final info = await UpdateService.checkForUpdate();
      if (mounted && info.hasUpdate) {
        setState(() => _availableUpdate = info);
      }
      await BackgroundUpdateChecker.instance.checkNow(prefetchedInfo: info);
    } catch (_) {
      // Offline or no release yet: stay completely silent.
    }
  }

  Future<void> _loadAll() async {
    await HomeWidgetService.syncPendingToggles();
    final db = DatabaseHelper.instance;
    final todayKey = formatDateKey(DateTime.now());
    final results = await Future.wait([
      db.getProfile(),
      db.getProfiles(),
      db.getCardSettings(),
      db.getBmiRecords(limit: 1),
      db.getBloodPressureRecords(limit: 1),
      db.getBloodSugarRecords(limit: 1),
      db.getCholesterolRecords(limit: 1),
      db.getUricAcidRecords(limit: 1),
      db.getLiverRecords(limit: 1),
      db.getKidneyRecords(limit: 1),
      db.getMedicationSchedules(),
      db.getMedicationLogs(dateKey: todayKey),
      db.getProfileStats(),
      db.getHba1cRecords(limit: 1),
      db.getSpo2TempRecords(limit: 1),
      db.getSleepRecords(limit: 1),
      db.getWaistRecords(limit: 1),
    ]);

    if (!mounted) return;
    final bmiList = results[3] as List<BmiRecord>;
    final bpList = results[4] as List<BloodPressureRecord>;
    final bsList = results[5] as List<BloodSugarRecord>;
    final cholList = results[6] as List<CholesterolRecord>;
    final uricList = results[7] as List<UricAcidRecord>;
    final liverList = results[8] as List<LiverRecord>;
    final kidneyList = results[9] as List<KidneyRecord>;
    final hba1cList = results[13] as List<Hba1cRecord>;
    final spo2List = results[14] as List<Spo2TempRecord>;
    final sleepList = results[15] as List<SleepRecord>;
    final waistList = results[16] as List<WaistRecord>;
    final loadedProfile = results[0] as UserProfile;
    final familyProfiles = results[1] as List<FamilyProfile>;
    final activeProfileId = familyProfiles.isNotEmpty
        ? (familyProfiles.firstWhere(
            (p) => p.id == (db.activeProfileId ?? loadedProfile.id),
            orElse: () => familyProfiles.first,
          ).id ?? loadedProfile.id)
        : loadedProfile.id;
    AppSettingsController.instance.applyProfile(loadedProfile);

    setState(() {
      _profile = loadedProfile;
      _familyProfiles = familyProfiles;
      _activeProfileId = activeProfileId;
      _cardSettings = results[2] as List<CardSetting>;
      _latestBmi = bmiList.isNotEmpty ? bmiList.first : null;
      _latestBp = bpList.isNotEmpty ? bpList.first : null;
      _latestBs = bsList.isNotEmpty ? bsList.first : null;
      _latestChol = cholList.isNotEmpty ? cholList.first : null;
      _latestUric = uricList.isNotEmpty ? uricList.first : null;
      _latestLiver = liverList.isNotEmpty ? liverList.first : null;
      _latestKidney = kidneyList.isNotEmpty ? kidneyList.first : null;
      _latestHba1c = hba1cList.isNotEmpty ? hba1cList.first : null;
      _latestSpo2Temp = spo2List.isNotEmpty ? spo2List.first : null;
      _latestSleep = sleepList.isNotEmpty ? sleepList.first : null;
      _latestWaist = waistList.isNotEmpty ? waistList.first : null;
      _medSchedules = results[10] as List<MedicationSchedule>;
      _todayMedLogs = results[11] as List<MedicationLog>;
      _stats = results[12] as ProfileStats;
      _loading = false;
    });

    HomeWidgetService.pushSnapshot(
      profile: loadedProfile,
      schedules: _medSchedules,
      todayLogs: _todayMedLogs,
      latestBp: _latestBp,
      latestBs: _latestBs,
    );
  }

  Future<void> _openAndRefresh(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    _loadAll();
  }

  void _goToProfileTab() {
    setState(() => _currentTab = 2);
  }

  Future<void> _openFamilyProfiles() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FamilyProfilesScreen(
          activeProfileId: _activeProfileId,
          onProfileSwitched: (profileId) async {
            await _loadAll();
          },
        ),
      ),
    );
    _loadAll();
  }

  Widget _buildHomeTab(List<CardSetting> visibleCards) {
    final cs = context.cs;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final cardAspect = textScale > 1.15 ? 0.65 : 0.72;

    return RefreshIndicator(
      onRefresh: _loadAll,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          // Profile Header
          Row(
            children: [
              InkWell(
                onTap: _goToProfileTab,
                borderRadius: BorderRadius.circular(28),
                child: ProfileAvatar(
                  name: _profile.name,
                  photoPath: _profile.photoPath,
                  size: 48,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: _goToProfileTab,
                  borderRadius: BorderRadius.circular(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              'Halo, ${_profile.name}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.editorialTitle(cs, size: 22),
                            ),
                          ),
                          if (_familyProfiles.length > 1) ...[
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: _openFamilyProfiles,
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: cs.surfaceAlt,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: cs.border,
                                    width: cs.borderWidth,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.swap_horiz_rounded,
                                        size: 14, color: cs.stone),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Ganti',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: cs.stone,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Catat Sehat • ${_profile.gender.label}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: cs.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          if (_availableUpdate != null) ...[
            InkWell(
              onTap: () => showUpdateDialogSheet(context, _availableUpdate!),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: cs.infoBannerBg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: cs.primary.withValues(alpha: 0.4),
                    width: cs.borderWidth,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.system_update_rounded,
                      color: cs.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Pembaruan v${_availableUpdate!.latestVersion} tersedia. Ketuk untuk unduh.',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: cs.primary,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: cs.primary,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Pengingat Minum Obat + Stok Alert
          _buildMedicationSummaryCard(),
          const SizedBox(height: 12),

          // Quick access strip: Tren, Kontrol & Lab, Foto Lab/Resep
          Row(
            children: [
              Expanded(
                child: _quickActionTile(
                  cs: cs,
                  icon: Icons.insights_rounded,
                  label: 'Ringkasan Tren',
                  onTap: () => _openAndRefresh(const TrendSummaryScreen()),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _quickActionTile(
                  cs: cs,
                  icon: Icons.event_note_rounded,
                  label: 'Kontrol & Lab',
                  onTap: () => _openAndRefresh(const CheckupRemindersScreen()),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _quickActionTile(
                  cs: cs,
                  icon: Icons.photo_library_outlined,
                  label: 'Foto Lab/Resep',
                  onTap: () => _openAndRefresh(const LabAttachmentsScreen()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Section Header: Status Kesehatan Anda + Atur
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Status Kesehatan Anda',
                  style: AppText.editorialTitle(cs, size: 20),
                ),
              ),
              TextButton.icon(
                onPressed: () async {
                  final changed = await Navigator.push<bool>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => CustomizeCardsScreen(
                        initialSettings: _cardSettings,
                      ),
                    ),
                  );
                  if (changed == true) _loadAll();
                },
                icon: Icon(Icons.tune_rounded, size: 17, color: cs.stone),
                label: Text(
                  'Atur',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: cs.stone,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 2-Column Health Cards Grid
          if (visibleCards.isEmpty)
            EditorialEmptyState(
              icon: Icons.grid_view_rounded,
              title: 'Belum ada kartu yang ditampilkan',
              subtitle: 'Aktifkan metrik kesehatan yang ingin Anda pantau setiap hari.',
              actionLabel: 'Atur Kartu',
              onAction: () async {
                final changed = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CustomizeCardsScreen(
                      initialSettings: _cardSettings,
                    ),
                  ),
                );
                if (changed == true) _loadAll();
              },
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: visibleCards.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: cardAspect,
              ),
              itemBuilder: (ctx, i) => _buildMetricCard(visibleCards[i].type),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    final cs = context.cs;
    Widget navItem({
      required int index,
      required String label,
      required IconData icon,
      required IconData activeIcon,
      bool showBadge = false,
    }) {
      final active = _currentTab == index;
      return Expanded(
        child: Semantics(
          button: true,
          selected: active,
          label: label,
          child: InkWell(
            onTap: () {
              if (_currentTab != index) {
                HapticFeedback.selectionClick();
                setState(() => _currentTab = index);
              }
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: AppMotion.duration(context, AppMotion.fast),
                    curve: AppMotion.curve(context),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
                    decoration: BoxDecoration(
                      color: active ? cs.surfaceAlt : Colors.transparent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Icon(
                          active ? activeIcon : icon,
                          size: 22,
                          color: active ? cs.textPrimary : cs.textMuted,
                        ),
                        if (showBadge)
                          Positioned(
                            right: -2,
                            top: -2,
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: cs.statusFg(AppColors.highRed),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                      color: active ? cs.textPrimary : cs.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: cs.cardBg,
        border: Border(top: BorderSide(color: cs.border, width: cs.borderWidth)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Row(
            children: [
              navItem(
                index: 0,
                label: 'Beranda',
                icon: Icons.home_outlined,
                activeIcon: Icons.home_rounded,
              ),
              navItem(
                index: 1,
                label: 'Obat',
                icon: Icons.medication_outlined,
                activeIcon: Icons.medication_rounded,
                showBadge: _medSchedules.any((s) => s.active && s.isLowStock),
              ),
              navItem(
                index: 2,
                label: 'Profil',
                icon: Icons.person_outline_rounded,
                activeIcon: Icons.person_rounded,
              ),
              navItem(
                index: 3,
                label: 'Pengaturan',
                icon: Icons.settings_outlined,
                activeIcon: Icons.settings_rounded,
                showBadge: _availableUpdate != null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final visibleCards = _cardSettings.where((c) => c.visible).toList();

    return PopScope(
      canPop: _currentTab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentTab != 0) {
          setState(() => _currentTab = 0);
        }
      },
      child: Scaffold(
        backgroundColor: cs.bgBottom,
        body: SafeArea(
          bottom: false,
          child: AnimatedSwitcher(
            duration: AppMotion.duration(context, AppMotion.standard),
            child: _loading
                ? const DashboardSkeleton(key: ValueKey('dashboard_skeleton'))
                : IndexedStack(
                    key: const ValueKey('dashboard_content'),
                    index: _currentTab,
                    children: [
                      _buildHomeTab(visibleCards),
                      MedicationScreen(
                        key: ValueKey(
                            'med_tab_${_activeProfileId}_$_medTabVersion'),
                        embedded: true,
                        onDataChanged: _loadAll,
                      ),
                      ProfileTab(
                        profile: _profile,
                        stats: _stats,
                        onProfileUpdated: (updated) async {
                          if (!mounted) return;
                          setState(() => _profile = updated);
                        },
                      ),
                      SettingsTab(
                        profile: _profile,
                        availableUpdate: _availableUpdate,
                        onProfileUpdated: (updated) async {
                          if (!mounted) return;
                          setState(() => _profile = updated);
                        },
                        onDataRestored: _loadAll,
                      ),
                    ],
                  ),
          ),
        ),
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }

  Widget _buildMedicationSummaryCard() {
    final cs = context.cs;
    final greenFg = cs.statusFg(AppColors.normalGreen);
    final greenBg = cs.statusBg(greenFg, AppColors.normalGreenBg);
    final today = DateTime.now();
    final todayKey = formatDateKey(today);
    final activeSchedules =
        _medSchedules.where((s) => s.isActiveOnDate(today)).toList();
    if (activeSchedules.isEmpty) return const SizedBox.shrink();

    final slots = <(MedicationSchedule, String)>[];
    for (final s in activeSchedules) {
      for (final t in s.times) {
        slots.add((s, t));
      }
    }
    slots.sort((a, b) => a.$2.compareTo(b.$2));
    final takenKeys = {
      for (final l in _todayMedLogs) '${l.scheduleId}|${l.scheduledTime}',
    };
    final totalSlots = slots.length;
    final takenSlots =
        slots.where((p) => takenKeys.contains('${p.$1.id}|${p.$2}')).length;
    final nextDue = slots
        .where((p) => !takenKeys.contains('${p.$1.id}|${p.$2}'))
        .firstOrNull;

    if (nextDue == null) {
      return InkWell(
        onTap: () => setState(() => _currentTab = 1),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: greenBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: greenFg.withValues(alpha: 0.35),
              width: cs.borderWidth,
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.check_circle_rounded, size: 18, color: greenFg),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Obat rutin hari ini selesai ($takenSlots/$totalSlots)',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: greenFg,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Detail',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: greenFg,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return InkWell(
      onTap: () => setState(() => _currentTab = 1),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: cs.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cs.border, width: cs.borderWidth),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: cs.surfaceAlt,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: cs.border, width: cs.borderWidth),
              ),
              child: Text(
                nextDue.$2,
                style: TextStyle(
                  color: cs.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 12.5,
                  fontFeatures: AppText.tabular,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${nextDue.$1.name} ${nextDue.$1.dosage}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: cs.textPrimary,
                    ),
                  ),
                  Text(
                    '${nextDue.$1.rule} ($takenSlots/$totalSlots)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.8, color: cs.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: () async {
                final res = await DatabaseHelper.instance.toggleMedicationTaken(
                  schedule: nextDue.$1,
                  scheduledTime: nextDue.$2,
                  dateKey: todayKey,
                );
                if (res.taken && res.isLowStock && res.remainingStock != null) {
                  await NotificationService.instance
                      .showLowStockNotification(nextDue.$1, res.remainingStock!);
                  if (mounted) {
                    final unit = nextDue.$1.form.toLowerCase();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          res.remainingStock! <= 0
                              ? 'Stok ${nextDue.$1.name} habis (0 $unit)!'
                              : 'Stok ${nextDue.$1.name} menipis: sisa ${res.remainingStock} $unit.',
                        ),
                      ),
                    );
                  }
                }
                await NotificationService.instance.syncMedicationNotifications(
                  _medSchedules,
                );
                if (mounted) {
                  setState(() => _medTabVersion++);
                }
                _loadAll();
              },
              style: FilledButton.styleFrom(
                minimumSize: const Size(64, 38),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              child: const Text('Minum', style: TextStyle(fontSize: 12.5)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickActionTile({
    required AppPalette cs,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: cs.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cs.border, width: cs.borderWidth),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 19, color: cs.stone),
            const SizedBox(height: 5),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: cs.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(MetricCardType type) {
    return switch (type) {
      MetricCardType.bmi => _buildBmiCard(),
      MetricCardType.bloodPressure => _buildBpCard(),
      MetricCardType.bloodSugar => _buildBsCard(),
      MetricCardType.cholesterol => _buildCholesterolCard(),
      MetricCardType.uricAcid => _buildUricAcidCard(),
      MetricCardType.liver => _buildLiverCard(),
      MetricCardType.kidney => _buildKidneyCard(),
      MetricCardType.hba1c => _buildHba1cCard(),
      MetricCardType.spo2Temp => _buildSpo2TempCard(),
      MetricCardType.sleep => _buildSleepCard(),
      MetricCardType.waist => _buildWaistCard(),
    };
  }

  Widget _buildOptionalSimpleCard({
    required String title,
    required VoidCallback onTap,
    required String? valueText,
    required String? unitText,
    required HealthStatusResult? status,
    required String? dateText,
  }) {
    final cs = context.cs;
    return _cardFrame(
      title: title,
      onTap: onTap,
      child: valueText == null || status == null
          ? Center(
              child: Text(
                'Belum ada data',
                style: TextStyle(fontSize: 12.5, color: cs.textMuted),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  valueText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: cs.textPrimary,
                  ),
                ),
                if (unitText != null && unitText.isNotEmpty)
                  Text(
                    unitText,
                    style: TextStyle(fontSize: 11.5, color: cs.textMuted),
                  ),
                const SizedBox(height: 8),
                StatusRangeBar.fourZones(position: status.position),
                const SizedBox(height: 6),
                Text(
                  status.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: cs.statusFg(status.color),
                  ),
                ),
                if (dateText != null)
                  Text(
                    dateText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.5, color: cs.textMuted),
                  ),
              ],
            ),
    );
  }

  Widget _buildHba1cCard() {
    final r = _latestHba1c;
    return _buildOptionalSimpleCard(
      title: 'HbA1c',
      onTap: () => _openAndRefresh(const Hba1cDetailScreen()),
      valueText: r != null ? '${r.valuePercent.toStringAsFixed(1)}%' : null,
      unitText: 'Rata-rata 3 bln',
      status: r != null ? HealthClassifier.classifyHba1c(r.valuePercent) : null,
      dateText: r != null ? formatDateTime(r.recordedAt) : null,
    );
  }

  Widget _buildSpo2TempCard() {
    final r = _latestSpo2Temp;
    String? val;
    if (r != null) {
      if (r.spo2Percent != null && r.tempCelsius != null) {
        val = '${r.spo2Percent!.round()}% • ${r.tempCelsius!.toStringAsFixed(1)}°';
      } else if (r.spo2Percent != null) {
        val = '${r.spo2Percent!.round()}%';
      } else if (r.tempCelsius != null) {
        val = '${r.tempCelsius!.toStringAsFixed(1)} °C';
      }
    }
    return _buildOptionalSimpleCard(
      title: 'SpO2 & Suhu',
      onTap: () => _openAndRefresh(const Spo2TempDetailScreen()),
      valueText: val,
      unitText: 'Oksigen / Suhu',
      status: r != null
          ? HealthClassifier.classifySpo2Temp(r.spo2Percent, r.tempCelsius)
          : null,
      dateText: r != null ? formatDateTime(r.recordedAt) : null,
    );
  }

  Widget _buildSleepCard() {
    final r = _latestSleep;
    return _buildOptionalSimpleCard(
      title: 'Durasi Tidur',
      onTap: () => _openAndRefresh(const SleepDetailScreen()),
      valueText: r?.formattedDuration,
      unitText: 'Pola tidur',
      status: r != null ? HealthClassifier.classifySleep(r.durationMinutes) : null,
      dateText: r != null ? formatDateTime(r.recordedAt) : null,
    );
  }

  Widget _buildWaistCard() {
    final r = _latestWaist;
    return _buildOptionalSimpleCard(
      title: 'Lingkar Perut',
      onTap: () => _openAndRefresh(WaistDetailScreen(gender: _profile.gender)),
      valueText: r != null ? '${r.circumferenceCm.toStringAsFixed(1)} cm' : null,
      unitText: 'Acuan Kemenkes',
      status: r != null
          ? HealthClassifier.classifyWaist(r.circumferenceCm, _profile.gender)
          : null,
      dateText: r != null ? formatDateTime(r.recordedAt) : null,
    );
  }

  Widget _cardFrame({
    required String title,
    required VoidCallback onTap,
    required Widget child,
  }) {
    final cs = context.cs;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cs.cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: cs.border, width: cs.borderWidth),
          boxShadow: cs.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: cs.textPrimary,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }

  Widget _emptyCardBody(String desc) {
    final cs = context.cs;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Spacer(),
        Text(
          desc,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            color: cs.textSecondary,
            height: 1.38,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: cs.surfaceAlt,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, size: 15, color: cs.stone),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  'Catat',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: cs.stone,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBmiCard() {
    final cs = context.cs;
    final rec = _latestBmi;
    return _cardFrame(
      title: 'Tinggi dan Berat Badan',
      onTap: () => _openAndRefresh(
        BmiDetailScreen(initialStandard: _profile.bmiStandard),
      ),
      child: rec == null
          ? _emptyCardBody('Catat tinggi & berat badan untuk pantau IMT.')
          : Builder(
              builder: (_) {
                final st =
                    HealthClassifier.classifyBmi(rec.bmi, _profile.bmiStandard);
                final valColor = cs.statusFg(st.color);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatShortDate(rec.recordedAt),
                      style: TextStyle(fontSize: 11.5, color: cs.textMuted),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            rec.weightKg.toStringAsFixed(1),
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: valColor,
                            ),
                          ),
                          Text(' kg  ',
                              style: TextStyle(
                                  fontSize: 11, color: cs.textSecondary)),
                          Text(
                            rec.heightCm.toStringAsFixed(1),
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: valColor,
                            ),
                          ),
                          Text(' cm',
                              style: TextStyle(
                                  fontSize: 11, color: cs.textSecondary)),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Center(child: BmiGauge(position: st.position, size: 118)),
                    const Spacer(),
                    StatusPill(status: st),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildBpCard() {
    final cs = context.cs;
    final rec = _latestBp;
    return _cardFrame(
      title: 'Tekanan Darah',
      onTap: () => _openAndRefresh(
        BpDetailScreen(initialStandard: _profile.bpStandard),
      ),
      child: rec == null
          ? _emptyCardBody('Catat sistolik, diastolik & detak jantung.')
          : Builder(
              builder: (_) {
                final st = HealthClassifier.classifyBloodPressure(
                  rec.systolic,
                  rec.diastolic,
                  _profile.bpStandard,
                );
                final valColor = cs.statusFg(st.color);
                final heartCol = cs.statusFg(AppColors.heartRed);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatShortDate(rec.recordedAt),
                      style: TextStyle(fontSize: 11.5, color: cs.textMuted),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${rec.systolic} / ${rec.diastolic}',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: valColor,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'mmHg',
                            style:
                                TextStyle(fontSize: 11, color: cs.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    if (rec.heartRate != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.favorite_rounded,
                            size: 13,
                            color: heartCol,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${rec.heartRate} bpm',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: heartCol,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const Spacer(),
                    StatusRangeBar.threeZones(position: st.position),
                    const SizedBox(height: 12),
                    StatusPill(status: st),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildBsCard() {
    final cs = context.cs;
    final rec = _latestBs;
    return _cardFrame(
      title: 'Gula Darah',
      onTap: () => _openAndRefresh(
        BsDetailScreen(initialStandard: _profile.bloodSugarStandard),
      ),
      child: rec == null
          ? _emptyCardBody('Catat gula darah sewaktu, puasa, atau 2 jam PP.')
          : Builder(
              builder: (_) {
                final st = HealthClassifier.classifyBloodSugar(
                  rec.valueMgDl,
                  rec.type,
                  _profile.bloodSugarStandard,
                );
                final valColor = cs.statusFg(st.color);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${formatShortDate(rec.recordedAt)} • ${rec.type.label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: cs.textMuted),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${rec.valueMgDl.round()}',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: valColor,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'mg/dL',
                            style: TextStyle(
                                fontSize: 11.5, color: cs.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    StatusRangeBar.fourZones(position: st.position),
                    const SizedBox(height: 12),
                    StatusPill(status: st),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildCholesterolCard() {
    final cs = context.cs;
    final rec = _latestChol;
    return _cardFrame(
      title: 'Kolesterol & Lipid',
      onTap: () => _openAndRefresh(
        CholesterolDetailScreen(
          gender: _profile.gender,
          initialStandard: _profile.cholesterolStandard,
        ),
      ),
      child: rec == null
          ? _emptyCardBody('Catat kolesterol total atau profil lipid lengkap.')
          : Builder(
              builder: (_) {
                final st = HealthClassifier.classifyLipidProfile(
                  rec,
                  _profile.gender,
                  _profile.cholesterolStandard,
                );
                final valColor = cs.statusFg(st.color);
                final subParts = <String>[
                  if (rec.ldlMgDl != null) 'LDL ${rec.ldlMgDl!.round()}',
                  if (rec.hdlMgDl != null) 'HDL ${rec.hdlMgDl!.round()}',
                  if (rec.triglyceridesMgDl != null)
                    'TG ${rec.triglyceridesMgDl!.round()}',
                ];
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatShortDate(rec.recordedAt),
                      style: TextStyle(fontSize: 11.5, color: cs.textMuted),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${rec.totalMgDl.round()}',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: valColor,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'mg/dL',
                            style: TextStyle(
                                fontSize: 11.5, color: cs.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    if (subParts.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subParts.join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.8,
                          fontWeight: FontWeight.w600,
                          color: cs.textSecondary,
                        ),
                      ),
                    ],
                    const Spacer(),
                    StatusRangeBar.threeZones(position: st.position),
                    const SizedBox(height: 12),
                    StatusPill(status: st),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildUricAcidCard() {
    final cs = context.cs;
    final rec = _latestUric;
    return _cardFrame(
      title: 'Asam Urat',
      onTap: () => _openAndRefresh(
        UricAcidDetailScreen(
          gender: _profile.gender,
          initialStandard: _profile.uricAcidStandard,
        ),
      ),
      child: rec == null
          ? _emptyCardBody('Catat kadar asam urat secara mandiri.')
          : Builder(
              builder: (_) {
                final st = HealthClassifier.classifyUricAcid(
                  rec.valueMgDl,
                  _profile.gender,
                  _profile.uricAcidStandard,
                );
                final valColor = cs.statusFg(st.color);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatShortDate(rec.recordedAt),
                      style: TextStyle(fontSize: 11.5, color: cs.textMuted),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            rec.valueMgDl.toStringAsFixed(1),
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: valColor,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'mg/dL',
                            style: TextStyle(
                                fontSize: 11.5, color: cs.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    StatusRangeBar.uricAcid(position: st.position),
                    const SizedBox(height: 12),
                    StatusPill(status: st),
                  ],
                );
              },
            ),
    );
  }

  String _fmtCompact(double? v, {int decimals = 1}) {
    if (v == null) return '-';
    if (decimals == 0 || v == v.roundToDouble()) return v.round().toString();
    return v.toStringAsFixed(decimals).replaceFirst(RegExp(r'0$'), '');
  }

  Widget _buildLiverCard() {
    final cs = context.cs;
    final rec = _latestLiver;
    return _cardFrame(
      title: 'SGOT & SGPT',
      onTap: () => _openAndRefresh(
        LiverDetailScreen(
          gender: _profile.gender,
          initialStandard: _profile.liverStandard,
        ),
      ),
      child: rec == null
          ? _emptyCardBody('Catat hasil lab fungsi hati (SGOT & SGPT).')
          : Builder(
              builder: (_) {
                final st = HealthClassifier.classifyLiver(
                  rec.sgot,
                  rec.sgpt,
                  _profile.gender,
                  _profile.liverStandard,
                );
                final valColor = cs.statusFg(st.color);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatShortDate(rec.recordedAt),
                      style: TextStyle(fontSize: 11.5, color: cs.textMuted),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${_fmtCompact(rec.sgot)} / ${_fmtCompact(rec.sgpt)}',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: valColor,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'U/L',
                            style:
                                TextStyle(fontSize: 11, color: cs.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'SGOT / SGPT',
                      style: TextStyle(
                        fontSize: 11,
                        color: cs.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    StatusRangeBar.threeZones(position: st.position),
                    const SizedBox(height: 12),
                    StatusPill(status: st),
                  ],
                );
              },
            ),
    );
  }

  Widget _buildKidneyCard() {
    final cs = context.cs;
    final rec = _latestKidney;
    return _cardFrame(
      title: 'Ureum & Kreatinin',
      onTap: () => _openAndRefresh(
        KidneyDetailScreen(
          gender: _profile.gender,
          initialStandard: _profile.kidneyStandard,
        ),
      ),
      child: rec == null
          ? _emptyCardBody('Catat hasil lab fungsi ginjal (Ureum & Kreatinin).')
          : Builder(
              builder: (_) {
                final st = HealthClassifier.classifyKidney(
                  rec.ureum,
                  rec.creatinine,
                  _profile.gender,
                  _profile.kidneyStandard,
                );
                final valColor = cs.statusFg(st.color);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatShortDate(rec.recordedAt),
                      style: TextStyle(fontSize: 11.5, color: cs.textMuted),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${_fmtCompact(rec.ureum)} / ${_fmtCompact(rec.creatinine, decimals: 2)}',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: valColor,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'mg/dL',
                            style: TextStyle(
                                fontSize: 10.5, color: cs.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Ureum / Kreatinin',
                      style: TextStyle(
                        fontSize: 11,
                        color: cs.textSecondary,
                      ),
                    ),
                    const Spacer(),
                    StatusRangeBar.fourZones(position: st.position),
                    const SizedBox(height: 12),
                    StatusPill(status: st),
                  ],
                );
              },
            ),
    );
  }
}

class DashboardMedicationCard extends StatelessWidget {
  final List<MedicationSchedule> medications;
  final List<MedicationLog> todayMedLogs;
  final VoidCallback onOpenMedications;
  final Future<void> Function(MedicationSchedule med, String scheduledTime)
      onToggleSlot;

  const DashboardMedicationCard({
    super.key,
    required this.medications,
    required this.todayMedLogs,
    required this.onOpenMedications,
    required this.onToggleSlot,
  });

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final greenFg = cs.statusFg(AppColors.normalGreen);
    final greenBg = cs.statusBg(greenFg, AppColors.normalGreenBg);
    final activeSchedules = medications.where((s) => s.active).toList();
    final lowStockMeds = activeSchedules.where((s) => s.isLowStock).toList();
    int totalSlots = 0;
    int takenSlots = 0;
    (MedicationSchedule, String)? nextDue;

    final allSlots = <(MedicationSchedule, String)>[];
    for (final s in activeSchedules) {
      for (final t in s.times) {
        allSlots.add((s, t));
      }
    }
    allSlots.sort((a, b) => a.$2.compareTo(b.$2));
    totalSlots = allSlots.length;

    for (final slot in allSlots) {
      final taken = todayMedLogs.any(
        (l) => l.scheduleId == slot.$1.id && l.scheduledTime == slot.$2,
      );
      if (taken) {
        takenSlots++;
      } else {
        nextDue ??= slot;
      }
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cs.border, width: cs.borderWidth),
        boxShadow: cs.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Pengingat Minum Obat',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: cs.textPrimary,
                ),
              ),
                  InkWell(
                    onTap: onOpenMedications,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: cs.stone,
                      ),
                    ),
                  ),
            ],
          ),
          const SizedBox(height: 12),
          if (totalSlots == 0)
            SizedBox(
              width: double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 4),
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: cs.surfaceAlt,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.medication_outlined,
                      size: 26,
                      color: cs.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Belum ada pengingat minum obat yang aktif',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: cs.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: onOpenMedications,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text(
                      'Buat Pengingat Minum Obat',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            )
          else if (nextDue == null)
            InkWell(
              onTap: onOpenMedications,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: greenBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: greenFg, size: 26),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Semua obat hari ini sudah diminum ($takenSlots/$totalSlots)',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: greenFg,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.surfaceAlt,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: cs.border, width: cs.borderWidth),
              ),
              child: Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: cs.cardBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: cs.border, width: cs.borderWidth),
                    ),
                    child: Text(
                      nextDue.$2,
                      style: TextStyle(
                        color: cs.textPrimary,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        fontFeatures: AppText.tabular,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          nextDue.$1.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: cs.textPrimary,
                          ),
                        ),
                        Text(
                          '${nextDue.$1.dosage} • ${nextDue.$1.rule} ($takenSlots/$totalSlots)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: cs.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: () => onToggleSlot(nextDue!.$1, nextDue.$2),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(64, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: const Text('Minum', style: TextStyle(fontSize: 12.5)),
                  ),
                ],
              ),
            ),
          if (lowStockMeds.isNotEmpty) ...[
            const SizedBox(height: 10),
            Builder(
              builder: (_) {
                final hasEmpty = lowStockMeds.any((m) => m.isOutOfStock);
                final base = hasEmpty ? AppColors.highRed : AppColors.riskOrange;
                final fg = cs.statusFg(base);
                final bg = cs.statusBg(
                  fg,
                  hasEmpty ? AppColors.highRedBg : AppColors.riskOrangeBg,
                );
                return InkWell(
                  onTap: onOpenMedications,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.inventory_2_outlined, size: 16, color: fg),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Stok menipis: ${lowStockMeds.map((m) => '${m.name} (${m.stockCount})').join(', ')}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: fg,
                            ),
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, size: 16, color: fg),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
