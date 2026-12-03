import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_10y.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import '../models/health_models.dart';
import 'database_helper.dart';

class NotificationStatus {
  final bool notificationsEnabled;
  final bool exactAlarmsAllowed;
  final bool ignoringBatteryOptimizations;
  final String timeZoneName;
  final int pendingCount;

  const NotificationStatus({
    required this.notificationsEnabled,
    required this.exactAlarmsAllowed,
    required this.ignoringBatteryOptimizations,
    required this.timeZoneName,
    required this.pendingCount,
  });
}

class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  static const MethodChannel _systemChannel = MethodChannel('id.catatsehat/system');

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  static bool _tzInitialized = false;
  String _resolvedTimeZoneName = 'UTC';

  String get resolvedTimeZoneName => _resolvedTimeZoneName;

  static void ensureTimeZonesInitialized() {
    if (_tzInitialized) return;
    tz_data.initializeTimeZones();
    _tzInitialized = true;
  }

  /// Resolves a valid IANA timezone name for [tz.getLocation].
  /// Prefers [nativeTimeZone] from Android TimeZone.getDefault().id,
  /// then maps [localOffset] (with Indonesian WIB/WITA/WIT priority),
  /// and falls back safely to UTC.
  static String resolveTimeZoneName({
    String? nativeTimeZone,
    Duration? localOffset,
  }) {
    ensureTimeZonesInitialized();
    final locations = tz.timeZoneDatabase.locations;

    final trimmed = nativeTimeZone?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      const legacyAliases = {
        'Asia/Ujung_Pandang': 'Asia/Makassar',
        'Asia/Calcutta': 'Asia/Kolkata',
        'Asia/Saigon': 'Asia/Ho_Chi_Minh',
      };
      final alias = legacyAliases[trimmed];
      if (alias != null && locations.containsKey(alias)) {
        return alias;
      }
      if (locations.containsKey(trimmed)) {
        return trimmed;
      }
    }

    final offset = localOffset ?? DateTime.now().timeZoneOffset;
    final offsetHours = offset.inMinutes / 60.0;
    if (offsetHours == 7.0 && locations.containsKey('Asia/Jakarta')) {
      return 'Asia/Jakarta';
    }
    if (offsetHours == 8.0 && locations.containsKey('Asia/Makassar')) {
      return 'Asia/Makassar';
    }
    if (offsetHours == 9.0 && locations.containsKey('Asia/Jayapura')) {
      return 'Asia/Jayapura';
    }

    if (offset.inMinutes % 60 == 0) {
      final wholeHours = offset.inHours;
      // Etc/GMT sign convention is inverted (UTC+7 == Etc/GMT-7)
      final etcName = wholeHours == 0
          ? 'UTC'
          : (wholeHours > 0 ? 'Etc/GMT-$wholeHours' : 'Etc/GMT+${-wholeHours}');
      if (locations.containsKey(etcName)) {
        return etcName;
      }
    }

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    for (final entry in locations.entries) {
      if (entry.value.timeZone(nowMs).offset == offset) {
        return entry.key;
      }
    }
    return 'UTC';
  }

  static tz.TZDateTime computeNextScheduleDate(
    tz.TZDateTime now,
    int hour,
    int minute,
  ) {
    var target = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!target.isAfter(now)) {
      target = target.add(const Duration(days: 1));
    }
    return target;
  }

  Future<void> _configureLocalTimeZone() async {
    ensureTimeZonesInitialized();
    String? nativeTz;
    if (Platform.isAndroid) {
      try {
        nativeTz = await _systemChannel.invokeMethod<String>('getTimeZoneName');
      } catch (_) {
        nativeTz = null;
      }
    }
    final name = resolveTimeZoneName(nativeTimeZone: nativeTz);
    _resolvedTimeZoneName = name;
    tz.setLocalLocation(tz.getLocation(name));
  }

  Future<void> init({bool requestPermission = false}) async {
    await _configureLocalTimeZone();

    if (!Platform.isAndroid) {
      _initialized = true;
      return;
    }

    if (!_initialized) {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const settings = InitializationSettings(android: androidInit);
      await _plugin.initialize(settings: settings);
      _initialized = true;
    }

    if (requestPermission) {
      final androidPlugin = _androidPlugin;
      await androidPlugin?.requestNotificationsPermission();
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _androidPlugin => _plugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  Future<NotificationStatus> getStatus() async {
    await init();
    if (!Platform.isAndroid) {
      return NotificationStatus(
        notificationsEnabled: true,
        exactAlarmsAllowed: true,
        ignoringBatteryOptimizations: true,
        timeZoneName: _resolvedTimeZoneName,
        pendingCount: 0,
      );
    }

    final android = _androidPlugin;
    bool notifEnabled = true;
    bool exactAllowed = true;
    bool batteryIgnored = true;
    int pendingCount = 0;

    try {
      notifEnabled = (await android?.areNotificationsEnabled()) ?? true;
    } catch (_) {}
    try {
      exactAllowed = (await android?.canScheduleExactNotifications()) ?? true;
    } catch (_) {}
    try {
      batteryIgnored = (await _systemChannel.invokeMethod<bool>(
            'isIgnoringBatteryOptimizations',
          )) ??
          true;
    } catch (_) {}
    try {
      pendingCount = (await _plugin.pendingNotificationRequests()).length;
    } catch (_) {}

    return NotificationStatus(
      notificationsEnabled: notifEnabled,
      exactAlarmsAllowed: exactAllowed,
      ignoringBatteryOptimizations: batteryIgnored,
      timeZoneName: _resolvedTimeZoneName,
      pendingCount: pendingCount,
    );
  }

  Future<bool> requestNotificationPermission() async {
    if (!Platform.isAndroid) return true;
    await init();
    try {
      return (await _androidPlugin?.requestNotificationsPermission()) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestExactAlarmPermission() async {
    if (!Platform.isAndroid) return true;
    await init();
    try {
      return (await _androidPlugin?.requestExactAlarmsPermission()) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openSystemNotificationSettings() async {
    if (!Platform.isAndroid) return;
    await init();
    try {
      await _androidPlugin?.openAppNotificationSettings();
    } catch (_) {}
  }

  Future<void> requestIgnoreBatteryOptimizations() async {
    if (!Platform.isAndroid) return;
    try {
      await _systemChannel.invokeMethod('requestIgnoreBatteryOptimizations');
    } catch (_) {}
  }

  Future<void> sendTestNotification() async {
    if (!Platform.isAndroid) return;
    await init(requestPermission: true);

    const androidDetails = AndroidNotificationDetails(
      'catat_sehat_meds',
      'Pengingat Minum Obat',
      channelDescription: 'Notifikasi jadwal minum obat harian Catat Sehat',
      importance: Importance.max,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
    );
    const details = NotificationDetails(android: androidDetails);

    await _plugin.show(
      id: 99901,
      title: 'Tes Notifikasi Catat Sehat',
      body: 'Pengingat minum obat aktif (Zona waktu: $_resolvedTimeZoneName).',
      notificationDetails: details,
    );
  }

  Future<void> syncMedicationNotifications(
    List<MedicationSchedule> schedules, {
    bool? enabled,
  }) async {
    if (!Platform.isAndroid) return;
    await init();

    // Cancel only medication reminder IDs (< 50000) so stock/update notifications stay intact.
    final pending = await _plugin.pendingNotificationRequests();
    for (final req in pending) {
      if (req.id < 50000) {
        await _plugin.cancel(id: req.id);
      }
    }

    final db = DatabaseHelper.instance;
    final isEnabled =
        enabled ?? (await db.getProfile()).medReminderEnabled;
    if (!isEnabled) return;

    final profiles = await db.getProfiles();
    final allSchedules = await db.getAllMedicationSchedules();
    final targetSchedules = allSchedules.isNotEmpty ? allSchedules : schedules;
    final profileNames = {
      for (final p in profiles)
        if (p.id != null) p.id!: p.name,
    };
    final showProfilePrefix = profiles.length > 1;

    bool canExact = false;
    try {
      canExact = (await _androidPlugin?.canScheduleExactNotifications()) ?? false;
    } catch (_) {
      canExact = false;
    }

    const androidDetails = AndroidNotificationDetails(
      'catat_sehat_meds',
      'Pengingat Minum Obat',
      channelDescription: 'Notifikasi jadwal minum obat harian Catat Sehat',
      importance: Importance.max,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
    );
    const details = NotificationDetails(android: androidDetails);

    final now = tz.TZDateTime.now(tz.local);
    var scheduleMode = canExact
        ? AndroidScheduleMode.alarmClock
        : AndroidScheduleMode.inexactAllowWhileIdle;

    for (final s in targetSchedules) {
      if (!s.active || s.id == null) continue;
      final ownerName = s.profileId != null ? profileNames[s.profileId] : null;
      final title = (showProfilePrefix && ownerName != null && ownerName.isNotEmpty)
          ? 'Waktunya Minum Obat ($ownerName): ${s.name}'
          : 'Waktunya Minum Obat: ${s.name}';
      for (var i = 0; i < s.times.length; i++) {
        final parts = s.times[i].split(':');
        if (parts.length != 2) continue;
        final hour = int.tryParse(parts[0]) ?? 8;
        final minute = int.tryParse(parts[1]) ?? 0;

        final target = computeNextScheduleDate(now, hour, minute);
        final notifId = s.id! * 100 + i;

        try {
          await _plugin.zonedSchedule(
            id: notifId,
            title: title,
            body: '${s.dosage} (${s.form}) • ${s.rule}',
            scheduledDate: target,
            notificationDetails: details,
            androidScheduleMode: scheduleMode,
            matchDateTimeComponents: DateTimeComponents.time,
          );
        } on PlatformException {
          if (scheduleMode != AndroidScheduleMode.inexactAllowWhileIdle) {
            scheduleMode = AndroidScheduleMode.inexactAllowWhileIdle;
            await _plugin.zonedSchedule(
              id: notifId,
              title: title,
              body: '${s.dosage} (${s.form}) • ${s.rule}',
              scheduledDate: target,
              notificationDetails: details,
              androidScheduleMode: scheduleMode,
              matchDateTimeComponents: DateTimeComponents.time,
            );
          }
        }
      }
    }
  }

  Future<void> showLowStockNotification(
    MedicationSchedule schedule,
    int remainingStock, {
    bool? enabled,
  }) async {
    if (!Platform.isAndroid) return;
    final isEnabled = enabled ??
        (await DatabaseHelper.instance.getProfile()).lowStockAlertEnabled;
    if (!isEnabled) return;

    await init();

    const androidDetails = AndroidNotificationDetails(
      'catat_sehat_stock',
      'Peringatan Stok Obat',
      channelDescription: 'Notifikasi saat sisa stok obat mulai menipis atau habis',
      importance: Importance.high,
      priority: Priority.high,
      visibility: NotificationVisibility.public,
    );
    const details = NotificationDetails(android: androidDetails);
    final notifId = 50000 + (schedule.id ?? 0);
    final unit = schedule.form.toLowerCase();
    final title = remainingStock <= 0
        ? 'Stok Obat Habis: ${schedule.name}'
        : 'Stok Obat Menipis: ${schedule.name}';
    final body = remainingStock <= 0
        ? 'Sisa stok 0 $unit. Segera siapkan atau isi ulang obat Anda.'
        : 'Tersisa $remainingStock $unit lagi. Jangan lupa isi ulang sebelum habis.';

    await _plugin.show(
      id: notifId,
      title: title,
      body: body,
      notificationDetails: details,
    );
  }
}
