import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'database_helper.dart';
import 'update_service.dart';

class BackgroundUpdateChecker {
  static final BackgroundUpdateChecker instance = BackgroundUpdateChecker._();
  BackgroundUpdateChecker._();

  static const String _channelId = 'catat_sehat_updates';
  static const int _notificationId = 90210;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> _ensureInit() async {
    if (_initialized) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  Future<void> checkNow({UpdateInfo? prefetchedInfo}) async {
    if (!Platform.isAndroid) return;
    final db = DatabaseHelper.instance;
    final profile = await db.getProfile();
    if (!profile.bgUpdateCheckEnabled) return;

    try {
      final info = prefetchedInfo ?? await UpdateService.checkForUpdate();
      if (!info.hasUpdate) return;
      final lastNotified = await db.getLastNotifiedUpdateVersion();
      if (lastNotified == info.latestVersion) return;

      await _ensureInit();
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          'Pembaruan Aplikasi',
          channelDescription: 'Notifikasi saat tersedia versi baru Catat Sehat.',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      );
      await _plugin.show(
        id: _notificationId,
        title: 'Pembaruan Catat Sehat v${info.latestVersion} tersedia',
        body: 'Ketuk untuk melihat detail dan mengunduh.',
        notificationDetails: details,
      );
      await db.setLastNotifiedUpdateVersion(info.latestVersion);
    } catch (_) {}
  }

  Future<void> cancel() async {
    await _ensureInit();
    await _plugin.cancel(id: _notificationId);
  }
}
