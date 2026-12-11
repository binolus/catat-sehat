import 'dart:math' as math;
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'data/database_helper.dart';
import 'data/notification_service.dart';
import 'data/refresh_rate_service.dart';
import 'models/health_models.dart';
import 'screens/dashboard_screen.dart';
import 'screens/onboarding_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  Intl.defaultLocale = 'id_ID';
  final profile = await DatabaseHelper.instance.getProfile();
  AppSettingsController.instance.applyProfile(profile);
  runApp(
    CatatSehatApp(
      initialLocked: profile.appLockEnabled,
      initialProfile: profile,
    ),
  );
  // Defer display mode and notification sync until after the first frame renders.
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    await RefreshRateService.applyPreferredRate(profile.preferredRefreshRate);
    await NotificationService.instance.init(requestPermission: true);
    await NotificationService.instance.syncMedicationNotifications(
      const [],
      enabled: profile.medReminderEnabled,
    );
    await NotificationService.instance.syncBpReminders();
    await NotificationService.instance.syncCheckupReminders();
  });
}

class CatatSehatApp extends StatelessWidget {
  final bool initialLocked;
  final UserProfile? initialProfile;

  const CatatSehatApp({
    super.key,
    this.initialLocked = false,
    this.initialProfile,
  });

  @override
  Widget build(BuildContext context) {
    final settings = AppSettingsController.instance;
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        return MaterialApp(
          title: 'Catat Sehat',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(highContrast: settings.highContrastEnabled),
          darkTheme: AppTheme.dark(highContrast: settings.highContrastEnabled),
          themeMode: settings.flutterThemeMode,
          builder: (context, child) {
            if (!settings.largeTextEnabled || child == null) {
              return child ?? const SizedBox.shrink();
            }
            final mq = MediaQuery.of(context);
            final current = mq.textScaler.scale(1.0);
            final boosted = math.max(current, 1.22).clamp(1.0, 1.42);
            return MediaQuery(
              data: mq.copyWith(textScaler: TextScaler.linear(boosted)),
              child: child,
            );
          },
          home: AppLockGate(
            initialLocked: initialLocked,
            child: _AppEntry(initialProfile: initialProfile),
          ),
        );
      },
    );
  }
}

class _AppEntry extends StatefulWidget {
  final UserProfile? initialProfile;

  const _AppEntry({this.initialProfile});

  @override
  State<_AppEntry> createState() => _AppEntryState();
}

class _AppEntryState extends State<_AppEntry> {
  late bool _showOnboarding;
  late UserProfile _profile;

  @override
  void initState() {
    super.initState();
    _profile = widget.initialProfile ??
        const UserProfile(name: 'Pengguna', gender: Gender.male);
    _showOnboarding = !_profile.onboardingCompleted;
  }

  @override
  Widget build(BuildContext context) {
    if (_showOnboarding) {
      return OnboardingScreen(
        initialProfile: _profile,
        onCompleted: (saved) {
          if (!mounted) return;
          setState(() {
            _profile = saved;
            _showOnboarding = false;
          });
        },
      );
    }
    return const DashboardScreen();
  }
}

class AppLockGate extends StatefulWidget {
  final bool initialLocked;
  final Widget child;

  const AppLockGate({
    super.key,
    required this.initialLocked,
    required this.child,
  });

  @override
  State<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends State<AppLockGate> with WidgetsBindingObserver {
  final _auth = LocalAuthentication();
  late bool _locked;
  bool _authenticating = false;
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _locked = widget.initialLocked;
    if (_locked) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _unlock());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _pausedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      _checkRelock();
    }
  }

  Future<void> _checkRelock() async {
    if (_authenticating) return;
    final pausedAt = _pausedAt;
    _pausedAt = null;
    if (pausedAt == null) return;
    // Avoid re-locking when returning immediately from file picker / image picker
    if (DateTime.now().difference(pausedAt).inSeconds < 15) return;
    final profile = await DatabaseHelper.instance.getProfile();
    if (!mounted || !profile.appLockEnabled) return;
    setState(() => _locked = true);
    _unlock();
  }

  Future<void> _unlock() async {
    if (_authenticating) return;
    setState(() => _authenticating = true);
    try {
      final ok = await _auth.authenticate(
        localizedReason: 'Buka Catat Sehat untuk melihat catatan kesehatan Anda',
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
      if (mounted && ok) {
        setState(() => _locked = false);
      }
    } catch (_) {
      // Keep lock screen with retry button if auth failed or canceled
    } finally {
      if (mounted) setState(() => _authenticating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_locked) return widget.child;
    final cs = context.cs;

    return Scaffold(
      backgroundColor: cs.bgBottom,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    color: cs.primary.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_outline_rounded,
                    size: 38,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Catat Sehat Terkunci',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: cs.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Gunakan sidik jari, wajah, atau PIN perangkat untuk membuka catatan kesehatan Anda.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: cs.textSecondary,
                  ),
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: _authenticating ? null : _unlock,
                  icon: const Icon(Icons.fingerprint_rounded),
                  label: Text(_authenticating ? 'Memverifikasi...' : 'Buka Kunci'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
