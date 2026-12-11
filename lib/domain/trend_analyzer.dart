import '../models/health_models.dart';

class TrendInsight {
  final String title;
  final String headline;
  final String detail;
  final bool isWarning;

  const TrendInsight({
    required this.title,
    required this.headline,
    required this.detail,
    this.isWarning = false,
  });
}

class LocalTrendSummary {
  final int windowDays;
  final double? morningAvgSys;
  final double? morningAvgDia;
  final double? eveningAvgSys;
  final double? eveningAvgDia;
  final double? medAdherencePercent;
  final int routineTakenCount;
  final int routineExpectedCount;
  final int prnCount;
  final List<TrendInsight> insights;

  const LocalTrendSummary({
    this.windowDays = 30,
    this.morningAvgSys,
    this.morningAvgDia,
    this.eveningAvgSys,
    this.eveningAvgDia,
    this.medAdherencePercent,
    this.routineTakenCount = 0,
    this.routineExpectedCount = 0,
    this.prnCount = 0,
    this.insights = const [],
  });
}

class TrendAnalyzer {
  static LocalTrendSummary analyze({
    required List<BloodPressureRecord> bpRecords,
    required List<BloodSugarRecord> bsRecords,
    required List<BmiRecord> bmiRecords,
    required List<MedicationSchedule> schedules,
    required List<MedicationLog> medLogs,
    required List<PrnMedicationLog> prnLogs,
    required List<CheckupReminder> checkups,
    DateTime? now,
    int windowDays = 30,
  }) {
    final refNow = now ?? DateTime.now();
    final cutoff = refNow.subtract(Duration(days: windowDays));
    final insights = <TrendInsight>[];

    // 1. Morning (04:00-11:59) vs Evening (17:00-23:59) Blood Pressure
    final recentBp = bpRecords.where((r) => !r.recordedAt.isBefore(cutoff)).toList();
    final morningBp = recentBp
        .where((r) => r.recordedAt.hour >= 4 && r.recordedAt.hour < 12)
        .toList();
    final eveningBp = recentBp
        .where((r) => r.recordedAt.hour >= 17 && r.recordedAt.hour <= 23)
        .toList();

    double? mSys, mDia, eSys, eDia;
    if (morningBp.isNotEmpty) {
      mSys = morningBp.map((e) => e.systolic).reduce((a, b) => a + b) /
          morningBp.length;
      mDia = morningBp.map((e) => e.diastolic).reduce((a, b) => a + b) /
          morningBp.length;
    }
    if (eveningBp.isNotEmpty) {
      eSys = eveningBp.map((e) => e.systolic).reduce((a, b) => a + b) /
          eveningBp.length;
      eDia = eveningBp.map((e) => e.diastolic).reduce((a, b) => a + b) /
          eveningBp.length;
    }

    if (mSys != null && mDia != null && eSys != null && eDia != null) {
      final diffSys = (mSys - eSys).round();
      final diffAbs = diffSys.abs();
      final relation = diffSys > 3
          ? 'Tensi pagi rata-rata $diffAbs mmHg lebih tinggi dibanding malam.'
          : (diffSys < -3
              ? 'Tensi malam rata-rata $diffAbs mmHg lebih tinggi dibanding pagi.'
              : 'Tensi pagi dan malam relatif stabil (selisih $diffAbs mmHg).');
      insights.add(
        TrendInsight(
          title: 'Tekanan Darah Pagi vs Malam ($windowDays hari)',
          headline:
              'Pagi ${mSys.round()}/${mDia.round()} vs Malam ${eSys.round()}/${eDia.round()} mmHg',
          detail: relation,
          isWarning: diffAbs >= 15 || mSys >= 140 || eSys >= 140,
        ),
      );
    } else if (recentBp.isNotEmpty) {
      final avgS = recentBp.map((e) => e.systolic).reduce((a, b) => a + b) /
          recentBp.length;
      final avgD = recentBp.map((e) => e.diastolic).reduce((a, b) => a + b) /
          recentBp.length;
      insights.add(
        TrendInsight(
          title: 'Rata-Rata Tekanan Darah ($windowDays hari)',
          headline: '${avgS.round()}/${avgD.round()} mmHg (${recentBp.length}x ukur)',
          detail:
              'Tambahkan catatan pagi dan malam untuk melihat perbandingan tensi pagi vs malam.',
          isWarning: avgS >= 140 || avgD >= 90,
        ),
      );
    }

    // 2. Medication Adherence + PRN count
    final activeSchedules = schedules.where((s) => s.active).toList();
    final recentLogs = medLogs.where((l) => !l.takenAt.isBefore(cutoff)).toList();
    final recentPrn = prnLogs.where((p) => !p.takenAt.isBefore(cutoff)).toList();

    int expected = 0;
    for (final s in activeSchedules) {
      final activeSince = s.createdAt.isAfter(cutoff) ? s.createdAt : cutoff;
      final daysActive = refNow.difference(activeSince).inDays + 1;
      expected += daysActive.clamp(1, windowDays) * s.times.length;
    }
    double? adherence;
    if (expected > 0) {
      adherence = ((recentLogs.length / expected) * 100.0).clamp(0.0, 100.0);
      insights.add(
        TrendInsight(
          title: 'Kepatuhan Minum Obat ($windowDays hari)',
          headline: '${adherence.round()}% (${recentLogs.length}/$expected dosis)',
          detail: recentPrn.isEmpty
              ? 'Tidak ada obat insidental tambahan dalam $windowDays hari terakhir.'
              : 'Tercatat juga ${recentPrn.length}x obat insidental di luar jadwal rutin.',
          isWarning: adherence < 80,
        ),
      );
    } else if (recentPrn.isNotEmpty) {
      insights.add(
        TrendInsight(
          title: 'Obat Insidental ($windowDays hari)',
          headline: '${recentPrn.length}x konsumsi obat sesuai kebutuhan',
          detail: 'Tercatat di riwayat obat harian gabungan.',
        ),
      );
    }

    // 3. Blood Sugar 30-day average
    final recentBs = bsRecords.where((r) => !r.recordedAt.isBefore(cutoff)).toList();
    if (recentBs.isNotEmpty) {
      final avgBs = recentBs.map((e) => e.valueMgDl).reduce((a, b) => a + b) /
          recentBs.length;
      insights.add(
        TrendInsight(
          title: 'Rata-Rata Gula Darah ($windowDays hari)',
          headline: '${avgBs.round()} mg/dL (${recentBs.length}x cek)',
          detail: avgBs >= 140
              ? 'Rata-rata cenderung tinggi. Evaluasi pola makan dan jadwal cek puasa/2 jam PP.'
              : 'Rata-rata gula darah terjaga dalam rentang aman.',
          isWarning: avgBs >= 140,
        ),
      );
    }

    // 4. Weight delta (latest vs oldest within 30 days)
    final recentBmi = bmiRecords.where((r) => !r.recordedAt.isBefore(cutoff)).toList();
    if (recentBmi.length >= 2) {
      recentBmi.sort((a, b) => a.recordedAt.compareTo(b.recordedAt));
      final deltaKg = recentBmi.last.weightKg - recentBmi.first.weightKg;
      final sign = deltaKg > 0 ? '+' : '';
      insights.add(
        TrendInsight(
          title: 'Perubahan Berat Badan ($windowDays hari)',
          headline: '$sign${deltaKg.toStringAsFixed(1)} kg (${recentBmi.last.weightKg.toStringAsFixed(1)} kg)',
          detail:
              'Dibandingkan dengan catatan awal ${recentBmi.first.weightKg.toStringAsFixed(1)} kg dalam periode ini.',
        ),
      );
    }

    // 5. Nearest upcoming checkup
    final activeCheckups = checkups.where((c) => c.active).toList()
      ..sort((a, b) => a.nextDate.compareTo(b.nextDate));
    if (activeCheckups.isNotEmpty) {
      final nearest = activeCheckups.first;
      final daysLeft = DateTime(
        nearest.nextDate.year,
        nearest.nextDate.month,
        nearest.nextDate.day,
      ).difference(DateTime(refNow.year, refNow.month, refNow.day)).inDays;
      final timing = daysLeft < 0
          ? 'Terlewat ${daysLeft.abs()} hari'
          : (daysLeft == 0 ? 'Hari ini' : '$daysLeft hari lagi');
      insights.add(
        TrendInsight(
          title: 'Jadwal Kontrol Terdekat',
          headline: '${nearest.title} ($timing)',
          detail: nearest.location ?? nearest.category.label,
          isWarning: daysLeft <= 3,
        ),
      );
    }

    return LocalTrendSummary(
      windowDays: windowDays,
      morningAvgSys: mSys,
      morningAvgDia: mDia,
      eveningAvgSys: eSys,
      eveningAvgDia: eDia,
      medAdherencePercent: adherence,
      routineTakenCount: recentLogs.length,
      routineExpectedCount: expected,
      prnCount: recentPrn.length,
      insights: insights,
    );
  }
}
