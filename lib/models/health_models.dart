enum Gender {
  male('Laki-laki'),
  female('Perempuan');

  final String label;
  const Gender(this.label);

  static Gender fromString(String? value) {
    return value == 'female' ? Gender.female : Gender.male;
  }
}

enum BmiStandard {
  kemenkes(
    'kemenkes',
    'Kemenkes RI (P2PTM)',
    'Kemenkes RI (P2PTM)',
  ),
  whoAsia(
    'who_asia',
    'WHO Asia-Pasifik (WPRO)',
    'WHO Regional Office for the Western Pacific (WPRO, 2000)',
  ),
  whoGlobal(
    'who_global',
    'WHO Global / CDC',
    'WHO Global & CDC (Dewasa Umum)',
  );

  final String key;
  final String label;
  final String citation;
  const BmiStandard(this.key, this.label, this.citation);

  static BmiStandard fromKey(String? key) {
    for (final v in values) {
      if (v.key == key) return v;
    }
    return BmiStandard.kemenkes;
  }
}

enum BpStandard {
  kemenkesEsc(
    'kemenkes_esc',
    'Kemenkes RI / ESC-ESH (2018) / InaSH',
    'Kemenkes RI, InaSH & ESC/ESH Guidelines (2018)',
  ),
  accAha(
    'acc_aha',
    'ACC / AHA (2017)',
    'ACC/AHA High Blood Pressure Guideline (2017)',
  ),
  jnc7(
    'jnc7',
    'JNC 7 (NHLBI)',
    'Seventh Report of the Joint National Committee (JNC 7)',
  );

  final String key;
  final String label;
  final String citation;
  const BpStandard(this.key, this.label, this.citation);

  static BpStandard fromKey(String? key) {
    for (final v in values) {
      if (v.key == key) return v;
    }
    return BpStandard.kemenkesEsc;
  }
}

enum BloodSugarStandard {
  perkeniAda(
    'perkeni_ada',
    'PERKENI / ADA / Kemenkes RI',
    'PERKENI (2021), ADA Standards of Care & Kemenkes RI',
  ),
  whoIdf(
    'who_idf',
    'WHO / IDF',
    'WHO & International Diabetes Federation (IDF)',
  );

  final String key;
  final String label;
  final String citation;
  const BloodSugarStandard(this.key, this.label, this.citation);

  static BloodSugarStandard fromKey(String? key) {
    for (final v in values) {
      if (v.key == key) return v;
    }
    return BloodSugarStandard.perkeniAda;
  }
}

enum CholesterolStandard {
  kemenkesAtp3(
    'kemenkes_atp3',
    'Kemenkes RI / NCEP ATP III / AHA / PERKI',
    'Kemenkes RI, PERKI, AHA & NCEP ATP III',
  ),
  whoEsc(
    'who_esc',
    'WHO / ESC',
    'WHO & European Society of Cardiology (ESC — batas < 190 mg/dL)',
  );

  final String key;
  final String label;
  final String citation;
  const CholesterolStandard(this.key, this.label, this.citation);

  static CholesterolStandard fromKey(String? key) {
    for (final v in values) {
      if (v.key == key) return v;
    }
    return CholesterolStandard.kemenkesAtp3;
  }
}

enum UricAcidStandard {
  kemenkesRsup(
    'kemenkes_rsup',
    'Kemenkes RI (RSUP / Spektrofotometri)',
    'Kemenkes RI (RSUP / Metode Spektrofotometri)',
  ),
  kemenkesWho(
    'kemenkes_who',
    'Kemenkes RI / WHO (POCT)',
    'Kemenkes RI & WHO (Metode POCT / Umum)',
  ),
  iraAcr(
    'ira_acr',
    'IRA / ACR (Batas Jenuh Serum)',
    'Perhimpunan Reumatologi Indonesia (IRA 2018/2024) & ACR',
  );

  final String key;
  final String label;
  final String citation;
  const UricAcidStandard(this.key, this.label, this.citation);

  static UricAcidStandard fromKey(String? key) {
    for (final v in values) {
      if (v.key == key) return v;
    }
    return UricAcidStandard.kemenkesRsup;
  }
}

enum LiverStandard {
  ifccDiasys(
    'ifcc_diasys',
    'IFCC Tanpa P-5-P (DiaSys / CDC NHANES)',
    'DiaSys ALAT FS & CDC NHANES (IFCC 37 °C tanpa P-5-P)',
  ),
  rocheNoP5p(
    'roche_no_p5p',
    'Roche Cobas (IFCC Tanpa P-5-P)',
    'Roche Cobas ASTL/ALTL (IFCC 37 °C tanpa P-5-P)',
  ),
  kemenkes2011(
    'kemenkes_2011',
    'Kemenkes RI (2011)',
    'Pedoman Interpretasi Data Klinik Kemenkes RI (2011)',
  ),
  ifccP5p(
    'ifcc_p5p',
    'IFCC Dengan P-5-P (Roche / DiaSys)',
    'Roche Cobas ASTP & DiaSys ALAT (IFCC 37 °C dengan P-5-P)',
  );

  final String key;
  final String label;
  final String citation;
  const LiverStandard(this.key, this.label, this.citation);

  static LiverStandard fromKey(String? key) {
    for (final v in values) {
      if (v.key == key) return v;
    }
    return LiverStandard.ifccDiasys;
  }
}

enum KidneyStandard {
  kemenkesRs(
    'kemenkes_rs',
    'Kemenkes RI 2011 / Lab RS Umum (Jaffe)',
    'Pedoman Interpretasi Data Klinik Kemenkes RI (2011) & Lab RS Indonesia',
  ),
  rocheEnzymatic(
    'roche_enzymatic',
    'Roche Cobas Enzimatik / CDC NHANES',
    'Roche Cobas UREAL & CREP2 Enzimatik / CDC NHANES',
  ),
  rocheJaffe(
    'roche_jaffe',
    'Roche Cobas Jaffe Gen.2',
    'Roche Cobas UREAL & Creatinine Jaffé Gen.2',
  );

  final String key;
  final String label;
  final String citation;
  const KidneyStandard(this.key, this.label, this.citation);

  static KidneyStandard fromKey(String? key) {
    for (final v in values) {
      if (v.key == key) return v;
    }
    return KidneyStandard.kemenkesRs;
  }
}

enum MetricCardType {
  bmi('bmi', 'Tinggi dan Berat Badan'),
  bloodPressure('blood_pressure', 'Tekanan Darah'),
  bloodSugar('blood_sugar', 'Gula Darah'),
  cholesterol('cholesterol', 'Kolesterol & Lipid'),
  uricAcid('uric_acid', 'Asam Urat'),
  liver('liver', 'SGOT & SGPT'),
  kidney('kidney', 'Ureum & Kreatinin'),
  hba1c('hba1c', 'HbA1c', isOptional: true),
  spo2Temp('spo2_temp', 'SpO2 & Suhu Tubuh', isOptional: true),
  sleep('sleep', 'Durasi & Pola Tidur', isOptional: true),
  waist('waist', 'Lingkar Perut', isOptional: true);

  final String key;
  final String title;
  final bool isOptional;
  const MetricCardType(this.key, this.title, {this.isOptional = false});

  static MetricCardType? fromKey(String key) {
    for (final v in values) {
      if (v.key == key) return v;
    }
    return null;
  }
}

enum BloodSugarType {
  sewaktu('sewaktu', 'Sewaktu'),
  puasa('puasa', 'Puasa'),
  pp2Jam('pp2jam', '2 Jam PP');

  final String key;
  final String label;
  const BloodSugarType(this.key, this.label);

  static BloodSugarType fromKey(String key) {
    for (final v in values) {
      if (v.key == key) return v;
    }
    return BloodSugarType.sewaktu;
  }
}

enum ChartRange {
  day('Hari', 1),
  week('Minggu', 7),
  month('Bulan', 30),
  year('1 Tahun', 365);

  final String label;
  final int days;
  const ChartRange(this.label, this.days);
}

enum AppThemeMode {
  system('system', 'Ikuti HP'),
  light('light', 'Terang'),
  dark('dark', 'Gelap');

  final String key;
  final String label;
  const AppThemeMode(this.key, this.label);

  static AppThemeMode fromKey(String? key) {
    for (final v in values) {
      if (v.key == key) return v;
    }
    return AppThemeMode.system;
  }
}

enum RestoreMode {
  merge,
  overwrite,
}

class RestoreResult {
  final int addedRecords;
  final int skippedDuplicates;
  final RestoreMode mode;

  const RestoreResult({
    required this.addedRecords,
    required this.skippedDuplicates,
    required this.mode,
  });
}

class UserProfile {
  final int id;
  final String name;
  final Gender gender;
  final String? photoPath;
  final bool appLockEnabled;
  final bool onboardingCompleted;
  final bool medReminderEnabled;
  final bool lowStockAlertEnabled;
  final AppThemeMode themeMode;
  final bool largeTextEnabled;
  final bool highContrastEnabled;
  final double preferredRefreshRate;
  final bool bgUpdateCheckEnabled;
  final BmiStandard bmiStandard;
  final BpStandard bpStandard;
  final BloodSugarStandard bloodSugarStandard;
  final CholesterolStandard cholesterolStandard;
  final UricAcidStandard uricAcidStandard;
  final LiverStandard liverStandard;
  final KidneyStandard kidneyStandard;

  const UserProfile({
    this.id = 1,
    required this.name,
    required this.gender,
    this.photoPath,
    this.appLockEnabled = false,
    this.onboardingCompleted = true,
    this.medReminderEnabled = true,
    this.lowStockAlertEnabled = true,
    this.themeMode = AppThemeMode.system,
    this.largeTextEnabled = false,
    this.highContrastEnabled = false,
    this.preferredRefreshRate = 60.0,
    this.bgUpdateCheckEnabled = true,
    this.bmiStandard = BmiStandard.kemenkes,
    this.bpStandard = BpStandard.kemenkesEsc,
    this.bloodSugarStandard = BloodSugarStandard.perkeniAda,
    this.cholesterolStandard = CholesterolStandard.kemenkesAtp3,
    this.uricAcidStandard = UricAcidStandard.kemenkesRsup,
    this.liverStandard = LiverStandard.ifccDiasys,
    this.kidneyStandard = KidneyStandard.kemenkesRs,
  });

  UserProfile copyWith({
    int? id,
    String? name,
    Gender? gender,
    String? photoPath,
    bool clearPhoto = false,
    bool? appLockEnabled,
    bool? onboardingCompleted,
    bool? medReminderEnabled,
    bool? lowStockAlertEnabled,
    AppThemeMode? themeMode,
    bool? largeTextEnabled,
    bool? highContrastEnabled,
    double? preferredRefreshRate,
    bool? bgUpdateCheckEnabled,
    BmiStandard? bmiStandard,
    BpStandard? bpStandard,
    BloodSugarStandard? bloodSugarStandard,
    CholesterolStandard? cholesterolStandard,
    UricAcidStandard? uricAcidStandard,
    LiverStandard? liverStandard,
    KidneyStandard? kidneyStandard,
  }) =>
      UserProfile(
        id: id ?? this.id,
        name: name ?? this.name,
        gender: gender ?? this.gender,
        photoPath: clearPhoto ? null : (photoPath ?? this.photoPath),
        appLockEnabled: appLockEnabled ?? this.appLockEnabled,
        onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
        medReminderEnabled: medReminderEnabled ?? this.medReminderEnabled,
        lowStockAlertEnabled: lowStockAlertEnabled ?? this.lowStockAlertEnabled,
        themeMode: themeMode ?? this.themeMode,
        largeTextEnabled: largeTextEnabled ?? this.largeTextEnabled,
        highContrastEnabled: highContrastEnabled ?? this.highContrastEnabled,
        preferredRefreshRate: preferredRefreshRate ?? this.preferredRefreshRate,
        bgUpdateCheckEnabled: bgUpdateCheckEnabled ?? this.bgUpdateCheckEnabled,
        bmiStandard: bmiStandard ?? this.bmiStandard,
        bpStandard: bpStandard ?? this.bpStandard,
        bloodSugarStandard: bloodSugarStandard ?? this.bloodSugarStandard,
        cholesterolStandard: cholesterolStandard ?? this.cholesterolStandard,
        uricAcidStandard: uricAcidStandard ?? this.uricAcidStandard,
        liverStandard: liverStandard ?? this.liverStandard,
        kidneyStandard: kidneyStandard ?? this.kidneyStandard,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'gender': gender.name,
        'photo_path': photoPath,
        'app_lock_enabled': appLockEnabled ? 1 : 0,
        'onboarding_completed': onboardingCompleted ? 1 : 0,
        'med_reminder_enabled': medReminderEnabled ? 1 : 0,
        'low_stock_alert_enabled': lowStockAlertEnabled ? 1 : 0,
        'theme_mode': themeMode.key,
        'large_text_enabled': largeTextEnabled ? 1 : 0,
        'high_contrast_enabled': highContrastEnabled ? 1 : 0,
        'preferred_refresh_rate': preferredRefreshRate,
        'bg_update_check_enabled': bgUpdateCheckEnabled ? 1 : 0,
        'bmi_standard': bmiStandard.key,
        'bp_standard': bpStandard.key,
        'bs_standard': bloodSugarStandard.key,
        'chol_standard': cholesterolStandard.key,
        'uric_standard': uricAcidStandard.key,
        'liver_standard': liverStandard.key,
        'kidney_standard': kidneyStandard.key,
      };

  factory UserProfile.fromMap(Map<String, dynamic> map) => UserProfile(
        id: (map['id'] as num?)?.toInt() ?? 1,
        name: (map['name'] as String?)?.trim().isNotEmpty == true
            ? map['name'] as String
            : 'Pengguna',
        gender: Gender.fromString(map['gender'] as String?),
        photoPath: (map['photo_path'] as String?)?.trim().isNotEmpty == true
            ? map['photo_path'] as String
            : null,
        appLockEnabled: (map['app_lock_enabled'] as int? ?? 0) == 1,
        onboardingCompleted: (map['onboarding_completed'] as int? ?? 1) == 1,
        medReminderEnabled: (map['med_reminder_enabled'] as int? ?? 1) == 1,
        lowStockAlertEnabled: (map['low_stock_alert_enabled'] as int? ?? 1) == 1,
        themeMode: AppThemeMode.fromKey(map['theme_mode'] as String?),
        largeTextEnabled: (map['large_text_enabled'] as int? ?? 0) == 1,
        highContrastEnabled: (map['high_contrast_enabled'] as int? ?? 0) == 1,
        preferredRefreshRate: (map['preferred_refresh_rate'] as num?)?.toDouble() ?? 60.0,
        bgUpdateCheckEnabled: (map['bg_update_check_enabled'] as int? ?? 1) == 1,
        bmiStandard: BmiStandard.fromKey(map['bmi_standard'] as String?),
        bpStandard: BpStandard.fromKey(map['bp_standard'] as String?),
        bloodSugarStandard:
            BloodSugarStandard.fromKey(map['bs_standard'] as String?),
        cholesterolStandard:
            CholesterolStandard.fromKey(map['chol_standard'] as String?),
        uricAcidStandard:
            UricAcidStandard.fromKey(map['uric_standard'] as String?),
        liverStandard: LiverStandard.fromKey(map['liver_standard'] as String?),
        kidneyStandard:
            KidneyStandard.fromKey(map['kidney_standard'] as String?),
      );
}


/// Family profile record used for Multi-Profil Keluarga (v1.2.0).
class FamilyProfile {
  final int? id;
  final String name;
  final Gender gender;
  final String? photoPath;

  const FamilyProfile({
    this.id,
    required this.name,
    required this.gender,
    this.photoPath,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'gender': gender.name,
        'photo_path': photoPath,
      };

  factory FamilyProfile.fromMap(Map<String, dynamic> map) => FamilyProfile(
        id: map['id'] as int?,
        name: (map['name'] as String?)?.trim().isNotEmpty == true
            ? map['name'] as String
            : 'Pengguna',
        gender: Gender.fromString(map['gender'] as String?),
        photoPath: (map['photo_path'] as String?)?.trim().isNotEmpty == true
            ? map['photo_path'] as String
            : null,
      );
}

class ProfileStats {
  final int totalRecords;
  final int activeMedications;
  final DateTime? lastRecordedAt;

  const ProfileStats({
    required this.totalRecords,
    required this.activeMedications,
    this.lastRecordedAt,
  });
}

/// Which member of the family a record / medication belongs to.
class ProfileRef {
  final int id;
  final String name;

  const ProfileRef({required this.id, required this.name});
}

class CardSetting {
  final MetricCardType type;
  final bool visible;
  final int sortOrder;

  const CardSetting({
    required this.type,
    required this.visible,
    required this.sortOrder,
  });

  CardSetting copyWith({bool? visible, int? sortOrder}) => CardSetting(
        type: type,
        visible: visible ?? this.visible,
        sortOrder: sortOrder ?? this.sortOrder,
      );

  Map<String, dynamic> toMap() => {
        'card_key': type.key,
        'visible': visible ? 1 : 0,
        'sort_order': sortOrder,
      };

  static CardSetting? fromMap(Map<String, dynamic> map) {
    final t = MetricCardType.fromKey(map['card_key'] as String? ?? '');
    if (t == null) return null;
    return CardSetting(
      type: t,
      visible: (map['visible'] as int? ?? 1) == 1,
      sortOrder: map['sort_order'] as int? ?? 0,
    );
  }
}

class BmiRecord {
  final int? id;
  final double weightKg;
  final double heightCm;
  final DateTime recordedAt;
  final String? notes;

  const BmiRecord({
    this.id,
    required this.weightKg,
    required this.heightCm,
    required this.recordedAt,
    this.notes,
  });

  double get bmi {
    final hMeter = heightCm / 100.0;
    if (hMeter <= 0) return 0;
    return weightKg / (hMeter * hMeter);
  }

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'weight_kg': weightKg,
        'height_cm': heightCm,
        'recorded_at': recordedAt.millisecondsSinceEpoch,
        'notes': notes,
      };

  factory BmiRecord.fromMap(Map<String, dynamic> map) => BmiRecord(
        id: map['id'] as int?,
        weightKg: (map['weight_kg'] as num).toDouble(),
        heightCm: (map['height_cm'] as num).toDouble(),
        recordedAt: DateTime.fromMillisecondsSinceEpoch(map['recorded_at'] as int),
        notes: map['notes'] as String?,
      );
}

class BloodPressureRecord {
  final int? id;
  final int systolic;
  final int diastolic;
  final int? heartRate; // Detak jantung (bpm)
  final DateTime recordedAt;
  final String? notes;

  const BloodPressureRecord({
    this.id,
    required this.systolic,
    required this.diastolic,
    this.heartRate,
    required this.recordedAt,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'systolic': systolic,
        'diastolic': diastolic,
        'heart_rate': heartRate,
        'recorded_at': recordedAt.millisecondsSinceEpoch,
        'notes': notes,
      };

  factory BloodPressureRecord.fromMap(Map<String, dynamic> map) =>
      BloodPressureRecord(
        id: map['id'] as int?,
        systolic: (map['systolic'] as num).toInt(),
        diastolic: (map['diastolic'] as num).toInt(),
        heartRate: (map['heart_rate'] as num?)?.toInt(),
        recordedAt: DateTime.fromMillisecondsSinceEpoch(map['recorded_at'] as int),
        notes: map['notes'] as String?,
      );
}

class BloodSugarRecord {
  final int? id;
  final double valueMgDl;
  final BloodSugarType type;
  final DateTime recordedAt;
  final String? notes;

  const BloodSugarRecord({
    this.id,
    required this.valueMgDl,
    required this.type,
    required this.recordedAt,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'value_mg_dl': valueMgDl,
        'sugar_type': type.key,
        'recorded_at': recordedAt.millisecondsSinceEpoch,
        'notes': notes,
      };

  factory BloodSugarRecord.fromMap(Map<String, dynamic> map) => BloodSugarRecord(
        id: map['id'] as int?,
        valueMgDl: (map['value_mg_dl'] as num).toDouble(),
        type: BloodSugarType.fromKey(map['sugar_type'] as String? ?? 'sewaktu'),
        recordedAt: DateTime.fromMillisecondsSinceEpoch(map['recorded_at'] as int),
        notes: map['notes'] as String?,
      );
}

class CholesterolRecord {
  final int? id;
  final double totalMgDl;
  final double? ldlMgDl;
  final double? hdlMgDl;
  final double? triglyceridesMgDl;
  final DateTime recordedAt;
  final String? notes;

  const CholesterolRecord({
    this.id,
    required this.totalMgDl,
    this.ldlMgDl,
    this.hdlMgDl,
    this.triglyceridesMgDl,
    required this.recordedAt,
    this.notes,
  });

  bool get hasLipidPanel =>
      ldlMgDl != null || hdlMgDl != null || triglyceridesMgDl != null;

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'total_mg_dl': totalMgDl,
        'ldl_mg_dl': ldlMgDl,
        'hdl_mg_dl': hdlMgDl,
        'triglycerides_mg_dl': triglyceridesMgDl,
        'recorded_at': recordedAt.millisecondsSinceEpoch,
        'notes': notes,
      };

  factory CholesterolRecord.fromMap(Map<String, dynamic> map) =>
      CholesterolRecord(
        id: map['id'] as int?,
        totalMgDl: (map['total_mg_dl'] as num).toDouble(),
        ldlMgDl: (map['ldl_mg_dl'] as num?)?.toDouble(),
        hdlMgDl: (map['hdl_mg_dl'] as num?)?.toDouble(),
        triglyceridesMgDl: (map['triglycerides_mg_dl'] as num?)?.toDouble(),
        recordedAt: DateTime.fromMillisecondsSinceEpoch(map['recorded_at'] as int),
        notes: map['notes'] as String?,
      );
}

class UricAcidRecord {
  final int? id;
  final double valueMgDl;
  final DateTime recordedAt;
  final String? notes;

  const UricAcidRecord({
    this.id,
    required this.valueMgDl,
    required this.recordedAt,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'value_mg_dl': valueMgDl,
        'recorded_at': recordedAt.millisecondsSinceEpoch,
        'notes': notes,
      };

  factory UricAcidRecord.fromMap(Map<String, dynamic> map) => UricAcidRecord(
        id: map['id'] as int?,
        valueMgDl: (map['value_mg_dl'] as num).toDouble(),
        recordedAt: DateTime.fromMillisecondsSinceEpoch(map['recorded_at'] as int),
        notes: map['notes'] as String?,
      );
}

class LiverRecord {
  final int? id;
  final double? sgot; // AST (U/L)
  final double? sgpt; // ALT (U/L)
  final DateTime recordedAt;
  final String? notes;

  const LiverRecord({
    this.id,
    this.sgot,
    this.sgpt,
    required this.recordedAt,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'sgot': sgot,
        'sgpt': sgpt,
        'recorded_at': recordedAt.millisecondsSinceEpoch,
        'notes': notes,
      };

  factory LiverRecord.fromMap(Map<String, dynamic> map) => LiverRecord(
        id: map['id'] as int?,
        sgot: (map['sgot'] as num?)?.toDouble(),
        sgpt: (map['sgpt'] as num?)?.toDouble(),
        recordedAt: DateTime.fromMillisecondsSinceEpoch(map['recorded_at'] as int),
        notes: map['notes'] as String?,
      );
}

class KidneyRecord {
  final int? id;
  final double? ureum; // mg/dL
  final double? creatinine; // mg/dL
  final DateTime recordedAt;
  final String? notes;

  const KidneyRecord({
    this.id,
    this.ureum,
    this.creatinine,
    required this.recordedAt,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'ureum': ureum,
        'creatinine': creatinine,
        'recorded_at': recordedAt.millisecondsSinceEpoch,
        'notes': notes,
      };

  factory KidneyRecord.fromMap(Map<String, dynamic> map) => KidneyRecord(
        id: map['id'] as int?,
        ureum: (map['ureum'] as num?)?.toDouble(),
        creatinine: (map['creatinine'] as num?)?.toDouble(),
        recordedAt: DateTime.fromMillisecondsSinceEpoch(map['recorded_at'] as int),
        notes: map['notes'] as String?,
      );
}

class MedicationSchedule {
  final int? id;
  final int? profileId;
  final String name;
  final String dosage;
  final String form; // Tablet, Kapsul, Sirup, Tetes, Lainnya
  final String rule; // Sebelum Makan, Sesudah Makan, Saat Makan, Bebas
  final List<String> times; // ["07:00", "19:00"]
  final bool active;
  final String? notes;
  final int? stockCount; // Sisa stok (opsional)
  final int dosePerIntake; // Jumlah yang berkurang tiap kali minum (default 1)
  final int lowStockThreshold; // Ingatkan jika stok <= ambang (default 5)
  final DateTime? startDate; // Tanggal mulai jadwal (opsional, untuk durasi terbatas)
  final int? durationDays; // Lama hari (null = rutin terus-menerus, misal 5 = 5 hari)
  final DateTime createdAt;

  const MedicationSchedule({
    this.id,
    this.profileId,
    required this.name,
    required this.dosage,
    required this.form,
    required this.rule,
    required this.times,
    this.active = true,
    this.notes,
    this.stockCount,
    this.dosePerIntake = 1,
    this.lowStockThreshold = 5,
    this.startDate,
    this.durationDays,
    required this.createdAt,
  });

  bool get tracksStock => stockCount != null;
  bool get isOutOfStock => stockCount != null && stockCount! <= 0;
  bool get isLowStock => stockCount != null && stockCount! <= lowStockThreshold;
  bool get isLimitedDuration => durationDays != null && durationDays! > 0;

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime get effectiveStartDate => _dateOnly(startDate ?? createdAt);

  /// Inclusive last day of a limited-duration schedule, or null if ongoing.
  DateTime? get endDate => isLimitedDuration
      ? effectiveStartDate.add(Duration(days: durationDays! - 1))
      : null;

  bool isExpiredOn(DateTime date) {
    final end = endDate;
    if (end == null) return false;
    return _dateOnly(date).isAfter(end);
  }

  bool isActiveOnDate(DateTime date) {
    if (!active) return false;
    final day = _dateOnly(date);
    if (startDate != null && day.isBefore(_dateOnly(startDate!))) {
      return false;
    }
    final end = endDate;
    if (end != null && day.isAfter(end)) {
      return false;
    }
    return true;
  }

  /// Returns a concise progress label like "Hari 2/5", "Mulai 18/12", or
  /// "Selesai (5/5 hr)" for limited-duration courses, or null for ongoing schedules.
  String? dayProgressLabel(DateTime date) {
    if (!isLimitedDuration) return null;
    final day = _dateOnly(date);
    final start = effectiveStartDate;
    final end = endDate!;
    if (day.isBefore(start)) {
      return 'Mulai ${start.day}/${start.month}';
    }
    if (day.isAfter(end)) {
      return 'Selesai ($durationDays/$durationDays hr)';
    }
    final currentDay = day.difference(start).inDays + 1;
    return 'Hari $currentDay/$durationDays';
  }

  MedicationSchedule copyWith({
    int? id,
    String? name,
    String? dosage,
    String? form,
    String? rule,
    List<String>? times,
    bool? active,
    String? notes,
    bool clearNotes = false,
    int? stockCount,
    bool clearStock = false,
    int? dosePerIntake,
    int? lowStockThreshold,
    DateTime? startDate,
    bool clearStartDate = false,
    int? durationDays,
    bool clearDurationDays = false,
    DateTime? createdAt,
  }) =>
      MedicationSchedule(
        id: id ?? this.id,
        profileId: profileId,
        name: name ?? this.name,
        dosage: dosage ?? this.dosage,
        form: form ?? this.form,
        rule: rule ?? this.rule,
        times: times ?? this.times,
        active: active ?? this.active,
        notes: clearNotes ? null : (notes ?? this.notes),
        stockCount: clearStock ? null : (stockCount ?? this.stockCount),
        dosePerIntake: dosePerIntake ?? this.dosePerIntake,
        lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
        startDate: clearStartDate ? null : (startDate ?? this.startDate),
        durationDays: clearDurationDays ? null : (durationDays ?? this.durationDays),
        createdAt: createdAt ?? this.createdAt,
      );

  static String _formatIsoDate(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static DateTime? _parseIsoDate(dynamic raw) {
    if (raw == null) return null;
    if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
    final s = raw.toString().trim();
    if (s.isEmpty) return null;
    final parts = s.split('-');
    if (parts.length == 3) {
      final y = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      final d = int.tryParse(parts[2]);
      if (y != null && m != null && d != null) return DateTime(y, m, d);
    }
    return DateTime.tryParse(s);
  }

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'dosage': dosage,
        'form': form,
        'rule': rule,
        'times_csv': times.join(','),
        'active': active ? 1 : 0,
        'notes': notes,
        'stock_count': stockCount,
        'dose_per_intake': dosePerIntake,
        'low_stock_threshold': lowStockThreshold,
        'start_date': startDate != null ? _formatIsoDate(startDate!) : null,
        'duration_days': durationDays,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory MedicationSchedule.fromMap(Map<String, dynamic> map) {
    final csv = (map['times_csv'] as String? ?? '').trim();
    final parsed = csv.isEmpty
        ? <String>[]
        : csv.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    return MedicationSchedule(
      id: map['id'] as int?,
      profileId: (map['profile_id'] as num?)?.toInt(),
      name: map['name'] as String,
      dosage: map['dosage'] as String,
      form: map['form'] as String? ?? 'Tablet',
      rule: map['rule'] as String? ?? 'Sesudah Makan',
      times: parsed,
      active: (map['active'] as int? ?? 1) == 1,
      notes: map['notes'] as String?,
      stockCount: (map['stock_count'] as num?)?.toInt(),
      dosePerIntake: (map['dose_per_intake'] as num?)?.toInt() ?? 1,
      lowStockThreshold: (map['low_stock_threshold'] as num?)?.toInt() ?? 5,
      startDate: _parseIsoDate(map['start_date']),
      durationDays: (map['duration_days'] as num?)?.toInt(),
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
    );
  }
}

class MedicationLog {
  final int? id;
  final int scheduleId;
  final String medicationName;
  final String scheduledTime; // "07:00"
  final String dateKey; // "2026-11-28"
  final DateTime takenAt;

  const MedicationLog({
    this.id,
    required this.scheduleId,
    required this.medicationName,
    required this.scheduledTime,
    required this.dateKey,
    required this.takenAt,
  });

  MedicationLog copyWith({DateTime? takenAt}) => MedicationLog(
        id: id,
        scheduleId: scheduleId,
        medicationName: medicationName,
        scheduledTime: scheduledTime,
        dateKey: dateKey,
        takenAt: takenAt ?? this.takenAt,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'schedule_id': scheduleId,
        'medication_name': medicationName,
        'scheduled_time': scheduledTime,
        'date_key': dateKey,
        'taken_at': takenAt.millisecondsSinceEpoch,
      };

  factory MedicationLog.fromMap(Map<String, dynamic> map) => MedicationLog(
        id: map['id'] as int?,
        scheduleId: map['schedule_id'] as int,
        medicationName: map['medication_name'] as String,
        scheduledTime: map['scheduled_time'] as String,
        dateKey: map['date_key'] as String,
        takenAt: DateTime.fromMillisecondsSinceEpoch(map['taken_at'] as int),
      );
}

class PrnMedicationLog {
  final int? id;
  final String medicationName;
  final String dosage;
  final String form;
  final String reason;
  final String dateKey;
  final DateTime takenAt;
  final String? notes;

  const PrnMedicationLog({
    this.id,
    required this.medicationName,
    required this.dosage,
    required this.form,
    required this.reason,
    required this.dateKey,
    required this.takenAt,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'medication_name': medicationName,
        'dosage': dosage,
        'form': form,
        'reason': reason,
        'date_key': dateKey,
        'taken_at': takenAt.millisecondsSinceEpoch,
        'notes': notes,
      };

  factory PrnMedicationLog.fromMap(Map<String, dynamic> map) => PrnMedicationLog(
        id: map['id'] as int?,
        medicationName: map['medication_name'] as String,
        dosage: map['dosage'] as String? ?? '',
        form: map['form'] as String? ?? 'Tablet',
        reason: map['reason'] as String? ?? '',
        dateKey: map['date_key'] as String,
        takenAt: DateTime.fromMillisecondsSinceEpoch(map['taken_at'] as int),
        notes: map['notes'] as String?,
      );
}

enum CheckupCategory {
  dokter('dokter', 'Kontrol Dokter'),
  lab('lab', 'Cek Lab Berkala'),
  lainnya('lainnya', 'Lainnya');

  final String key;
  final String label;
  const CheckupCategory(this.key, this.label);

  static CheckupCategory fromKey(String? key) {
    for (final v in values) {
      if (v.key == key) return v;
    }
    return CheckupCategory.dokter;
  }
}

class CheckupReminder {
  final int? id;
  final int? profileId;
  final String title;
  final CheckupCategory category;
  final DateTime nextDate;
  final int intervalMonths;
  final String? location;
  final String? notes;
  final bool active;
  final DateTime createdAt;

  const CheckupReminder({
    this.id,
    this.profileId,
    required this.title,
    required this.category,
    required this.nextDate,
    this.intervalMonths = 0,
    this.location,
    this.notes,
    this.active = true,
    required this.createdAt,
  });

  CheckupReminder copyWith({
    int? id,
    int? profileId,
    String? title,
    CheckupCategory? category,
    DateTime? nextDate,
    int? intervalMonths,
    String? location,
    String? notes,
    bool? active,
    DateTime? createdAt,
  }) =>
      CheckupReminder(
        id: id ?? this.id,
        profileId: profileId ?? this.profileId,
        title: title ?? this.title,
        category: category ?? this.category,
        nextDate: nextDate ?? this.nextDate,
        intervalMonths: intervalMonths ?? this.intervalMonths,
        location: location ?? this.location,
        notes: notes ?? this.notes,
        active: active ?? this.active,
        createdAt: createdAt ?? this.createdAt,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'title': title,
        'category': category.key,
        'next_date': nextDate.millisecondsSinceEpoch,
        'interval_months': intervalMonths,
        'location': location,
        'notes': notes,
        'active': active ? 1 : 0,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory CheckupReminder.fromMap(Map<String, dynamic> map) => CheckupReminder(
        id: map['id'] as int?,
        profileId: (map['profile_id'] as num?)?.toInt(),
        title: map['title'] as String,
        category: CheckupCategory.fromKey(map['category'] as String?),
        nextDate: DateTime.fromMillisecondsSinceEpoch(map['next_date'] as int),
        intervalMonths: (map['interval_months'] as num?)?.toInt() ?? 0,
        location: map['location'] as String?,
        notes: map['notes'] as String?,
        active: (map['active'] as int? ?? 1) == 1,
        createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      );
}

enum BpReminderMode {
  hbpm7d('hbpm_7d', 'Mode HBPM (2x/hari: Pagi & Malam)'),
  weekly3x('weekly_3x', 'Stabil (3x/minggu: Sen, Rab, Jum)'),
  weekly1x('weekly_1x', 'Rutin Ringan (1x/minggu: Minggu)');

  final String key;
  final String label;
  const BpReminderMode(this.key, this.label);

  static BpReminderMode fromKey(String? key) {
    for (final v in values) {
      if (v.key == key) return v;
    }
    return BpReminderMode.hbpm7d;
  }
}

class BpReminderSetting {
  final int profileId;
  final bool enabled;
  final BpReminderMode mode;
  final String morningTime;
  final String eveningTime;
  final DateTime? hbpmStartAt;
  final int hbpmDays;

  const BpReminderSetting({
    this.profileId = 1,
    this.enabled = false,
    this.mode = BpReminderMode.hbpm7d,
    this.morningTime = '07:00',
    this.eveningTime = '20:00',
    this.hbpmStartAt,
    this.hbpmDays = 7,
  });

  BpReminderSetting copyWith({
    int? profileId,
    bool? enabled,
    BpReminderMode? mode,
    String? morningTime,
    String? eveningTime,
    DateTime? hbpmStartAt,
    bool clearHbpmStart = false,
    int? hbpmDays,
  }) =>
      BpReminderSetting(
        profileId: profileId ?? this.profileId,
        enabled: enabled ?? this.enabled,
        mode: mode ?? this.mode,
        morningTime: morningTime ?? this.morningTime,
        eveningTime: eveningTime ?? this.eveningTime,
        hbpmStartAt: clearHbpmStart ? null : (hbpmStartAt ?? this.hbpmStartAt),
        hbpmDays: hbpmDays ?? this.hbpmDays,
      );

  Map<String, dynamic> toMap() => {
        'profile_id': profileId,
        'enabled': enabled ? 1 : 0,
        'mode': mode.key,
        'morning_time': morningTime,
        'evening_time': eveningTime,
        'hbpm_start_at': hbpmStartAt?.millisecondsSinceEpoch,
        'hbpm_days': hbpmDays,
      };

  factory BpReminderSetting.fromMap(Map<String, dynamic> map) =>
      BpReminderSetting(
        profileId: (map['profile_id'] as num?)?.toInt() ?? 1,
        enabled: (map['enabled'] as int? ?? 0) == 1,
        mode: BpReminderMode.fromKey(map['mode'] as String?),
        morningTime: map['morning_time'] as String? ?? '07:00',
        eveningTime: map['evening_time'] as String? ?? '20:00',
        hbpmStartAt: map['hbpm_start_at'] != null
            ? DateTime.fromMillisecondsSinceEpoch(map['hbpm_start_at'] as int)
            : null,
        hbpmDays: (map['hbpm_days'] as num?)?.toInt() ?? 7,
      );
}

enum AttachmentCategory {
  lab('lab', 'Lembar Lab'),
  resep('resep', 'Resep Dokter'),
  lainnya('lainnya', 'Dokumen Lain');

  final String key;
  final String label;
  const AttachmentCategory(this.key, this.label);

  static AttachmentCategory fromKey(String? key) {
    for (final v in values) {
      if (v.key == key) return v;
    }
    return AttachmentCategory.lab;
  }
}

class LabAttachment {
  final int? id;
  final String title;
  final AttachmentCategory category;
  final String filePath;
  final DateTime recordedAt;
  final String? notes;

  const LabAttachment({
    this.id,
    required this.title,
    required this.category,
    required this.filePath,
    required this.recordedAt,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'title': title,
        'category': category.key,
        'file_path': filePath,
        'recorded_at': recordedAt.millisecondsSinceEpoch,
        'notes': notes,
      };

  factory LabAttachment.fromMap(Map<String, dynamic> map) => LabAttachment(
        id: map['id'] as int?,
        title: map['title'] as String,
        category: AttachmentCategory.fromKey(map['category'] as String?),
        filePath: map['file_path'] as String,
        recordedAt: DateTime.fromMillisecondsSinceEpoch(map['recorded_at'] as int),
        notes: map['notes'] as String?,
      );
}

class Hba1cRecord {
  final int? id;
  final double valuePercent;
  final DateTime recordedAt;
  final String? notes;

  const Hba1cRecord({
    this.id,
    required this.valuePercent,
    required this.recordedAt,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'value_percent': valuePercent,
        'recorded_at': recordedAt.millisecondsSinceEpoch,
        'notes': notes,
      };

  factory Hba1cRecord.fromMap(Map<String, dynamic> map) => Hba1cRecord(
        id: map['id'] as int?,
        valuePercent: (map['value_percent'] as num).toDouble(),
        recordedAt: DateTime.fromMillisecondsSinceEpoch(map['recorded_at'] as int),
        notes: map['notes'] as String?,
      );
}

class Spo2TempRecord {
  final int? id;
  final double? spo2Percent;
  final double? tempCelsius;
  final DateTime recordedAt;
  final String? notes;

  const Spo2TempRecord({
    this.id,
    this.spo2Percent,
    this.tempCelsius,
    required this.recordedAt,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'spo2_percent': spo2Percent,
        'temp_celsius': tempCelsius,
        'recorded_at': recordedAt.millisecondsSinceEpoch,
        'notes': notes,
      };

  factory Spo2TempRecord.fromMap(Map<String, dynamic> map) => Spo2TempRecord(
        id: map['id'] as int?,
        spo2Percent: (map['spo2_percent'] as num?)?.toDouble(),
        tempCelsius: (map['temp_celsius'] as num?)?.toDouble(),
        recordedAt: DateTime.fromMillisecondsSinceEpoch(map['recorded_at'] as int),
        notes: map['notes'] as String?,
      );
}

class SleepRecord {
  final int? id;
  final int durationMinutes;
  final int quality; // 1 = Kurang, 2 = Cukup, 3 = Baik, 4 = Sangat Baik
  final String? bedTime;
  final String? wakeTime;
  final DateTime recordedAt;
  final String? notes;

  const SleepRecord({
    this.id,
    required this.durationMinutes,
    this.quality = 3,
    this.bedTime,
    this.wakeTime,
    required this.recordedAt,
    this.notes,
  });

  double get durationHours => durationMinutes / 60.0;

  String get formattedDuration {
    final h = durationMinutes ~/ 60;
    final m = durationMinutes % 60;
    if (m == 0) return '$h jam';
    return '$h jam $m mnt';
  }

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'duration_minutes': durationMinutes,
        'quality': quality,
        'bed_time': bedTime,
        'wake_time': wakeTime,
        'recorded_at': recordedAt.millisecondsSinceEpoch,
        'notes': notes,
      };

  factory SleepRecord.fromMap(Map<String, dynamic> map) => SleepRecord(
        id: map['id'] as int?,
        durationMinutes: (map['duration_minutes'] as num).toInt(),
        quality: (map['quality'] as num?)?.toInt() ?? 3,
        bedTime: map['bed_time'] as String?,
        wakeTime: map['wake_time'] as String?,
        recordedAt: DateTime.fromMillisecondsSinceEpoch(map['recorded_at'] as int),
        notes: map['notes'] as String?,
      );
}

class WaistRecord {
  final int? id;
  final double circumferenceCm;
  final DateTime recordedAt;
  final String? notes;

  const WaistRecord({
    this.id,
    required this.circumferenceCm,
    required this.recordedAt,
    this.notes,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'circumference_cm': circumferenceCm,
        'recorded_at': recordedAt.millisecondsSinceEpoch,
        'notes': notes,
      };

  factory WaistRecord.fromMap(Map<String, dynamic> map) => WaistRecord(
        id: map['id'] as int?,
        circumferenceCm: (map['circumference_cm'] as num).toDouble(),
        recordedAt: DateTime.fromMillisecondsSinceEpoch(map['recorded_at'] as int),
        notes: map['notes'] as String?,
      );
}
