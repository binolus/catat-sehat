import 'dart:io';

import 'package:flutter/services.dart';

/// Refresh Rate 90/120Hz control (v1.2.0).
///
/// Uses a MethodChannel to query the current display refresh rate and set a
/// preferred rate. All logic is in the native Android layer; on other
/// platforms this is a no-op so the app continues to work in tests.
class RefreshRateService {
  static const MethodChannel _channel = MethodChannel('id.catatsehat/system');

  /// Returns the current display refresh rate in Hz (60, 90, 120, ...).
  static Future<double> getCurrentRefreshRate() async {
    if (!Platform.isAndroid) return 60.0;
    try {
      final rate = await _channel.invokeMethod<double>('getDisplayRefreshRate');
      return rate ?? 60.0;
    } catch (_) {
      return 60.0;
    }
  }

  /// Requests the given refresh rate. Returns true when the system accepted
  /// the request, false otherwise (device may not support it).
  static Future<bool> setRefreshRate(double rate) async {
    if (!Platform.isAndroid) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'setRefreshRate',
        {'rate': rate},
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Common supported rates on Android, in descending order.
  static const List<double> supportedRates = [60.0, 90.0, 120.0];
}
