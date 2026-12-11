import 'dart:io';
import 'package:flutter/services.dart';
import '../models/health_models.dart';
import '../widgets/common_widgets.dart';
import 'database_helper.dart';
import 'notification_service.dart';

class HomeWidgetService {
  static const MethodChannel _channel = MethodChannel('id.catatsehat/widget');

  /// Drains any 1-tap medication completions tapped on the Android home screen
  /// widget while the app was closed, applying them into local SQLite.
  static Future<int> syncPendingToggles() async {
    if (!Platform.isAndroid) return 0;
    try {
      final rawList =
          await _channel.invokeListMethod<dynamic>('consumePendingMedToggles');
      if (rawList == null || rawList.isEmpty) return 0;

      final db = DatabaseHelper.instance;
      final schedules = await db.getMedicationSchedules();
      int applied = 0;

      for (final item in rawList) {
        if (item is! Map) continue;
        final schedId = (item['scheduleId'] as num?)?.toInt() ?? -1;
        final schedTime = (item['scheduledTime'] as String?) ?? '';
        final dateKey = (item['dateKey'] as String?) ?? '';
        if (schedId <= 0 || schedTime.isEmpty || dateKey.isEmpty) continue;

        final sched = schedules.where((s) => s.id == schedId).firstOrNull;
        if (sched == null) continue;

        final existingLogs = await db.getMedicationLogs(dateKey: dateKey);
        final alreadyTaken = existingLogs.any(
          (l) => l.scheduleId == schedId && l.scheduledTime == schedTime,
        );
        if (!alreadyTaken) {
          await db.toggleMedicationTaken(
            schedule: sched,
            scheduledTime: schedTime,
            dateKey: dateKey,
          );
          applied++;
        }
      }

      if (applied > 0) {
        final refreshed = await db.getMedicationSchedules();
        await NotificationService.instance
            .syncMedicationNotifications(refreshed);
      }
      return applied;
    } catch (_) {
      return 0;
    }
  }

  /// Pushes the latest medication + BP + Blood Sugar snapshot to the Android
  /// home screen widget.
  static Future<void> pushSnapshot({
    required String profileName,
    required List<MedicationSchedule> schedules,
    required List<MedicationLog> todayLogs,
    required BloodPressureRecord? latestBp,
    required BloodSugarRecord? latestBs,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      final todayKey = formatDateKey(DateTime.now());
      final activeSchedules = schedules.where((s) => s.active).toList();
      final slots = <(MedicationSchedule, String)>[];
      for (final s in activeSchedules) {
        for (final t in s.times) {
          slots.add((s, t));
        }
      }
      slots.sort((a, b) => a.$2.compareTo(b.$2));
      final takenKeys = {
        for (final l in todayLogs) '${l.scheduleId}|${l.scheduledTime}',
      };
      final nextDue = slots
          .where((p) => !takenKeys.contains('${p.$1.id}|${p.$2}'))
          .firstOrNull;

      final String medLabel;
      final String medValue;
      final bool hasDue;
      int scheduleId = -1;
      String scheduledTime = '';

      if (activeSchedules.isEmpty) {
        medLabel = 'Pengingat Obat';
        medValue = 'Belum ada jadwal obat aktif';
        hasDue = false;
      } else if (nextDue == null) {
        medLabel = 'Obat Rutin Hari Ini';
        medValue = 'Selesai (${slots.length}/${slots.length})';
        hasDue = false;
      } else {
        medLabel = 'Obat Berikutnya • ${nextDue.$2}';
        medValue = '${nextDue.$1.name} ${nextDue.$1.dosage}'.trim();
        hasDue = true;
        scheduleId = nextDue.$1.id ?? -1;
        scheduledTime = nextDue.$2;
      }

      final bpValue = latestBp != null
          ? '${latestBp.systolic}/${latestBp.diastolic} mmHg'
          : 'Belum ada data';
      final bsValue = latestBs != null
          ? '${latestBs.valueMgDl.round()} mg/dL'
          : 'Belum ada data';

      await _channel.invokeMethod('updateWidgetSnapshot', {
        'profileName': profileName,
        'medLabel': medLabel,
        'medValue': medValue,
        'hasDueMed': hasDue,
        'scheduleId': scheduleId,
        'scheduledTime': scheduledTime,
        'dateKey': todayKey,
        'bpValue': bpValue,
        'bsValue': bsValue,
      });
    } catch (_) {}
  }
}
