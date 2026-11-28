import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:local_auth/local_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'data/database_helper.dart';
import 'data/notification_service.dart';
import 'screens/dashboard_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  Intl.defaultLocale = 'id_ID';
  await DatabaseHelper.instance.database;
  await NotificationService.instance.init();
  final profile = await DatabaseHelper.instance.getProfile();
  runApp(CatatSehatApp(initialLocked: profile.appLockEnabled));
}

class CatatSehatApp extends StatelessWidget {
  final bool initialLocked;

  const CatatSehatApp({super.key, this.initialLocked = false});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Catat Sehat',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: AppLockGate(
        initialLocked: initialLocked,
        child: const DashboardScreen(),
      ),
    );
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

    return Scaffold(
      backgroundColor: AppColors.bgBottom,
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
                    color: AppColors.primary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    size: 38,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Catat Sehat Terkunci',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Gunakan sidik jari, wajah, atau PIN perangkat untuk membuka catatan kesehatan Anda.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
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
