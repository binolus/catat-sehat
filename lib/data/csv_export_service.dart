import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import '../models/health_models.dart';
import 'database_helper.dart';

class CsvExportService {
  static String _escape(Object? value) {
    final s = (value ?? '').toString();
    if (s.contains(',') || s.contains('"') || s.contains('\n') || s.contains('\r')) {
      return '"${s.replaceAll('"', '""')}"';
    }
    return s;
  }

  static String _row(List<Object?> cols) => cols.map(_escape).join(',');

  static Future<String> buildCsvString({int? profileId}) async {
    final db = DatabaseHelper.instance;
    final profile = await db.getProfile();
    final res = await Future.wait([
      db.getBmiRecords(profileId: profileId),
      db.getBloodPressureRecords(profileId: profileId),
      db.getBloodSugarRecords(profileId: profileId),
      db.getCholesterolRecords(profileId: profileId),
      db.getUricAcidRecords(profileId: profileId),
      db.getLiverRecords(profileId: profileId),
      db.getKidneyRecords(profileId: profileId),
      db.getHba1cRecords(profileId: profileId),
      db.getSpo2TempRecords(profileId: profileId),
      db.getSleepRecords(profileId: profileId),
      db.getWaistRecords(profileId: profileId),
      db.getMedicationLogs(profileId: profileId),
      db.getPrnMedicationLogs(profileId: profileId),
    ]);

    final df = DateFormat('yyyy-MM-dd HH:mm');
    final buf = StringBuffer();
    buf.writeln(_row(['Profil', 'Kategori', 'Waktu', 'Nilai Utama', 'Nilai Sekunder', 'Satuan', 'Catatan']));

    for (final r in res[0] as List<BmiRecord>) {
      buf.writeln(_row([profile.name, 'IMT', df.format(r.recordedAt), r.bmi.toStringAsFixed(1), 'BB ${r.weightKg} kg / TB ${r.heightCm} cm', 'kg/m2', r.notes]));
    }
    for (final r in res[1] as List<BloodPressureRecord>) {
      buf.writeln(_row([profile.name, 'Tekanan Darah', df.format(r.recordedAt), '${r.systolic}/${r.diastolic}', r.heartRate != null ? 'Nadi ${r.heartRate} bpm' : '', 'mmHg', r.notes]));
    }
    for (final r in res[2] as List<BloodSugarRecord>) {
      buf.writeln(_row([profile.name, 'Gula Darah (${r.type.label})', df.format(r.recordedAt), r.valueMgDl.toStringAsFixed(0), '', 'mg/dL', r.notes]));
    }
    for (final r in res[3] as List<CholesterolRecord>) {
      final extra = [
        if (r.ldlMgDl != null) 'LDL ${r.ldlMgDl!.toStringAsFixed(0)}',
        if (r.hdlMgDl != null) 'HDL ${r.hdlMgDl!.toStringAsFixed(0)}',
        if (r.triglyceridesMgDl != null) 'TG ${r.triglyceridesMgDl!.toStringAsFixed(0)}',
      ].join(' / ');
      buf.writeln(_row([profile.name, 'Kolesterol Total', df.format(r.recordedAt), r.totalMgDl.toStringAsFixed(0), extra, 'mg/dL', r.notes]));
    }
    for (final r in res[4] as List<UricAcidRecord>) {
      buf.writeln(_row([profile.name, 'Asam Urat', df.format(r.recordedAt), r.valueMgDl.toStringAsFixed(1), '', 'mg/dL', r.notes]));
    }
    for (final r in res[5] as List<LiverRecord>) {
      buf.writeln(_row([profile.name, 'Fungsi Hati', df.format(r.recordedAt), 'SGOT ${r.sgot ?? "-"}', 'SGPT ${r.sgpt ?? "-"}', 'U/L', r.notes]));
    }
    for (final r in res[6] as List<KidneyRecord>) {
      buf.writeln(_row([profile.name, 'Fungsi Ginjal', df.format(r.recordedAt), 'Ureum ${r.ureum ?? "-"}', 'Kreatinin ${r.creatinine ?? "-"}', 'mg/dL', r.notes]));
    }
    for (final r in res[7] as List<Hba1cRecord>) {
      buf.writeln(_row([profile.name, 'HbA1c', df.format(r.recordedAt), r.valuePercent.toStringAsFixed(1), '', '%', r.notes]));
    }
    for (final r in res[8] as List<Spo2TempRecord>) {
      buf.writeln(_row([profile.name, 'SpO2 & Suhu', df.format(r.recordedAt), r.spo2Percent != null ? '${r.spo2Percent!.toStringAsFixed(0)}%' : '', r.tempCelsius != null ? '${r.tempCelsius!.toStringAsFixed(1)} C' : '', '% / C', r.notes]));
    }
    for (final r in res[9] as List<SleepRecord>) {
      buf.writeln(_row([profile.name, 'Durasi Tidur', df.format(r.recordedAt), r.durationHours.toStringAsFixed(1), 'Kualitas ${r.quality}/4', 'jam', r.notes]));
    }
    for (final r in res[10] as List<WaistRecord>) {
      buf.writeln(_row([profile.name, 'Lingkar Perut', df.format(r.recordedAt), r.circumferenceCm.toStringAsFixed(1), '', 'cm', r.notes]));
    }
    for (final l in res[11] as List<MedicationLog>) {
      buf.writeln(_row([profile.name, 'Obat Rutin', df.format(l.takenAt), l.medicationName, 'Jadwal ${l.scheduledTime}', '', '']));
    }
    for (final p in res[12] as List<PrnMedicationLog>) {
      buf.writeln(_row([profile.name, 'Obat Insidental', df.format(p.takenAt), '${p.medicationName} (${p.dosage})', p.reason, p.form, p.notes]));
    }

    return buf.toString();
  }

  static Future<Uri?> exportCsvViaSaf({int? profileId}) async {
    final csv = await buildCsvString(profileId: profileId);
    // Prefix UTF-8 BOM so Excel opens Indonesian characters cleanly.
    final bytes = Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode(csv)]);
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    return FilePicker.saveFile(
      dialogTitle: 'Simpan Ekspor CSV Catat Sehat',
      fileName: 'catat_sehat_$stamp.csv',
      bytes: bytes,
      mimeType: 'text/csv',
    );
  }
}
