import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/health_models.dart';

class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();

    if (!Platform.isAndroid) {
      _initialized = true;
      return;
    }

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidInit);
    await _plugin.initialize(settings: settings);

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.requestNotificationsPermission();
    _initialized = true;
  }

  Future<void> syncMedicationNotifications(List<MedicationSchedule> schedules) async {
    if (!Platform.isAndroid) return;
    await init();
    await _plugin.cancelAll();

    const androidDetails = AndroidNotificationDetails(
      'catat_sehat_meds',
      'Pengingat Minum Obat',
      channelDescription: 'Notifikasi jadwal minum obat harian Catat Sehat',
      importance: Importance.high,
      priority: Priority.high,
    );
    const details = NotificationDetails(android: androidDetails);

    for (final s in schedules) {
      if (!s.active || s.id == null) continue;
      for (var i = 0; i < s.times.length; i++) {
        final parts = s.times[i].split(':');
        if (parts.length != 2) continue;
        final hour = int.tryParse(parts[0]) ?? 8;
        final minute = int.tryParse(parts[1]) ?? 0;

        final now = tz.TZDateTime.now(tz.local);
        var target = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
        if (target.isBefore(now)) {
          target = target.add(const Duration(days: 1));
        }

        final notifId = s.id! * 100 + i;
        await _plugin.zonedSchedule(
          id: notifId,
          title: 'Waktunya Minum Obat: ${s.name}',
          body: '${s.dosage} (${s.form}) • ${s.rule}',
          scheduledDate: target,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: DateTimeComponents.time,
        );
      }
    }
  }
}
