import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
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
import 'customize_cards_screen.dart';
import 'kidney_detail_screen.dart';
import 'liver_detail_screen.dart';
import 'medication_screen.dart';
import 'profile_tab.dart';
import 'uric_acid_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  UserProfile _profile = const UserProfile(name: 'Pengguna', gender: Gender.male);
  List<CardSetting> _cardSettings = [];
  BmiRecord? _latestBmi;
  BloodPressureRecord? _latestBp;
  BloodSugarRecord? _latestBs;
  CholesterolRecord? _latestChol;
  UricAcidRecord? _latestUric;
  LiverRecord? _latestLiver;
  KidneyRecord? _latestKidney;
  List<MedicationSchedule> _medSchedules = [];
  List<MedicationLog> _todayMedLogs = [];
  ProfileStats _stats = const ProfileStats(totalRecords: 0, activeMedications: 0);
  UpdateInfo? _availableUpdate;
  int _currentTab = 0; // 0 = Beranda, 1 = Profil
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAll();
    _checkUpdateSilently();
  }

  Future<void> _checkUpdateSilently() async {
    try {
      final info = await UpdateService.checkForUpdate();
      if (!mounted || !info.hasUpdate) return;
      setState(() => _availableUpdate = info);
    } catch (_) {
      // Offline or no release yet: stay completely silent
    }
  }

  Future<void> _loadAll() async {
    final db = DatabaseHelper.instance;
    final todayKey = formatDateKey(DateTime.now());
    final results = await Future.wait([
      db.getProfile(),
      db.getCardSettings(),
      db.getBmiRecords(),
      db.getBloodPressureRecords(),
      db.getBloodSugarRecords(),
      db.getCholesterolRecords(),
      db.getUricAcidRecords(),
      db.getLiverRecords(),
      db.getKidneyRecords(),
      db.getMedicationSchedules(),
      db.getMedicationLogs(dateKey: todayKey),
      db.getProfileStats(),
    ]);

    if (!mounted) return;
    final bmiList = results[2] as List<BmiRecord>;
    final bpList = results[3] as List<BloodPressureRecord>;
    final bsList = results[4] as List<BloodSugarRecord>;
    final cholList = results[5] as List<CholesterolRecord>;
    final uricList = results[6] as List<UricAcidRecord>;
    final liverList = results[7] as List<LiverRecord>;
    final kidneyList = results[8] as List<KidneyRecord>;

    setState(() {
      _profile = results[0] as UserProfile;
      _cardSettings = results[1] as List<CardSetting>;
      _latestBmi = bmiList.isNotEmpty ? bmiList.first : null;
      _latestBp = bpList.isNotEmpty ? bpList.first : null;
      _latestBs = bsList.isNotEmpty ? bsList.first : null;
      _latestChol = cholList.isNotEmpty ? cholList.first : null;
      _latestUric = uricList.isNotEmpty ? uricList.first : null;
      _latestLiver = liverList.isNotEmpty ? liverList.first : null;
      _latestKidney = kidneyList.isNotEmpty ? kidneyList.first : null;
      _medSchedules = results[9] as List<MedicationSchedule>;
      _todayMedLogs = results[10] as List<MedicationLog>;
      _stats = results[11] as ProfileStats;
      _loading = false;
    });
  }

  Future<void> _openAndRefresh(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    _loadAll();
  }

  void _goToProfileTab() {
    setState(() => _currentTab = 1);
  }

  Widget _buildHomeTab(List<CardSetting> visibleCards) {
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
                      Text(
                        'Halo, ${_profile.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Catat Sehat • ${_profile.gender.label}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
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
                  color: const Color(0xFFEAF3FF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.system_update_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Pembaruan v${_availableUpdate!.latestVersion} tersedia. Ketuk untuk unduh.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Tindak Lanjut Kesehatan (Pengingat Minum Obat)
          _buildMedicationSummaryCard(),
          const SizedBox(height: 22),

          // Section Header: Status Kesehatan Anda + Atur
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Status Kesehatan Anda',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.2,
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
                icon: const Icon(Icons.grid_view_rounded, size: 17),
                label: const Text(
                  'Atur',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // 2-Column Health Cards Grid
          if (visibleCards.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: AppTheme.cardShadow,
              ),
              child: const Center(
                child: Text(
                  'Semua kartu disembunyikan. Tekan "Atur" untuk menampilkan.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: visibleCards.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.72,
              ),
              itemBuilder: (ctx, i) => _buildMetricCard(visibleCards[i].type),
            ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    Widget navItem({
      required int index,
      required String label,
      required IconData icon,
      required IconData activeIcon,
    }) {
      final active = _currentTab == index;
      return Expanded(
        child: InkWell(
          onTap: () => setState(() => _currentTab = index),
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                  decoration: BoxDecoration(
                    color: active
                        ? AppColors.primary.withValues(alpha: 0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    active ? activeIcon : icon,
                    size: 23,
                    color: active ? AppColors.primary : AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                    color: active ? AppColors.primary : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: Color(0x0A0F2848),
            blurRadius: 12,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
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
                label: 'Profil',
                icon: Icons.person_outline_rounded,
                activeIcon: Icons.person_rounded,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleCards = _cardSettings.where((c) => c.visible).toList();

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.bgTop, AppColors.bgBottom, AppColors.bgBottom],
            stops: [0.0, 0.28, 1.0],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : IndexedStack(
                  index: _currentTab,
                  children: [
                    _buildHomeTab(visibleCards),
                    ProfileTab(
                      profile: _profile,
                      stats: _stats,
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
    );
  }

  Widget _buildMedicationSummaryCard() {
    final activeSchedules = _medSchedules.where((s) => s.active).toList();
    int totalSlots = 0;
    int takenSlots = 0;
    (MedicationSchedule, String)? nextDue;

    final todayKey = formatDateKey(DateTime.now());
    final allSlots = <(MedicationSchedule, String)>[];
    for (final s in activeSchedules) {
      for (final t in s.times) {
        allSlots.add((s, t));
      }
    }
    allSlots.sort((a, b) => a.$2.compareTo(b.$2));
    totalSlots = allSlots.length;

    for (final slot in allSlots) {
      final taken = _todayMedLogs.any(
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Tindak Lanjut Kesehatan',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              InkWell(
                onTap: () => _openAndRefresh(const MedicationScreen()),
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(
                    Icons.arrow_forward_rounded,
                    size: 19,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (totalSlots == 0)
            Column(
              children: [
                const SizedBox(height: 4),
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF1F5FA),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.medication_outlined,
                    size: 26,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Belum ada pengingat minum obat yang aktif',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () => _openAndRefresh(const MedicationScreen()),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text(
                    'Buat Pengingat Minum',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            )
          else if (nextDue == null)
            InkWell(
              onTap: () => _openAndRefresh(const MedicationScreen()),
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.normalGreenBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_rounded,
                        color: AppColors.normalGreen, size: 26),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Semua obat hari ini sudah diminum ($takenSlots/$totalSlots)',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: AppColors.normalGreen,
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
                color: const Color(0xFFF4F8FD),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      nextDue.$2,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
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
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          '${nextDue.$1.dosage} • ${nextDue.$1.rule} ($takenSlots/$totalSlots)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.tonal(
                    onPressed: () async {
                      await DatabaseHelper.instance.toggleMedicationTaken(
                        schedule: nextDue!.$1,
                        scheduledTime: nextDue.$2,
                        dateKey: todayKey,
                      );
                      _loadAll();
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text('Minum', style: TextStyle(fontSize: 12.5)),
                  ),
                ],
              ),
            ),
        ],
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
    };
  }

  Widget _cardFrame({
    required String title,
    required VoidCallback onTap,
    required Widget child,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                      height: 1.2,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: AppColors.primary,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }

  Widget _emptyCardBody(String desc) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const Spacer(),
        Text(
          desc,
          textAlign: TextAlign.center,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12.5,
            color: AppColors.textSecondary,
            height: 1.35,
          ),
        ),
        const Spacer(),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_rounded, size: 17, color: AppColors.primary),
            SizedBox(width: 4),
            Text(
              'Catat Sekarang',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBmiCard() {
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
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatShortDate(rec.recordedAt),
                      style: const TextStyle(
                          fontSize: 11.5, color: AppColors.textMuted),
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
                              color: st.color,
                            ),
                          ),
                          const Text(' kg  ',
                              style: TextStyle(
                                  fontSize: 11, color: AppColors.textSecondary)),
                          Text(
                            rec.heightCm.toStringAsFixed(1),
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: st.color,
                            ),
                          ),
                          const Text(' cm',
                              style: TextStyle(
                                  fontSize: 11, color: AppColors.textSecondary)),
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
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatShortDate(rec.recordedAt),
                      style: const TextStyle(
                          fontSize: 11.5, color: AppColors.textMuted),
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
                              color: st.color,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'mmHg',
                            style: TextStyle(
                                fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    if (rec.heartRate != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(
                            Icons.favorite_rounded,
                            size: 13,
                            color: AppColors.heartRed,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${rec.heartRate} bpm',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.heartRed,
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
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${formatShortDate(rec.recordedAt)} • ${rec.type.label}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '${rec.valueMgDl.round()}',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: st.color,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'mg/dL',
                          style: TextStyle(
                              fontSize: 11.5, color: AppColors.textSecondary),
                        ),
                      ],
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
                      style: const TextStyle(
                          fontSize: 11.5, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '${rec.totalMgDl.round()}',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: st.color,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'mg/dL',
                          style: TextStyle(
                              fontSize: 11.5, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                    if (subParts.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subParts.join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.8,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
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
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatShortDate(rec.recordedAt),
                      style: const TextStyle(
                          fontSize: 11.5, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          rec.valueMgDl.toStringAsFixed(1),
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: st.color,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          'mg/dL',
                          style: TextStyle(
                              fontSize: 11.5, color: AppColors.textSecondary),
                        ),
                      ],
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
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatShortDate(rec.recordedAt),
                      style: const TextStyle(
                          fontSize: 11.5, color: AppColors.textMuted),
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
                              color: st.color,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'U/L',
                            style: TextStyle(
                                fontSize: 11, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'SGOT / SGPT',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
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
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatShortDate(rec.recordedAt),
                      style: const TextStyle(
                          fontSize: 11.5, color: AppColors.textMuted),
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
                              color: st.color,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'mg/dL',
                            style: TextStyle(
                                fontSize: 10.5, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Ureum / Kreatinin',
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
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
