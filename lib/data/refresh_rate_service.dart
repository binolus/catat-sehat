import 'dart:io';

import 'package:flutter/services.dart';

/// Refresh Rate 90/120Hz control (v1.2.0).
///
/// Uses a MethodChannel to query the current display refresh rate and set a
/// preferred rate. All logic is in the native Android layer; on other
/// platforms this is a no-op so the app continues to work in tests.
class DisplayMode {
  final int modeId;
  final int width;
  final int height;
  final double refreshRate;

  const DisplayMode({
    required this.modeId,
    required this.width,
    required this.height,
    required this.refreshRate,
  });
}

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

  /// Lists every supported display mode (including id, resolution, rate).
  /// ColorOS / Realme UI honor preferredDisplayModeId more reliably than
  /// preferredRefreshRate alone.
  static Future<List<DisplayMode>> getSupportedModes() async {
    if (!Platform.isAndroid) return const [];
    try {
      final raw = await _channel.invokeListMethod<dynamic>('getSupportedModes');
      if (raw == null) return const [];
      return raw.map((e) {
        final m = Map<String, dynamic>.from(e as Map);
        return DisplayMode(
          modeId: (m['modeId'] as num?)?.toInt() ?? 0,
          width: (m['width'] as num?)?.toInt() ?? 0,
          height: (m['height'] as num?)?.toInt() ?? 0,
          refreshRate: (m['refreshRate'] as num?)?.toDouble() ?? 60.0,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  /// Requests the given refresh rate. Returns true when the system accepted
  /// the request, false otherwise (device may not support it).
  /// If [modeId] is provided, the specific display mode is requested directly
  /// (more reliable on ColorOS / Realme UI).
  static Future<bool> setRefreshRate(
    double rate, {
    int? modeId,
  }) async {
    if (!Platform.isAndroid) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'setRefreshRate',
        {
          'rate': rate,
          if (modeId != null && modeId >= 0) 'modeId': modeId,
        },
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Picks the best supported mode matching the requested refresh rate.
  /// Returns null when no matching mode exists.
  static Future<DisplayMode?> findModeForRate(double rate) async {
    final modes = await getSupportedModes();
    if (modes.isEmpty) return null;
    DisplayMode? best;
    double bestDiff = double.infinity;
    for (final m in modes) {
      final diff = (m.refreshRate - rate).abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        best = m;
      }
    }
    return best;
  }

  /// Finds the closest display mode for [rate] and applies it on Android.
  static Future<bool> applyPreferredRate(double rate) async {
    if (!Platform.isAndroid) return false;
    final mode = await findModeForRate(rate);
    return setRefreshRate(rate, modeId: mode?.modeId);
  }

  /// Common supported rates on Android, in descending order.
  static const List<double> supportedRates = [60.0, 90.0, 120.0];
}
