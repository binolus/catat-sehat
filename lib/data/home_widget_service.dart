import 'dart:io';
import 'package:flutter/services.dart';
import '../domain/health_classifier.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import 'database_helper.dart';
import 'notification_service.dart';

class HomeWidgetService {
  static const MethodChannel _channel = MethodChannel('id.catatsehat/widget');

  static String _themeModeString(AppThemeMode mode) => switch (mode) {
        AppThemeMode.light => 'light',
        AppThemeMode.dark => 'dark',
        AppThemeMode.system => 'system',
      };

  static String _statusLevelOf(Color color) {
    if (color == AppColors.highRed) return 'high';
    if (color == AppColors.riskOrange || color == AppColors.lowYellow) {
      return 'warn';
    }
    return 'ok';
  }

  /// Immediately updates the Android home screen widget theme when changed in Settings.
  static Future<void> updateThemeMode(AppThemeMode mode) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('updateWidgetTheme', {
        'themeMode': _themeModeString(mode),
      });
    } catch (_) {}
  }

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

  /// Pushes the latest medication + BP + Blood Sugar snapshot + theme mode +
  /// remaining slots to the Android home screen widget (Opsi B).
  static Future<void> pushSnapshot({
    required UserProfile profile,
    required List<MedicationSchedule> schedules,
    required List<MedicationLog> todayLogs,
    required BloodPressureRecord? latestBp,
    required BloodSugarRecord? latestBs,
  }) async {
    if (!Platform.isAndroid) return;
    try {
      final today = DateTime.now();
      final todayKey = formatDateKey(today);
      final activeSchedules =
          schedules.where((s) => s.isActiveOnDate(today)).toList();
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
      final remaining = slots
          .where((p) => !takenKeys.contains('${p.$1.id}|${p.$2}'))
          .toList();
      final takenCount = slots.length - remaining.length;
      final nextDue = remaining.firstOrNull;

      final String medLabel;
      final String medValue;
      final bool hasDue;
      final bool allDone;
      int scheduleId = -1;
      String scheduledTime = '';

      if (activeSchedules.isEmpty) {
        medLabel = 'Pengingat Obat';
        medValue = 'Belum ada jadwal obat aktif';
        hasDue = false;
        allDone = false;
      } else if (nextDue == null) {
        medLabel = '✓ Obat Rutin Hari Ini';
        medValue = 'Semua dosis selesai ($takenCount/${slots.length})';
        hasDue = false;
        allDone = true;
      } else {
        medLabel = 'Obat Berikutnya • ${nextDue.$2}';
        medValue = '${nextDue.$1.name} ${nextDue.$1.dosage}'.trim();
        hasDue = true;
        allDone = false;
        scheduleId = nextDue.$1.id ?? -1;
        scheduledTime = nextDue.$2;
      }

      String bpValue = 'Belum ada data';
      String bpStatus = '';
      String bpStatusLevel = '';
      if (latestBp != null) {
        bpValue = '${latestBp.systolic}/${latestBp.diastolic} mmHg';
        final res = HealthClassifier.classifyBloodPressure(
          latestBp.systolic,
          latestBp.diastolic,
          profile.bpStandard,
        );
        bpStatus = res.label;
        bpStatusLevel = _statusLevelOf(res.color);
      }

      String bsValue = 'Belum ada data';
      String bsStatus = '';
      String bsStatusLevel = '';
      if (latestBs != null) {
        bsValue = '${latestBs.valueMgDl.round()} mg/dL';
        final res = HealthClassifier.classifyBloodSugar(
          latestBs.valueMgDl,
          latestBs.type,
          profile.bloodSugarStandard,
        );
        bsStatus = res.label;
        bsStatusLevel = _statusLevelOf(res.color);
      }

      await _channel.invokeMethod('updateWidgetSnapshot', {
        'profileName': profile.name,
        'themeMode': _themeModeString(profile.themeMode),
        'medLabel': medLabel,
        'medValue': medValue,
        'hasDueMed': hasDue,
        'allDone': allDone,
        'scheduleId': scheduleId,
        'scheduledTime': scheduledTime,
        'dateKey': todayKey,
        'totalSlots': slots.length,
        'takenCount': takenCount,
        'remainingSlots': remaining
            .map(
              (p) => {
                'scheduleId': p.$1.id ?? -1,
                'scheduledTime': p.$2,
                'title': '${p.$1.name} ${p.$1.dosage}'.trim(),
              },
            )
            .toList(),
        'bpValue': bpValue,
        'bpStatus': bpStatus,
        'bpStatusLevel': bpStatusLevel,
        'bsValue': bsValue,
        'bsStatus': bsStatus,
        'bsStatusLevel': bsStatusLevel,
      });
    } catch (_) {}
  }
}
