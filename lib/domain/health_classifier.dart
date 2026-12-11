import 'package:material_ui/material_ui.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';

class HealthStatusResult {
  final String label;
  final String summary;
  final Color color;
  final Color bgColor;
  final double position; // 0.0..1.0 along visual gauge/bar

  const HealthStatusResult({
    required this.label,
    required this.summary,
    required this.color,
    required this.bgColor,
    required this.position,
  });
}

class HealthClassifier {
  /// IMT dengan pilihan standar resmi (Kemenkes RI / WHO Asia-Pasifik / WHO Global)
  static (double, double) bmiNormalBand([
    BmiStandard standard = BmiStandard.kemenkes,
  ]) {
    return switch (standard) {
      BmiStandard.kemenkes => (18.5, 25.0),
      BmiStandard.whoAsia => (18.5, 22.9),
      BmiStandard.whoGlobal => (18.5, 24.9),
    };
  }

  static double bmiOverweightMax([
    BmiStandard standard = BmiStandard.kemenkes,
  ]) {
    return switch (standard) {
      BmiStandard.kemenkes => 27.0,
      BmiStandard.whoAsia => 24.9,
      BmiStandard.whoGlobal => 29.9,
    };
  }

  static HealthStatusResult classifyBmi(
    double bmi, [
    BmiStandard standard = BmiStandard.kemenkes,
  ]) {
    final (minN, maxN) = bmiNormalBand(standard);
    final maxOver = bmiOverweightMax(standard);
    final maxNStr = maxN.toStringAsFixed(1).replaceAll('.', ',');
    final maxOverStr = maxOver.toStringAsFixed(1).replaceAll('.', ',');

    if (bmi < minN) {
      final t = ((bmi - 13.0) / (minN - 13.0)).clamp(0.05, 0.95);
      return HealthStatusResult(
        label: 'Kurus',
        summary: 'IMT di bawah batas normal (< 18,5). Perhatikan asupan gizi seimbang.',
        color: AppColors.lowYellow,
        bgColor: AppColors.lowYellowBg,
        position: t * 0.25,
      );
    }
    final isNormal = standard == BmiStandard.kemenkes ? bmi <= maxN : bmi < (maxN + 0.1);
    if (isNormal) {
      final t = ((bmi - minN) / (maxN - minN)).clamp(0.05, 0.95);
      return HealthStatusResult(
        label: 'Normal',
        summary: 'IMT dalam rentang ideal (18,5 – $maxNStr). Pertahankan pola hidup sehat.',
        color: AppColors.normalGreen,
        bgColor: AppColors.normalGreenBg,
        position: 0.25 + t * 0.25,
      );
    }
    final isOverweight =
        standard == BmiStandard.kemenkes ? bmi <= maxOver : bmi < (maxOver + 0.1);
    if (isOverweight) {
      final t = ((bmi - maxN) / (maxOver - maxN)).clamp(0.05, 0.95);
      return HealthStatusResult(
        label: 'Gemuk',
        summary: 'IMT berlebih (${(maxN + 0.1).toStringAsFixed(1).replaceAll('.', ',')} – $maxOverStr). Tingkatkan aktivitas fisik & atur pola makan.',
        color: AppColors.riskOrange,
        bgColor: AppColors.riskOrangeBg,
        position: 0.50 + t * 0.25,
      );
    }
    final t = ((bmi - maxOver) / (38.0 - maxOver)).clamp(0.1, 0.95);
    final obeseOp = standard == BmiStandard.kemenkes
        ? '> $maxOverStr'
        : '≥ ${(maxOver + 0.1).toStringAsFixed(1).replaceAll('.', ',')}';
    return HealthStatusResult(
      label: 'Obesitas',
      summary: 'IMT di kategori obesitas ($obeseOp). Disarankan evaluasi pola makan, olahraga teratur, atau konsultasi dokter.',
      color: AppColors.highRed,
      bgColor: AppColors.highRedBg,
      position: 0.75 + t * 0.25,
    );
  }

  /// Tekanan Darah dengan pilihan pedoman (Kemenkes/ESC-ESH, ACC/AHA 2017, JNC 7)
  static double bpNormalMaxSystolic([
    BpStandard standard = BpStandard.kemenkesEsc,
  ]) {
    return switch (standard) {
      BpStandard.kemenkesEsc => 129.0,
      BpStandard.accAha => 119.0,
      BpStandard.jnc7 => 119.0,
    };
  }

  static HealthStatusResult classifyBloodPressure(
    int systolic,
    int diastolic, [
    BpStandard standard = BpStandard.kemenkesEsc,
  ]) {
    if (systolic < 90 || diastolic < 60) {
      return const HealthStatusResult(
        label: 'Rendah',
        summary: 'Tekanan darah di bawah 90/60 mmHg (hipotensi). Pantau gejala pusing atau lemas.',
        color: AppColors.lowYellow,
        bgColor: AppColors.lowYellowBg,
        position: 0.08,
      );
    }

    switch (standard) {
      case BpStandard.kemenkesEsc:
        if (systolic >= 140 || diastolic >= 90) {
          final t = (((systolic - 140) / 40.0).clamp(0.15, 0.92));
          return HealthStatusResult(
            label: 'Hipertensi',
            summary: 'Tekanan darah tinggi (≥ 140/90 mmHg). Pantau rutin dan konsultasikan dengan dokter.',
            color: AppColors.highRed,
            bgColor: AppColors.highRedBg,
            position: 0.67 + t * 0.33,
          );
        }
        if (systolic >= 130 || diastolic >= 85) {
          final t = (((systolic - 130) / 10.0).clamp(0.15, 0.85));
          return HealthStatusResult(
            label: 'Normal Berisiko',
            summary: 'Tekanan darah normal tinggi (130–139 / 85–89 mmHg). Kurangi garam dan kelola stres.',
            color: AppColors.riskOrange,
            bgColor: AppColors.riskOrangeBg,
            position: 0.34 + t * 0.32,
          );
        }
        if (systolic < 120 && diastolic < 80) {
          return const HealthStatusResult(
            label: 'Optimal',
            summary: 'Tekanan darah optimal (< 120/80 mmHg). Pertahankan gaya hidup sehat.',
            color: AppColors.normalGreen,
            bgColor: AppColors.normalGreenBg,
            position: 0.14,
          );
        }
        return const HealthStatusResult(
          label: 'Normal',
          summary: 'Tekanan darah normal (120–129 / 80–84 mmHg). Tetap pantau secara berkala.',
          color: AppColors.normalGreen,
          bgColor: AppColors.normalGreenBg,
          position: 0.24,
        );

      case BpStandard.accAha:
        if (systolic >= 140 || diastolic >= 90) {
          final t = (((systolic - 140) / 40.0).clamp(0.45, 0.95));
          return HealthStatusResult(
            label: 'Hipertensi Tahap 2',
            summary: 'Tekanan darah ≥ 140/90 mmHg (ACC/AHA Tahap 2). Konsultasikan dengan dokter.',
            color: AppColors.highRed,
            bgColor: AppColors.highRedBg,
            position: 0.67 + t * 0.33,
          );
        }
        if (systolic >= 130 || diastolic >= 80) {
          final t = (((systolic - 130) / 10.0).clamp(0.15, 0.45));
          return HealthStatusResult(
            label: 'Hipertensi Tahap 1',
            summary: 'Tekanan darah 130–139 / 80–89 mmHg (ACC/AHA Tahap 1). Perbaiki gaya hidup & pantau rutin.',
            color: AppColors.highRed,
            bgColor: AppColors.highRedBg,
            position: 0.67 + t * 0.33,
          );
        }
        if (systolic >= 120 && diastolic < 80) {
          final t = (((systolic - 120) / 10.0).clamp(0.2, 0.85));
          return HealthStatusResult(
            label: 'Meningkat',
            summary: 'Tekanan darah meningkat (120–129 / < 80 mmHg). Kurangi natrium dan rutin olahraga.',
            color: AppColors.riskOrange,
            bgColor: AppColors.riskOrangeBg,
            position: 0.34 + t * 0.32,
          );
        }
        return const HealthStatusResult(
          label: 'Normal',
          summary: 'Tekanan darah normal (< 120/80 mmHg). Pertahankan pola hidup sehat.',
          color: AppColors.normalGreen,
          bgColor: AppColors.normalGreenBg,
          position: 0.16,
        );

      case BpStandard.jnc7:
        if (systolic >= 140 || diastolic >= 90) {
          final t = (((systolic - 140) / 40.0).clamp(0.15, 0.92));
          return HealthStatusResult(
            label: 'Hipertensi',
            summary: 'Tekanan darah tinggi (≥ 140/90 mmHg, JNC 7). Pantau rutin & konsultasikan dengan dokter.',
            color: AppColors.highRed,
            bgColor: AppColors.highRedBg,
            position: 0.67 + t * 0.33,
          );
        }
        if (systolic >= 120 || diastolic >= 80) {
          final t = (((systolic - 120) / 20.0).clamp(0.15, 0.88));
          return HealthStatusResult(
            label: 'Prehipertensi',
            summary: 'Prehipertensi (120–139 / 80–89 mmHg, JNC 7). Kurangi garam & perbaiki gaya hidup.',
            color: AppColors.riskOrange,
            bgColor: AppColors.riskOrangeBg,
            position: 0.34 + t * 0.32,
          );
        }
        return const HealthStatusResult(
          label: 'Normal',
          summary: 'Tekanan darah normal (< 120/80 mmHg, JNC 7). Pertahankan pola hidup sehat.',
          color: AppColors.normalGreen,
          bgColor: AppColors.normalGreenBg,
          position: 0.16,
        );
    }
  }

  /// Detak Jantung Istirahat dewasa (AHA / Kemenkes)
  static HealthStatusResult classifyHeartRate(int bpm) {
    if (bpm < 60) {
      return const HealthStatusResult(
        label: 'Nadi Rendah',
        summary: 'Detak jantung istirahat < 60 bpm. Bisa normal pada atlet, perhatikan bila disertai pusing.',
        color: AppColors.lowYellow,
        bgColor: AppColors.lowYellowBg,
        position: 0.15,
      );
    }
    if (bpm <= 100) {
      return const HealthStatusResult(
        label: 'Nadi Normal',
        summary: 'Detak jantung istirahat dalam rentang normal dewasa (60 – 100 bpm).',
        color: AppColors.normalGreen,
        bgColor: AppColors.normalGreenBg,
        position: 0.5,
      );
    }
    return const HealthStatusResult(
      label: 'Nadi Tinggi',
      summary: 'Detak jantung istirahat > 100 bpm. Istirahat sejenak lalu ukur ulang jika perlu.',
      color: AppColors.highRed,
      bgColor: AppColors.highRedBg,
      position: 0.85,
    );
  }

  /// Gula Darah dengan pilihan pedoman (PERKENI / ADA / Kemenkes RI vs WHO / IDF)
  static (double, double) bloodSugarNormalBand(
    BloodSugarType type, [
    BloodSugarStandard standard = BloodSugarStandard.perkeniAda,
  ]) {
    if (type == BloodSugarType.puasa) {
      return standard == BloodSugarStandard.whoIdf ? (70.0, 109.0) : (70.0, 99.0);
    }
    return (70.0, 139.0);
  }

  static HealthStatusResult classifyBloodSugar(
    double value,
    BloodSugarType type, [
    BloodSugarStandard standard = BloodSugarStandard.perkeniAda,
  ]) {
    final (_, normalMax) = bloodSugarNormalBand(type, standard);
    final double riskMax = type == BloodSugarType.puasa ? 125.0 : 199.0;

    if (value < 70) {
      final t = (value / 70.0).clamp(0.1, 0.9);
      return HealthStatusResult(
        label: 'Rendah',
        summary: 'Kadar gula darah < 70 mg/dL (hipoglikemia). Waspadai lemas atau gemetar.',
        color: AppColors.lowYellow,
        bgColor: AppColors.lowYellowBg,
        position: t * 0.25,
      );
    }
    if (value <= normalMax) {
      final t = ((value - 70) / (normalMax - 70)).clamp(0.08, 0.92);
      return HealthStatusResult(
        label: 'Normal',
        summary: 'Kadar gula darah ${type.label.toLowerCase()} dalam batas normal (70 – ${normalMax.toInt()} mg/dL).',
        color: AppColors.normalGreen,
        bgColor: AppColors.normalGreenBg,
        position: 0.25 + t * 0.25,
      );
    }
    if (value <= riskMax) {
      final t = ((value - normalMax) / (riskMax - normalMax)).clamp(0.08, 0.92);
      return HealthStatusResult(
        label: 'Normal Berisiko',
        summary: 'Kadar gula darah di zona waspada (${(normalMax + 1).toInt()} – ${riskMax.toInt()} mg/dL). Batasi gula & karbohidrat sederhana.',
        color: AppColors.riskOrange,
        bgColor: AppColors.riskOrangeBg,
        position: 0.50 + t * 0.25,
      );
    }
    final t = ((value - riskMax) / 100.0).clamp(0.1, 0.92);
    return HealthStatusResult(
      label: 'Tinggi',
      summary: 'Kadar gula darah tinggi (≥ ${(riskMax + 1).toInt()} mg/dL). Disarankan konsultasi ke tenaga medis.',
      color: AppColors.highRed,
      bgColor: AppColors.highRedBg,
      position: 0.75 + t * 0.25,
    );
  }

  /// Kolesterol Total & Profil Lipid (Kemenkes/NCEP ATP III/AHA/PERKI vs WHO/ESC)
  static double cholesterolNormalMax([
    CholesterolStandard standard = CholesterolStandard.kemenkesAtp3,
  ]) {
    return standard == CholesterolStandard.whoEsc ? 189.0 : 199.0;
  }

  static double ldlNormalMax([
    CholesterolStandard standard = CholesterolStandard.kemenkesAtp3,
  ]) {
    return standard == CholesterolStandard.whoEsc ? 115.0 : 129.0;
  }

  static double hdlNormalMin(
    Gender gender, [
    CholesterolStandard standard = CholesterolStandard.kemenkesAtp3,
  ]) {
    if (gender == Gender.male) return 40.0;
    return standard == CholesterolStandard.whoEsc ? 45.0 : 50.0;
  }

  static HealthStatusResult classifyCholesterol(
    double total, [
    CholesterolStandard standard = CholesterolStandard.kemenkesAtp3,
  ]) {
    final limit = standard == CholesterolStandard.whoEsc ? 190.0 : 200.0;
    if (total < limit) {
      final t = ((total - 100) / (limit - 100)).clamp(0.1, 0.92);
      return HealthStatusResult(
        label: 'Normal',
        summary: 'Kolesterol total optimal (< ${limit.toInt()} mg/dL).',
        color: AppColors.normalGreen,
        bgColor: AppColors.normalGreenBg,
        position: t * 0.33,
      );
    }
    if (total < 240) {
      final t = ((total - limit) / (240 - limit)).clamp(0.1, 0.92);
      return HealthStatusResult(
        label: 'Batas Tinggi',
        summary: 'Kolesterol total di ambang batas (${limit.toInt()} – 239 mg/dL). Kurangi lemak jenuh & gorengan.',
        color: AppColors.riskOrange,
        bgColor: AppColors.riskOrangeBg,
        position: 0.34 + t * 0.32,
      );
    }
    final t = ((total - 240) / 80.0).clamp(0.15, 0.92);
    return HealthStatusResult(
      label: 'Tinggi',
      summary: 'Kolesterol total tinggi (≥ 240 mg/dL). Evaluasi pola makan & konsultasi dokter.',
      color: AppColors.highRed,
      bgColor: AppColors.highRedBg,
      position: 0.67 + t * 0.33,
    );
  }

  static HealthStatusResult classifyLdl(
    double ldl, [
    CholesterolStandard standard = CholesterolStandard.kemenkesAtp3,
  ]) {
    final borderlineMin = standard == CholesterolStandard.whoEsc ? 116.0 : 130.0;
    if (ldl < 100) {
      final t = (ldl / 100.0).clamp(0.1, 0.7);
      return HealthStatusResult(
        label: 'Optimal',
        summary: 'Kolesterol LDL optimal (< 100 mg/dL).',
        color: AppColors.normalGreen,
        bgColor: AppColors.normalGreenBg,
        position: t * 0.33,
      );
    }
    if (ldl < borderlineMin) {
      final t = ((ldl - 100) / (borderlineMin - 100)).clamp(0.1, 0.95);
      return HealthStatusResult(
        label: 'Normal',
        summary: 'Kolesterol LDL mendekati optimal (100 – ${(borderlineMin - 1).toInt()} mg/dL).',
        color: AppColors.normalGreen,
        bgColor: AppColors.normalGreenBg,
        position: 0.22 + t * 0.11,
      );
    }
    if (ldl < 160) {
      final t = ((ldl - borderlineMin) / (160 - borderlineMin)).clamp(0.1, 0.92);
      return HealthStatusResult(
        label: 'Batas Tinggi',
        summary: 'Kolesterol LDL di ambang tinggi (${borderlineMin.toInt()} – 159 mg/dL). Kurangi lemak jenuh & trans.',
        color: AppColors.riskOrange,
        bgColor: AppColors.riskOrangeBg,
        position: 0.34 + t * 0.32,
      );
    }
    final t = ((ldl - 160) / 80.0).clamp(0.15, 0.92);
    return HealthStatusResult(
      label: 'Tinggi',
      summary: 'Kolesterol LDL tinggi (≥ 160 mg/dL). Evaluasi gaya hidup & konsultasikan dengan dokter.',
      color: AppColors.highRed,
      bgColor: AppColors.highRedBg,
      position: 0.67 + t * 0.33,
    );
  }

  static HealthStatusResult classifyHdl(
    double hdl,
    Gender gender, [
    CholesterolStandard standard = CholesterolStandard.kemenkesAtp3,
  ]) {
    final minGood = hdlNormalMin(gender, standard);
    if (hdl < minGood) {
      final t = (hdl / minGood).clamp(0.15, 0.9);
      return HealthStatusResult(
        label: 'Rendah',
        summary: 'HDL rendah (< ${minGood.toInt()} mg/dL untuk ${gender.label.toLowerCase()}). Tingkatkan aktivitas fisik & lemak sehat.',
        color: AppColors.riskOrange,
        bgColor: AppColors.riskOrangeBg,
        position: 0.34 + (1.0 - t) * 0.32,
      );
    }
    if (hdl < 60) {
      final t = ((hdl - minGood) / (60 - minGood)).clamp(0.1, 0.9);
      return HealthStatusResult(
        label: 'Normal',
        summary: 'HDL dalam rentang cukup (${minGood.toInt()} – 59 mg/dL).',
        color: AppColors.normalGreen,
        bgColor: AppColors.normalGreenBg,
        position: 0.18 + (1.0 - t) * 0.14,
      );
    }
    return const HealthStatusResult(
      label: 'Optimal',
      summary: 'HDL tinggi / protektif (≥ 60 mg/dL). Baik untuk kesehatan pembuluh darah.',
      color: AppColors.normalGreen,
      bgColor: AppColors.normalGreenBg,
      position: 0.10,
    );
  }

  static HealthStatusResult classifyTriglycerides(double tg) {
    if (tg < 150) {
      final t = (tg / 150.0).clamp(0.1, 0.92);
      return HealthStatusResult(
        label: 'Normal',
        summary: 'Trigliserida normal (< 150 mg/dL).',
        color: AppColors.normalGreen,
        bgColor: AppColors.normalGreenBg,
        position: t * 0.33,
      );
    }
    if (tg < 200) {
      final t = ((tg - 150) / 50.0).clamp(0.1, 0.92);
      return HealthStatusResult(
        label: 'Batas Tinggi',
        summary: 'Trigliserida batas tinggi (150 – 199 mg/dL). Kurangi gula, tepung olahan & minuman manis.',
        color: AppColors.riskOrange,
        bgColor: AppColors.riskOrangeBg,
        position: 0.34 + t * 0.32,
      );
    }
    final t = ((tg - 200) / 200.0).clamp(0.15, 0.92);
    return HealthStatusResult(
      label: 'Tinggi',
      summary: 'Trigliserida tinggi (≥ 200 mg/dL). Batasi gula/lemak & konsultasikan dengan dokter.',
      color: AppColors.highRed,
      bgColor: AppColors.highRedBg,
      position: 0.67 + t * 0.33,
    );
  }

  static HealthStatusResult classifyLipidProfile(
    CholesterolRecord rec,
    Gender gender, [
    CholesterolStandard standard = CholesterolStandard.kemenkesAtp3,
  ]) {
    final results = <HealthStatusResult>[
      classifyCholesterol(rec.totalMgDl, standard),
      if (rec.ldlMgDl != null) classifyLdl(rec.ldlMgDl!, standard),
      if (rec.hdlMgDl != null) classifyHdl(rec.hdlMgDl!, gender, standard),
      if (rec.triglyceridesMgDl != null)
        classifyTriglycerides(rec.triglyceridesMgDl!),
    ];
    var worst = results.first;
    for (final r in results.skip(1)) {
      final rw = _severityRank(worst.color);
      final rr = _severityRank(r.color);
      if (rr > rw || (rr == rw && r.position > worst.position)) {
        worst = r;
      }
    }
    return worst;
  }

  /// Asam Urat (Kemenkes RI RSUP / Kemenkes-WHO POCT / IRA-ACR)
  static (double, double) uricAcidNormalBand(
    Gender gender, [
    UricAcidStandard standard = UricAcidStandard.kemenkesRsup,
  ]) {
    return switch (standard) {
      UricAcidStandard.kemenkesRsup =>
        gender == Gender.female ? (2.4, 6.0) : (3.4, 7.0),
      UricAcidStandard.kemenkesWho =>
        gender == Gender.female ? (2.6, 6.0) : (3.5, 7.0),
      UricAcidStandard.iraAcr => (2.4, 6.8),
    };
  }

  static HealthStatusResult classifyUricAcid(
    double value,
    Gender gender, [
    UricAcidStandard standard = UricAcidStandard.kemenkesRsup,
  ]) {
    final (minN, maxN) = uricAcidNormalBand(gender, standard);
    final minStr = minN.toStringAsFixed(1).replaceAll('.', ',');
    final maxStr = maxN.toStringAsFixed(1).replaceAll('.', ',');
    if (value < minN) {
      final t = (value / minN).clamp(0.15, 0.9);
      return HealthStatusResult(
        label: 'Rendah',
        summary: 'Kadar asam urat di bawah rentang normal (< $minStr mg/dL).',
        color: AppColors.lowYellow,
        bgColor: AppColors.lowYellowBg,
        position: t * 0.33,
      );
    }
    if (value <= maxN) {
      final t = ((value - minN) / (maxN - minN)).clamp(0.1, 0.9);
      final targetLabel = standard == UricAcidStandard.iraAcr
          ? 'batas larut serum dewasa ($minStr – $maxStr mg/dL)'
          : 'normal untuk ${gender.label.toLowerCase()} ($minStr – $maxStr mg/dL)';
      return HealthStatusResult(
        label: 'Normal',
        summary: 'Kadar asam urat $targetLabel.',
        color: AppColors.normalGreen,
        bgColor: AppColors.normalGreenBg,
        position: 0.34 + t * 0.32,
      );
    }
    final t = ((value - maxN) / 4.0).clamp(0.15, 0.92);
    return HealthStatusResult(
      label: 'Tinggi',
      summary: 'Kadar asam urat tinggi (> $maxStr mg/dL). Perbanyak air putih & batasi makanan tinggi purin.',
      color: AppColors.highRed,
      bgColor: AppColors.highRedBg,
      position: 0.67 + t * 0.33,
    );
  }

  /// Fungsi Hati: SGOT (AST) & SGPT (ALT) dengan pilihan standar rujukan resmi
  static double sgotNormalMax(
    Gender gender, [
    LiverStandard standard = LiverStandard.ifccDiasys,
  ]) {
    return switch (standard) {
      LiverStandard.ifccDiasys => gender == Gender.female ? 31.0 : 37.0,
      LiverStandard.rocheNoP5p => gender == Gender.female ? 32.0 : 40.0,
      LiverStandard.kemenkes2011 => 35.0,
      LiverStandard.ifccP5p => gender == Gender.female ? 35.0 : 50.0,
    };
  }

  static double sgptNormalMax(
    Gender gender, [
    LiverStandard standard = LiverStandard.ifccDiasys,
  ]) {
    return switch (standard) {
      LiverStandard.ifccDiasys => gender == Gender.female ? 31.0 : 41.0,
      LiverStandard.rocheNoP5p => gender == Gender.female ? 33.0 : 41.0,
      LiverStandard.kemenkes2011 => 35.0,
      LiverStandard.ifccP5p => gender == Gender.female ? 34.0 : 45.0,
    };
  }

  static HealthStatusResult _classifyEnzyme(
    String name,
    double value,
    double maxNormal,
  ) {
    final borderlineMax = maxNormal * 2.0;
    if (value <= maxNormal) {
      final t = (value / maxNormal).clamp(0.12, 0.92);
      return HealthStatusResult(
        label: 'Normal',
        summary: 'Kadar $name dalam batas normal (≤ ${maxNormal.round()} U/L).',
        color: AppColors.normalGreen,
        bgColor: AppColors.normalGreenBg,
        position: t * 0.33,
      );
    }
    if (value <= borderlineMax) {
      final t = ((value - maxNormal) / (borderlineMax - maxNormal)).clamp(0.12, 0.92);
      return HealthStatusResult(
        label: 'Meningkat Ringan',
        summary: 'Kadar $name sedikit di atas normal (${(maxNormal + 1).round()} – ${borderlineMax.round()} U/L). Kurangi makanan berlemak/alkohol & pantau ulang.',
        color: AppColors.riskOrange,
        bgColor: AppColors.riskOrangeBg,
        position: 0.34 + t * 0.32,
      );
    }
    final t = ((value - borderlineMax) / (maxNormal * 3.0)).clamp(0.15, 0.92);
    return HealthStatusResult(
      label: 'Tinggi',
      summary: 'Kadar $name tinggi (> ${borderlineMax.round()} U/L). Disarankan konsultasi dengan dokter.',
      color: AppColors.highRed,
      bgColor: AppColors.highRedBg,
      position: 0.67 + t * 0.33,
    );
  }

  static HealthStatusResult classifySgot(
    double value,
    Gender gender, [
    LiverStandard standard = LiverStandard.ifccDiasys,
  ]) =>
      _classifyEnzyme('SGOT', value, sgotNormalMax(gender, standard));

  static HealthStatusResult classifySgpt(
    double value,
    Gender gender, [
    LiverStandard standard = LiverStandard.ifccDiasys,
  ]) =>
      _classifyEnzyme('SGPT', value, sgptNormalMax(gender, standard));

  static int _severityRank(Color c) {
    if (c == AppColors.highRed) return 3;
    if (c == AppColors.riskOrange) return 2;
    if (c == AppColors.lowYellow) return 1;
    return 0;
  }

  static HealthStatusResult classifyLiver(
    double? sgot,
    double? sgpt,
    Gender gender, [
    LiverStandard standard = LiverStandard.ifccDiasys,
  ]) {
    final sgotRes = sgot != null ? classifySgot(sgot, gender, standard) : null;
    final sgptRes = sgpt != null ? classifySgpt(sgpt, gender, standard) : null;
    if (sgotRes != null && sgptRes != null) {
      final r1 = _severityRank(sgotRes.color);
      final r2 = _severityRank(sgptRes.color);
      if (r2 > r1) return sgptRes;
      if (r1 > r2) return sgotRes;
      return sgptRes.position >= sgotRes.position ? sgptRes : sgotRes;
    }
    return sgotRes ??
        sgptRes ??
        const HealthStatusResult(
          label: 'Normal',
          summary: 'Belum ada nilai.',
          color: AppColors.normalGreen,
          bgColor: AppColors.normalGreenBg,
          position: 0.16,
        );
  }

  /// Fungsi Ginjal: Ureum & Kreatinin dewasa dengan pilihan standar rujukan resmi
  static (double, double) ureumNormalBand([
    KidneyStandard standard = KidneyStandard.kemenkesRs,
  ]) {
    return switch (standard) {
      KidneyStandard.kemenkesRs => (10.0, 50.0),
      KidneyStandard.rocheEnzymatic => (16.6, 48.5),
      KidneyStandard.rocheJaffe => (16.6, 48.5),
    };
  }

  static (double, double) creatinineNormalBand(
    Gender gender, [
    KidneyStandard standard = KidneyStandard.kemenkesRs,
  ]) {
    return switch (standard) {
      KidneyStandard.kemenkesRs =>
        gender == Gender.female ? (0.6, 1.1) : (0.7, 1.3),
      KidneyStandard.rocheEnzymatic =>
        gender == Gender.female ? (0.51, 0.95) : (0.67, 1.17),
      KidneyStandard.rocheJaffe =>
        gender == Gender.female ? (0.50, 0.90) : (0.70, 1.20),
    };
  }

  static HealthStatusResult classifyUreum(
    double value, [
    KidneyStandard standard = KidneyStandard.kemenkesRs,
  ]) {
    final (minN, maxN) = ureumNormalBand(standard);
    final riskMax = maxN + 20.0;
    if (value < minN) {
      final t = (value / minN).clamp(0.12, 0.9);
      return HealthStatusResult(
        label: 'Rendah',
        summary: 'Kadar ureum di bawah batas normal (< $minN mg/dL).',
        color: AppColors.lowYellow,
        bgColor: AppColors.lowYellowBg,
        position: t * 0.25,
      );
    }
    if (value <= maxN) {
      final t = ((value - minN) / (maxN - minN)).clamp(0.1, 0.9);
      return HealthStatusResult(
        label: 'Normal',
        summary: 'Kadar ureum dalam batas normal ($minN – $maxN mg/dL).',
        color: AppColors.normalGreen,
        bgColor: AppColors.normalGreenBg,
        position: 0.25 + t * 0.25,
      );
    }
    if (value <= riskMax) {
      final t = ((value - maxN) / (riskMax - maxN)).clamp(0.1, 0.9);
      return HealthStatusResult(
        label: 'Meningkat Ringan',
        summary: 'Kadar ureum sedikit meningkat (> $maxN – ${riskMax.toStringAsFixed(0)} mg/dL). Pastikan hidrasi cukup dan evaluasi dengan dokter.',
        color: AppColors.riskOrange,
        bgColor: AppColors.riskOrangeBg,
        position: 0.50 + t * 0.25,
      );
    }
    final t = ((value - riskMax) / 60.0).clamp(0.15, 0.92);
    return HealthStatusResult(
      label: 'Tinggi',
      summary: 'Kadar ureum tinggi (> ${riskMax.toStringAsFixed(0)} mg/dL). Disarankan konsultasi dokter untuk evaluasi fungsi ginjal.',
      color: AppColors.highRed,
      bgColor: AppColors.highRedBg,
      position: 0.75 + t * 0.25,
    );
  }

  static HealthStatusResult classifyCreatinine(
    double value,
    Gender gender, [
    KidneyStandard standard = KidneyStandard.kemenkesRs,
  ]) {
    final (minN, maxN) = creatinineNormalBand(gender, standard);
    final riskMax = maxN + 0.5;
    if (value < minN) {
      final t = (value / minN).clamp(0.12, 0.9);
      return HealthStatusResult(
        label: 'Rendah',
        summary: 'Kadar kreatinin di bawah batas normal (< $minN mg/dL).',
        color: AppColors.lowYellow,
        bgColor: AppColors.lowYellowBg,
        position: t * 0.25,
      );
    }
    if (value <= maxN) {
      final t = ((value - minN) / (maxN - minN)).clamp(0.1, 0.9);
      return HealthStatusResult(
        label: 'Normal',
        summary: 'Kadar kreatinin normal untuk ${gender.label.toLowerCase()} ($minN – $maxN mg/dL).',
        color: AppColors.normalGreen,
        bgColor: AppColors.normalGreenBg,
        position: 0.25 + t * 0.25,
      );
    }
    if (value <= riskMax) {
      final t = ((value - maxN) / (riskMax - maxN)).clamp(0.1, 0.9);
      return HealthStatusResult(
        label: 'Meningkat Ringan',
        summary: 'Kadar kreatinin sedikit meningkat (> $maxN – ${riskMax.toStringAsFixed(2)} mg/dL). Pantau rutin & konsultasikan bila berlanjut.',
        color: AppColors.riskOrange,
        bgColor: AppColors.riskOrangeBg,
        position: 0.50 + t * 0.25,
      );
    }
    final t = ((value - riskMax) / 2.0).clamp(0.15, 0.92);
    return HealthStatusResult(
      label: 'Tinggi',
      summary: 'Kadar kreatinin tinggi (> ${riskMax.toStringAsFixed(2)} mg/dL). Disarankan pemeriksaan lanjutan ke dokter.',
      color: AppColors.highRed,
      bgColor: AppColors.highRedBg,
      position: 0.75 + t * 0.25,
    );
  }

  static HealthStatusResult classifyKidney(
    double? ureum,
    double? creatinine,
    Gender gender, [
    KidneyStandard standard = KidneyStandard.kemenkesRs,
  ]) {
    final uRes = ureum != null ? classifyUreum(ureum, standard) : null;
    final cRes =
        creatinine != null ? classifyCreatinine(creatinine, gender, standard) : null;
    if (uRes != null && cRes != null) {
      final r1 = _severityRank(uRes.color);
      final r2 = _severityRank(cRes.color);
      if (r2 > r1) return cRes;
      if (r1 > r2) return uRes;
      return cRes.position >= uRes.position ? cRes : uRes;
    }
    return uRes ??
        cRes ??
        const HealthStatusResult(
          label: 'Normal',
          summary: 'Belum ada nilai.',
          color: AppColors.normalGreen,
          bgColor: AppColors.normalGreenBg,
          position: 0.37,
        );
  }

  static HealthStatusResult classifyHba1c(double percent) {
    if (percent < 5.7) {
      final t = ((percent - 4.0) / 1.7).clamp(0.1, 0.9);
      return HealthStatusResult(
        label: 'Normal',
        summary: 'HbA1c normal (< 5,7%, acuan PERKENI / ADA).',
        color: AppColors.normalGreen,
        bgColor: AppColors.normalGreenBg,
        position: 0.15 + t * 0.28,
      );
    }
    if (percent < 6.5) {
      final t = ((percent - 5.7) / 0.8).clamp(0.1, 0.9);
      return HealthStatusResult(
        label: 'Pradiabetes',
        summary: 'HbA1c dalam rentang pradiabetes (5,7 - 6,4%). Jaga pola makan dan pantau rutin.',
        color: AppColors.riskOrange,
        bgColor: AppColors.riskOrangeBg,
        position: 0.50 + t * 0.24,
      );
    }
    final t = ((percent - 6.5) / 4.5).clamp(0.15, 0.95);
    return HealthStatusResult(
      label: 'Tinggi',
      summary: 'HbA1c tinggi (>= 6,5%, ambang diabetes PERKENI / ADA). Diskusikan evaluasi terapi dengan dokter.',
      color: AppColors.highRed,
      bgColor: AppColors.highRedBg,
      position: 0.76 + t * 0.22,
    );
  }

  static HealthStatusResult classifySpo2(double spo2) {
    if (spo2 >= 95.0) {
      final t = ((spo2 - 95.0) / 5.0).clamp(0.1, 0.9);
      return HealthStatusResult(
        label: 'Normal',
        summary: 'Saturasi oksigen normal (95 - 100%).',
        color: AppColors.normalGreen,
        bgColor: AppColors.normalGreenBg,
        position: 0.25 + t * 0.25,
      );
    }
    if (spo2 >= 92.0) {
      final t = ((95.0 - spo2) / 3.0).clamp(0.1, 0.9);
      return HealthStatusResult(
        label: 'Perlu Perhatian',
        summary: 'Saturasi oksigen sedikit turun (92 - 94%). Ukur ulang saat istirahat dan pantau keluhan sesak.',
        color: AppColors.riskOrange,
        bgColor: AppColors.riskOrangeBg,
        position: 0.55 + t * 0.18,
      );
    }
    return const HealthStatusResult(
      label: 'Rendah',
      summary: 'Saturasi oksigen rendah (< 92%). Segera cari evaluasi medis bila disertai sesak atau pusing.',
      color: AppColors.highRed,
      bgColor: AppColors.highRedBg,
      position: 0.88,
    );
  }

  static HealthStatusResult classifyTemperature(double tempC) {
    if (tempC < 36.0) {
      return const HealthStatusResult(
        label: 'Rendah',
        summary: 'Suhu tubuh di bawah normal (< 36,0 °C). Hangatkan tubuh dan ukur ulang bila perlu.',
        color: AppColors.lowYellow,
        bgColor: AppColors.lowYellowBg,
        position: 0.15,
      );
    }
    if (tempC <= 37.5) {
      final t = ((tempC - 36.0) / 1.5).clamp(0.1, 0.9);
      return HealthStatusResult(
        label: 'Normal',
        summary: 'Suhu tubuh normal (36,0 - 37,5 °C).',
        color: AppColors.normalGreen,
        bgColor: AppColors.normalGreenBg,
        position: 0.25 + t * 0.25,
      );
    }
    if (tempC <= 38.0) {
      return const HealthStatusResult(
        label: 'Hangat',
        summary: 'Suhu tubuh sedikit meningkat / subfebris (37,6 - 38,0 °C). Istirahat dan cukupi cairan.',
        color: AppColors.riskOrange,
        bgColor: AppColors.riskOrangeBg,
        position: 0.65,
      );
    }
    return const HealthStatusResult(
      label: 'Demam',
      summary: 'Suhu tubuh tinggi / demam (> 38,0 °C). Pantau berkala dan konsultasikan bila berlanjut.',
      color: AppColors.highRed,
      bgColor: AppColors.highRedBg,
      position: 0.88,
    );
  }

  static HealthStatusResult classifySpo2Temp(double? spo2, double? tempC) {
    final sRes = spo2 != null ? classifySpo2(spo2) : null;
    final tRes = tempC != null ? classifyTemperature(tempC) : null;
    if (sRes != null && tRes != null) {
      final r1 = _severityRank(sRes.color);
      final r2 = _severityRank(tRes.color);
      if (r2 > r1) return tRes;
      if (r1 > r2) return sRes;
      return sRes;
    }
    return sRes ??
        tRes ??
        const HealthStatusResult(
          label: 'Normal',
          summary: 'Belum ada nilai.',
          color: AppColors.normalGreen,
          bgColor: AppColors.normalGreenBg,
          position: 0.37,
        );
  }

  static HealthStatusResult classifySleep(int durationMinutes) {
    if (durationMinutes < 360) {
      return const HealthStatusResult(
        label: 'Kurang Tidur',
        summary: 'Durasi tidur kurang dari 6 jam. Usahakan tidur 7 - 9 jam untuk pemulihan optimal.',
        color: AppColors.highRed,
        bgColor: AppColors.highRedBg,
        position: 0.82,
      );
    }
    if (durationMinutes < 420) {
      return const HealthStatusResult(
        label: 'Cukup Ringan',
        summary: 'Durasi tidur 6 - 7 jam. Sedikit di bawah anjuran ideal dewasa (7 - 9 jam).',
        color: AppColors.riskOrange,
        bgColor: AppColors.riskOrangeBg,
        position: 0.60,
      );
    }
    if (durationMinutes <= 540) {
      return const HealthStatusResult(
        label: 'Optimal',
        summary: 'Durasi tidur ideal dewasa (7 - 9 jam per malam).',
        color: AppColors.normalGreen,
        bgColor: AppColors.normalGreenBg,
        position: 0.38,
      );
    }
    return const HealthStatusResult(
      label: 'Berlebih',
      summary: 'Durasi tidur lebih dari 9 jam. Evaluasi kualitas tidur bila tetap merasa lelah.',
      color: AppColors.lowYellow,
      bgColor: AppColors.lowYellowBg,
      position: 0.20,
    );
  }

  static HealthStatusResult classifyWaist(double cm, Gender gender) {
    final limit = gender == Gender.female ? 80.0 : 90.0;
    if (cm <= limit) {
      final t = ((cm - 55.0) / (limit - 55.0)).clamp(0.1, 0.9);
      return HealthStatusResult(
        label: 'Normal',
        summary: 'Lingkar perut normal untuk ${gender.label.toLowerCase()} (<= ${limit.toStringAsFixed(0)} cm, acuan Kemenkes RI).',
        color: AppColors.normalGreen,
        bgColor: AppColors.normalGreenBg,
        position: 0.22 + t * 0.26,
      );
    }
    final excess = cm - limit;
    if (excess <= 10.0) {
      return HealthStatusResult(
        label: 'Berisiko',
        summary: 'Lingkar perut melebihi batas Kemenkes RI (> ${limit.toStringAsFixed(0)} cm untuk ${gender.label.toLowerCase()}). Risiko sindrom metabolik meningkat.',
        color: AppColors.riskOrange,
        bgColor: AppColors.riskOrangeBg,
        position: 0.65,
      );
    }
    return HealthStatusResult(
      label: 'Tinggi',
      summary: 'Lingkar perut jauh di atas batas Kemenkes RI (> ${(limit + 10).toStringAsFixed(0)} cm). Disarankan pengaturan pola makan dan aktivitas fisik.',
      color: AppColors.highRed,
      bgColor: AppColors.highRedBg,
      position: 0.88,
    );
  }
}
