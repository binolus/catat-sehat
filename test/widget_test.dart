import 'dart:convert';
import 'dart:typed_data';
import 'package:catat_sehat/data/backup_service.dart';
import 'package:catat_sehat/data/update_service.dart';
import 'package:catat_sehat/domain/health_classifier.dart';
import 'package:catat_sehat/models/health_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HealthClassifier Kemenkes RI / PERKENI', () {
    test('IMT classification matches Kemenkes RI, WHO Asia-Pasifik & WHO Global', () {
      expect(HealthClassifier.classifyBmi(17.2).label, 'Kurus');
      expect(HealthClassifier.classifyBmi(22.0).label, 'Normal');
      expect(HealthClassifier.classifyBmi(26.1).label, 'Gemuk');
      expect(HealthClassifier.classifyBmi(33.5).label, 'Obesitas');

      // WHO Asia-Pasifik: 24.0 Gemuk, 25.5 Obesitas
      expect(HealthClassifier.classifyBmi(24.0, BmiStandard.whoAsia).label, 'Gemuk');
      expect(HealthClassifier.classifyBmi(25.5, BmiStandard.whoAsia).label, 'Obesitas');

      // WHO Global: 28.0 Gemuk, 30.5 Obesitas
      expect(HealthClassifier.classifyBmi(28.0, BmiStandard.whoGlobal).label, 'Gemuk');
      expect(HealthClassifier.classifyBmi(30.5, BmiStandard.whoGlobal).label, 'Obesitas');
    });

    test('Tekanan darah classification matches Kemenkes/ESC-ESH, ACC/AHA & JNC 7', () {
      expect(HealthClassifier.classifyBloodPressure(85, 55).label, 'Rendah');
      expect(HealthClassifier.classifyBloodPressure(115, 75).label, 'Optimal');
      expect(HealthClassifier.classifyBloodPressure(128, 82).label, 'Normal');
      expect(HealthClassifier.classifyBloodPressure(135, 86).label, 'Normal Berisiko');
      expect(HealthClassifier.classifyBloodPressure(145, 92).label, 'Hipertensi');

      // ACC/AHA 2017: 125/75 Meningkat, 132/82 Hipertensi Tahap 1, 142/92 Tahap 2
      expect(
        HealthClassifier.classifyBloodPressure(125, 75, BpStandard.accAha).label,
        'Meningkat',
      );
      expect(
        HealthClassifier.classifyBloodPressure(132, 82, BpStandard.accAha).label,
        'Hipertensi Tahap 1',
      );
      expect(
        HealthClassifier.classifyBloodPressure(142, 92, BpStandard.accAha).label,
        'Hipertensi Tahap 2',
      );

      // JNC 7: 125/82 Prehipertensi
      expect(
        HealthClassifier.classifyBloodPressure(125, 82, BpStandard.jnc7).label,
        'Prehipertensi',
      );
    });

    test('Detak jantung classification', () {
      expect(HealthClassifier.classifyHeartRate(52).label, 'Nadi Rendah');
      expect(HealthClassifier.classifyHeartRate(74).label, 'Nadi Normal');
      expect(HealthClassifier.classifyHeartRate(112).label, 'Nadi Tinggi');
    });

    test('Gula darah classification across PERKENI/ADA & WHO/IDF', () {
      expect(HealthClassifier.classifyBloodSugar(65, BloodSugarType.sewaktu).label, 'Rendah');
      expect(HealthClassifier.classifyBloodSugar(118, BloodSugarType.sewaktu).label, 'Normal');
      expect(HealthClassifier.classifyBloodSugar(166, BloodSugarType.sewaktu).label, 'Normal Berisiko');
      expect(HealthClassifier.classifyBloodSugar(210, BloodSugarType.sewaktu).label, 'Tinggi');

      // PERKENI / ADA: puasa 105 = Normal Berisiko (IFG 100-125)
      expect(HealthClassifier.classifyBloodSugar(92, BloodSugarType.puasa).label, 'Normal');
      expect(HealthClassifier.classifyBloodSugar(105, BloodSugarType.puasa).label, 'Normal Berisiko');
      expect(HealthClassifier.classifyBloodSugar(130, BloodSugarType.puasa).label, 'Tinggi');

      // WHO / IDF: puasa 105 = Normal (<110), 112 = Normal Berisiko (110-125)
      expect(
        HealthClassifier.classifyBloodSugar(105, BloodSugarType.puasa, BloodSugarStandard.whoIdf).label,
        'Normal',
      );
      expect(
        HealthClassifier.classifyBloodSugar(112, BloodSugarType.puasa, BloodSugarStandard.whoIdf).label,
        'Normal Berisiko',
      );

      expect(HealthClassifier.classifyBloodSugar(135, BloodSugarType.pp2Jam).label, 'Normal');
      expect(HealthClassifier.classifyBloodSugar(165, BloodSugarType.pp2Jam).label, 'Normal Berisiko');
    });

    test('Kolesterol total & profil lipid classification across NCEP ATP III & WHO/ESC', () {
      expect(HealthClassifier.classifyCholesterol(195).label, 'Normal');
      expect(HealthClassifier.classifyCholesterol(215).label, 'Batas Tinggi');
      expect(HealthClassifier.classifyCholesterol(260).label, 'Tinggi');

      // WHO / ESC: 195 = Batas Tinggi (>=190)
      expect(
        HealthClassifier.classifyCholesterol(195, CholesterolStandard.whoEsc).label,
        'Batas Tinggi',
      );

      // LDL: 120 Normal di ATP III (<130), Batas Tinggi di WHO/ESC (>=116)
      expect(HealthClassifier.classifyLdl(90).label, 'Optimal');
      expect(HealthClassifier.classifyLdl(120).label, 'Normal');
      expect(
        HealthClassifier.classifyLdl(120, CholesterolStandard.whoEsc).label,
        'Batas Tinggi',
      );
      expect(HealthClassifier.classifyLdl(165).label, 'Tinggi');

      // HDL respects gender & standard
      expect(HealthClassifier.classifyHdl(46, Gender.male).label, 'Normal');
      expect(HealthClassifier.classifyHdl(46, Gender.female).label, 'Rendah');
      expect(
        HealthClassifier.classifyHdl(46, Gender.female, CholesterolStandard.whoEsc).label,
        'Normal',
      );
      expect(HealthClassifier.classifyHdl(65, Gender.female).label, 'Optimal');

      // Trigliserida
      expect(HealthClassifier.classifyTriglycerides(130).label, 'Normal');
      expect(HealthClassifier.classifyTriglycerides(175).label, 'Batas Tinggi');
      expect(HealthClassifier.classifyTriglycerides(240).label, 'Tinggi');

      // Lipid profile picks worst status across Total/LDL/HDL/TG
      final rec = CholesterolRecord(
        totalMgDl: 185,
        ldlMgDl: 110,
        hdlMgDl: 55,
        triglyceridesMgDl: 220,
        recordedAt: DateTime(2026, 1, 1),
      );
      expect(
        HealthClassifier.classifyLipidProfile(rec, Gender.male).label,
        'Tinggi',
      );
    });

    test('Asam urat classification respects gender & standard', () {
      expect(HealthClassifier.classifyUricAcid(6.5, Gender.male).label, 'Normal');
      expect(HealthClassifier.classifyUricAcid(6.5, Gender.female).label, 'Tinggi');
      expect(HealthClassifier.classifyUricAcid(5.5, Gender.female).label, 'Normal');
      expect(HealthClassifier.classifyUricAcid(2.0, Gender.female).label, 'Rendah');

      // Kemenkes / WHO POCT: wanita 2.5 = Rendah (<2.6)
      expect(
        HealthClassifier.classifyUricAcid(2.5, Gender.female, UricAcidStandard.kemenkesWho).label,
        'Rendah',
      );
      // IRA / ACR batas jenuh: wanita 6.5 = Normal (<=6.8)
      expect(
        HealthClassifier.classifyUricAcid(6.5, Gender.female, UricAcidStandard.iraAcr).label,
        'Normal',
      );
    });

    test('SGOT & SGPT classification respects gender, standard & picks worst status', () {
      // Default: IFCC tanpa P-5-P (DiaSys / CDC NHANES)
      expect(HealthClassifier.classifyLiver(35, 38, Gender.male).label, 'Normal');
      expect(HealthClassifier.classifyLiver(35, 38, Gender.female).label, 'Meningkat Ringan');
      expect(HealthClassifier.classifyLiver(25, 95, Gender.male).label, 'Tinggi');
      expect(HealthClassifier.classifyLiver(null, 30, Gender.female).label, 'Normal');

      // Kemenkes RI 2011 (umum <= 35 U/L)
      expect(
        HealthClassifier.classifyLiver(34, 34, Gender.female, LiverStandard.kemenkes2011).label,
        'Normal',
      );
      expect(
        HealthClassifier.classifyLiver(36, 30, Gender.male, LiverStandard.kemenkes2011).label,
        'Meningkat Ringan',
      );

      // Roche Cobas tanpa P-5-P (wanita SGOT <=32, SGPT <=33)
      expect(
        HealthClassifier.classifyLiver(32, 33, Gender.female, LiverStandard.rocheNoP5p).label,
        'Normal',
      );

      // IFCC dengan P-5-P (pria SGOT <=50, SGPT <=45)
      expect(
        HealthClassifier.classifyLiver(48, 44, Gender.male, LiverStandard.ifccP5p).label,
        'Normal',
      );
    });

    test('Ureum & Kreatinin classification respects gender, standard & picks worst status', () {
      // Default: Kemenkes RI 2011 / Lab RS Umum (Jaffe)
      expect(HealthClassifier.classifyKidney(30, 1.2, Gender.male).label, 'Normal');
      expect(HealthClassifier.classifyKidney(30, 1.2, Gender.female).label, 'Meningkat Ringan');
      expect(HealthClassifier.classifyKidney(80, 1.0, Gender.male).label, 'Tinggi');
      expect(HealthClassifier.classifyKidney(8, null, Gender.male).label, 'Rendah');

      // Roche Cobas Enzimatik (pria <=1.17, wanita <=0.95)
      expect(
        HealthClassifier.classifyKidney(30, 1.2, Gender.male, KidneyStandard.rocheEnzymatic).label,
        'Meningkat Ringan',
      );
      expect(
        HealthClassifier.classifyKidney(30, 0.92, Gender.female, KidneyStandard.rocheEnzymatic).label,
        'Normal',
      );

      // Roche Cobas Jaffe Gen.2 (wanita <=0.90)
      expect(
        HealthClassifier.classifyKidney(30, 0.92, Gender.female, KidneyStandard.rocheJaffe).label,
        'Meningkat Ringan',
      );
    });
  });

  group('CatatSehatBackupCodec (.catatsehat)', () {
    final samplePayload = {
      'app': 'Catat Sehat',
      'schema_version': 7,
      'bmi_records': [
        {'id': 1, 'height_cm': 170.0, 'weight_kg': 65.0, 'recorded_at': 1700000000000},
      ],
    };

    test('roundtrips unencrypted compressed .catatsehat payload', () async {
      final bytes = await CatatSehatBackupCodec.encode(samplePayload);
      expect(CatatSehatBackupCodec.isEncrypted(bytes), isFalse);
      final decoded = await CatatSehatBackupCodec.decode(bytes);
      expect(decoded['app'], 'Catat Sehat');
      expect((decoded['bmi_records'] as List).length, 1);
    });

    test('roundtrips AES-256-GCM encrypted .catatsehat payload and rejects wrong password', () async {
      final bytes = await CatatSehatBackupCodec.encode(
        samplePayload,
        password: 'rahasia123',
      );
      expect(CatatSehatBackupCodec.isEncrypted(bytes), isTrue);

      final decoded = await CatatSehatBackupCodec.decode(
        bytes,
        password: 'rahasia123',
      );
      expect(decoded['app'], 'Catat Sehat');

      await expectLater(
        CatatSehatBackupCodec.decode(bytes, password: 'salah'),
        throwsA(isA<BackupException>()),
      );
    });

    test('supports legacy plain JSON backup and rejects garbage bytes', () async {
      final jsonBytes = Uint8List.fromList(utf8.encode(jsonEncode(samplePayload)));
      expect(CatatSehatBackupCodec.isEncrypted(jsonBytes), isFalse);
      final decoded = await CatatSehatBackupCodec.decode(jsonBytes);
      expect(decoded['app'], 'Catat Sehat');

      await expectLater(
        CatatSehatBackupCodec.decode(Uint8List.fromList([1, 2, 3, 4, 5])),
        throwsA(isA<BackupException>()),
      );
    });
  });

  group('UpdateService semver compare', () {
    test('detects newer, equal, and older release tags accurately', () {
      expect(UpdateService.compareVersions('1.0.0', 'v1.0.1'), greaterThan(0));
      expect(UpdateService.compareVersions('1.0.0', '1.1.0'), greaterThan(0));
      expect(UpdateService.compareVersions('1.9.9', 'v2.0.0'), greaterThan(0));
      expect(UpdateService.compareVersions('1.0.0+1', 'v1.0.0'), equals(0));
      expect(UpdateService.compareVersions('1.2.0', 'v1.1.9'), lessThan(0));
    });
  });
}
