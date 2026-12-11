import 'dart:io';
import 'package:flutter/services.dart';
import '../models/health_models.dart';
import 'database_helper.dart';

enum HealthConnectAvailability {
  available,
  updateRequired,
  unavailable,
}

class HealthConnectSample {
  final double? spo2Percent;
  final int? sleepMinutes;
  final int? heartRateBpm;
  final DateTime recordedAt;

  const HealthConnectSample({
    this.spo2Percent,
    this.sleepMinutes,
    this.heartRateBpm,
    required this.recordedAt,
  });
}

class HealthConnectSyncResult {
  final int spo2Imported;
  final int sleepImported;
  final int heartRateRead;
  final int? latestHeartRateBpm;
  final DateTime? latestHeartRateAt;
  final int skippedDuplicates;

  const HealthConnectSyncResult({
    required this.spo2Imported,
    required this.sleepImported,
    required this.heartRateRead,
    this.latestHeartRateBpm,
    this.latestHeartRateAt,
    required this.skippedDuplicates,
  });

  int get totalImported => spo2Imported + sleepImported;
}

class HealthConnectService {
  static const MethodChannel _channel =
      MethodChannel('id.catatsehat/health_connect');

  static Future<HealthConnectAvailability> getAvailability() async {
    if (!Platform.isAndroid) return HealthConnectAvailability.unavailable;
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('getStatus');
      final status = res?['status'] as String? ?? 'unavailable';
      return switch (status) {
        'available' => HealthConnectAvailability.available,
        'update_required' => HealthConnectAvailability.updateRequired,
        _ => HealthConnectAvailability.unavailable,
      };
    } catch (_) {
      return HealthConnectAvailability.unavailable;
    }
  }

  static Future<bool> hasPermissions() async {
    if (!Platform.isAndroid) return false;
    try {
      return (await _channel.invokeMethod<bool>('hasPermissions')) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestPermissions() async {
    if (!Platform.isAndroid) return false;
    try {
      return (await _channel.invokeMethod<bool>('requestPermissions')) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> openHealthConnectSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openHealthConnectSettings');
    } catch (_) {}
  }

  static Future<HealthConnectSyncResult> syncNow({int days = 14}) async {
    if (!Platform.isAndroid) {
      throw UnsupportedError('Health Connect hanya tersedia di Android.');
    }
    final raw = await _channel.invokeMapMethod<String, dynamic>(
      'readHealthData',
      {'days': days},
    );
    return importRawData(raw ?? const <String, dynamic>{});
  }

  /// Pure-Dart importer (also unit-testable) that deduplicates against existing
  /// local SQLite records and persists SpO2 & Sleep records locally.
  static Future<HealthConnectSyncResult> importRawData(
    Map<String, dynamic> raw, {
    DatabaseHelper? dbHelper,
  }) async {
    final db = dbHelper ?? DatabaseHelper.instance;
    final existingSpo2 = await db.getSpo2TempRecords();
    final existingSleep = await db.getSleepRecords();

    int spo2Imported = 0;
    int sleepImported = 0;
    int skipped = 0;

    final spo2Items = (raw['spo2'] as List?) ?? const [];
    for (final item in spo2Items) {
      if (item is! Map) continue;
      final pct = (item['percentage'] as num?)?.toDouble();
      final ms = (item['timeMs'] as num?)?.toInt();
      if (pct == null || ms == null || pct < 50 || pct > 100) continue;
      final ts = DateTime.fromMillisecondsSinceEpoch(ms);
      final isDup = existingSpo2.any(
        (e) => (e.recordedAt.difference(ts).inMinutes).abs() <= 5,
      );
      if (isDup) {
        skipped++;
        continue;
      }
      final rec = Spo2TempRecord(
        spo2Percent: pct,
        recordedAt: ts,
        notes: 'Sinkronisasi Health Connect',
      );
      await db.insertSpo2Temp(rec);
      existingSpo2.add(rec);
      spo2Imported++;
    }

    final sleepItems = (raw['sleep'] as List?) ?? const [];
    for (final item in sleepItems) {
      if (item is! Map) continue;
      final mins = (item['durationMinutes'] as num?)?.toInt();
      final endMs = (item['endTimeMs'] as num?)?.toInt();
      if (mins == null || endMs == null || mins < 15 || mins > 1440) continue;
      final ts = DateTime.fromMillisecondsSinceEpoch(endMs);
      final isDup = existingSleep.any(
        (e) => (e.recordedAt.difference(ts).inMinutes).abs() <= 30,
      );
      if (isDup) {
        skipped++;
        continue;
      }
      final quality = mins >= 420 && mins <= 540
          ? 4
          : (mins >= 360 ? 3 : 2);
      final rec = SleepRecord(
        durationMinutes: mins,
        quality: quality,
        recordedAt: ts,
        notes: 'Sinkronisasi Health Connect',
      );
      await db.insertSleep(rec);
      existingSleep.add(rec);
      sleepImported++;
    }

    final hrItems = (raw['heartRate'] as List?) ?? const [];
    int hrCount = 0;
    int? latestHr;
    DateTime? latestHrAt;
    for (final item in hrItems) {
      if (item is! Map) continue;
      final bpm = (item['bpm'] as num?)?.toInt();
      final ms = (item['timeMs'] as num?)?.toInt();
      if (bpm == null || ms == null || bpm < 30 || bpm > 240) continue;
      hrCount++;
      final ts = DateTime.fromMillisecondsSinceEpoch(ms);
      if (latestHrAt == null || ts.isAfter(latestHrAt)) {
        latestHrAt = ts;
        latestHr = bpm;
      }
    }

    await db.setHealthConnectLastSyncAt(DateTime.now());

    return HealthConnectSyncResult(
      spo2Imported: spo2Imported,
      sleepImported: sleepImported,
      heartRateRead: hrCount,
      latestHeartRateBpm: latestHr,
      latestHeartRateAt: latestHrAt,
      skippedDuplicates: skipped,
    );
  }
}
