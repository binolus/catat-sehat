import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../domain/health_classifier.dart';
import 'database_helper.dart';

class PdfReportService {
  static Future<Uint8List> buildSummaryPdf({int? lastDays}) async {
    final db = DatabaseHelper.instance;
    final profile = await db.getProfile();
    final cutoff = lastDays != null
        ? DateTime.now().subtract(Duration(days: lastDays))
        : null;

    bool inRange(DateTime dt) => cutoff == null || !dt.isBefore(cutoff);

    final bmi = (await db.getBmiRecords()).where((r) => inRange(r.recordedAt)).toList();
    final bp = (await db.getBloodPressureRecords())
        .where((r) => inRange(r.recordedAt))
        .toList();
    final bs = (await db.getBloodSugarRecords())
        .where((r) => inRange(r.recordedAt))
        .toList();
    final chol = (await db.getCholesterolRecords())
        .where((r) => inRange(r.recordedAt))
        .toList();
    final uric = (await db.getUricAcidRecords())
        .where((r) => inRange(r.recordedAt))
        .toList();
    final liver = (await db.getLiverRecords())
        .where((r) => inRange(r.recordedAt))
        .toList();
    final kidney = (await db.getKidneyRecords())
        .where((r) => inRange(r.recordedAt))
        .toList();
    final meds = (await db.getMedicationSchedules()).where((m) => m.active).toList();

    final doc = pw.Document(
      title: 'Ringkasan Catatan Kesehatan - Catat Sehat',
      author: profile.name,
    );

    final dateFmt = DateFormat('d MMM yyyy HH:mm');
    final shortFmt = DateFormat('d MMM yyyy');
    final periodLabel =
        lastDays == null ? 'Seluruh Riwayat' : '$lastDays Hari Terakhir';

    final summaryRows = <List<String>>[
      [
        'IMT (Tinggi/Berat)',
        bmi.isEmpty
            ? '-'
            : '${bmi.first.bmi.toStringAsFixed(1)} kg/m2 (${bmi.first.weightKg.toStringAsFixed(1)} kg / ${bmi.first.heightCm.toStringAsFixed(0)} cm)',
        bmi.isEmpty
            ? '-'
            : HealthClassifier.classifyBmi(bmi.first.bmi, profile.bmiStandard).label,
        bmi.isEmpty ? '-' : shortFmt.format(bmi.first.recordedAt),
      ],
      [
        'Tekanan Darah',
        bp.isEmpty
            ? '-'
            : '${bp.first.systolic}/${bp.first.diastolic} mmHg${bp.first.heartRate != null ? ' (${bp.first.heartRate} bpm)' : ''}',
        bp.isEmpty
            ? '-'
            : HealthClassifier.classifyBloodPressure(
                bp.first.systolic,
                bp.first.diastolic,
                profile.bpStandard,
              ).label,
        bp.isEmpty ? '-' : shortFmt.format(bp.first.recordedAt),
      ],
      [
        'Gula Darah',
        bs.isEmpty
            ? '-'
            : '${bs.first.valueMgDl.round()} mg/dL (${bs.first.type.label})',
        bs.isEmpty
            ? '-'
            : HealthClassifier.classifyBloodSugar(
                bs.first.valueMgDl,
                bs.first.type,
                profile.bloodSugarStandard,
              ).label,
        bs.isEmpty ? '-' : shortFmt.format(bs.first.recordedAt),
      ],
      [
        'Kolesterol & Lipid',
        chol.isEmpty
            ? '-'
            : 'Total ${chol.first.totalMgDl.round()}${chol.first.ldlMgDl != null ? ' | LDL ${chol.first.ldlMgDl!.round()}' : ''}${chol.first.hdlMgDl != null ? ' | HDL ${chol.first.hdlMgDl!.round()}' : ''}${chol.first.triglyceridesMgDl != null ? ' | TG ${chol.first.triglyceridesMgDl!.round()}' : ''} mg/dL',
        chol.isEmpty
            ? '-'
            : HealthClassifier.classifyLipidProfile(
                chol.first,
                profile.gender,
                profile.cholesterolStandard,
              ).label,
        chol.isEmpty ? '-' : shortFmt.format(chol.first.recordedAt),
      ],
      [
        'Asam Urat',
        uric.isEmpty ? '-' : '${uric.first.valueMgDl.toStringAsFixed(1)} mg/dL',
        uric.isEmpty
            ? '-'
            : HealthClassifier.classifyUricAcid(
                uric.first.valueMgDl,
                profile.gender,
                profile.uricAcidStandard,
              ).label,
        uric.isEmpty ? '-' : shortFmt.format(uric.first.recordedAt),
      ],
      [
        'SGOT / SGPT',
        liver.isEmpty
            ? '-'
            : 'SGOT ${liver.first.sgot != null ? '${liver.first.sgot!.round()}' : '-'} | SGPT ${liver.first.sgpt != null ? '${liver.first.sgpt!.round()}' : '-'} U/L',
        liver.isEmpty
            ? '-'
            : HealthClassifier.classifyLiver(
                liver.first.sgot,
                liver.first.sgpt,
                profile.gender,
                profile.liverStandard,
              ).label,
        liver.isEmpty ? '-' : shortFmt.format(liver.first.recordedAt),
      ],
      [
        'Ureum / Kreatinin',
        kidney.isEmpty
            ? '-'
            : 'Ureum ${kidney.first.ureum != null ? '${kidney.first.ureum!.round()}' : '-'} | Cr ${kidney.first.creatinine != null ? kidney.first.creatinine!.toStringAsFixed(2) : '-'} mg/dL',
        kidney.isEmpty
            ? '-'
            : HealthClassifier.classifyKidney(
                kidney.first.ureum,
                kidney.first.creatinine,
                profile.gender,
                profile.kidneyStandard,
              ).label,
        kidney.isEmpty ? '-' : shortFmt.format(kidney.first.recordedAt),
      ],
    ];

    pw.Widget sectionTitle(String title) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
          child: pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: PdfColor.fromInt(0xFF1565C0),
            ),
          ),
        );

    pw.Widget simpleTable(List<String> headers, List<List<String>> rows) {
      return pw.TableHelper.fromTextArray(
        headers: headers,
        data: rows,
        headerStyle: pw.TextStyle(
          fontSize: 9,
          fontWeight: pw.FontWeight.bold,
          color: PdfColors.white,
        ),
        headerDecoration: const pw.BoxDecoration(
          color: PdfColor.fromInt(0xFF1565C0),
        ),
        cellStyle: const pw.TextStyle(fontSize: 8.8),
        cellPadding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
        oddRowDecoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFFF6F9FD)),
      );
    }

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        footer: (ctx) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 10),
          child: pw.Text(
            'Catat Sehat (Offline) • Pencatatan mandiri, bukan diagnosis medis • Hal ${ctx.pageNumber}/${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ),
        build: (ctx) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'RINGKASAN CATATAN KESEHATAN',
                    style: pw.TextStyle(
                      fontSize: 15,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColor.fromInt(0xFF1565C0),
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'Nama: ${profile.name}  •  Jenis Kelamin: ${profile.gender.label}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Periode: $periodLabel',
                    style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
                  ),
                  pw.Text(
                    'Dicetak: ${dateFmt.format(DateTime.now())}',
                    style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
                  ),
                ],
              ),
            ],
          ),
          pw.Divider(color: PdfColor.fromInt(0xFF1565C0), thickness: 1),
          sectionTitle('1. Ringkasan Nilai Terakhir'),
          simpleTable(
            ['Parameter', 'Nilai Terakhir', 'Status', 'Tanggal'],
            summaryRows,
          ),
          if (meds.isNotEmpty) ...[
            sectionTitle('2. Jadwal Obat Aktif'),
            simpleTable(
              ['Nama Obat', 'Dosis', 'Jam Minum', 'Catatan'],
              meds
                  .map((m) => [
                        m.name,
                        m.dosage,
                        m.times.join(', '),
                        m.notes ?? '-',
                      ])
                  .toList(),
            ),
          ],
          if (bp.isNotEmpty) ...[
            sectionTitle('Riwayat Tekanan Darah (${profile.bpStandard.label})'),
            simpleTable(
              ['Tanggal', 'Sistolik/Diastolik', 'Nadi', 'Status', 'Catatan'],
              bp
                  .take(15)
                  .map((r) => [
                        dateFmt.format(r.recordedAt),
                        '${r.systolic}/${r.diastolic} mmHg',
                        r.heartRate != null ? '${r.heartRate} bpm' : '-',
                        HealthClassifier.classifyBloodPressure(
                          r.systolic,
                          r.diastolic,
                          profile.bpStandard,
                        ).label,
                        r.notes ?? '-',
                      ])
                  .toList(),
            ),
          ],
          if (bs.isNotEmpty) ...[
            sectionTitle('Riwayat Gula Darah (${profile.bloodSugarStandard.label})'),
            simpleTable(
              ['Tanggal', 'Jenis', 'Nilai', 'Status', 'Catatan'],
              bs
                  .take(15)
                  .map((r) => [
                        dateFmt.format(r.recordedAt),
                        r.type.label,
                        '${r.valueMgDl.round()} mg/dL',
                        HealthClassifier.classifyBloodSugar(
                          r.valueMgDl,
                          r.type,
                          profile.bloodSugarStandard,
                        ).label,
                        r.notes ?? '-',
                      ])
                  .toList(),
            ),
          ],
          if (chol.isNotEmpty) ...[
            sectionTitle('Riwayat Kolesterol & Profil Lipid (${profile.cholesterolStandard.label})'),
            simpleTable(
              ['Tanggal', 'Total', 'LDL', 'HDL', 'Trigliserida', 'Status'],
              chol
                  .take(12)
                  .map((r) => [
                        shortFmt.format(r.recordedAt),
                        '${r.totalMgDl.round()}',
                        r.ldlMgDl != null ? '${r.ldlMgDl!.round()}' : '-',
                        r.hdlMgDl != null ? '${r.hdlMgDl!.round()}' : '-',
                        r.triglyceridesMgDl != null
                            ? '${r.triglyceridesMgDl!.round()}'
                            : '-',
                        HealthClassifier.classifyLipidProfile(
                          r,
                          profile.gender,
                          profile.cholesterolStandard,
                        ).label,
                      ])
                  .toList(),
            ),
          ],
          if (uric.isNotEmpty || liver.isNotEmpty || kidney.isNotEmpty) ...[
            sectionTitle('Riwayat Lab Lainnya (Asam Urat, Hati & Ginjal)'),
            simpleTable(
              ['Tanggal', 'Pemeriksaan', 'Hasil', 'Status'],
              [
                ...uric.take(8).map((r) => [
                      shortFmt.format(r.recordedAt),
                      'Asam Urat',
                      '${r.valueMgDl.toStringAsFixed(1)} mg/dL',
                      HealthClassifier.classifyUricAcid(
                        r.valueMgDl,
                        profile.gender,
                        profile.uricAcidStandard,
                      ).label,
                    ]),
                ...liver.take(8).map((r) => [
                      shortFmt.format(r.recordedAt),
                      'SGOT / SGPT',
                      '${r.sgot != null ? '${r.sgot!.round()}' : '-'} / ${r.sgpt != null ? '${r.sgpt!.round()}' : '-'} U/L',
                      HealthClassifier.classifyLiver(
                        r.sgot,
                        r.sgpt,
                        profile.gender,
                        profile.liverStandard,
                      ).label,
                    ]),
                ...kidney.take(8).map((r) => [
                      shortFmt.format(r.recordedAt),
                      'Ureum / Kreatinin',
                      '${r.ureum != null ? '${r.ureum!.round()}' : '-'} / ${r.creatinine != null ? r.creatinine!.toStringAsFixed(2) : '-'} mg/dL',
                      HealthClassifier.classifyKidney(
                        r.ureum,
                        r.creatinine,
                        profile.gender,
                        profile.kidneyStandard,
                      ).label,
                    ]),
              ],
            ),
          ],
        ],
      ),
    );

    return doc.save();
  }

  static Future<Uri?> exportPdfViaSaf({int? lastDays}) async {
    final bytes = await buildSummaryPdf(lastDays: lastDays);
    final stamp = DateFormat('yyyyMMdd').format(DateTime.now());
    final fileName = 'ringkasan_catat_sehat_$stamp.pdf';

    return FilePicker.saveFile(
      dialogTitle: 'Simpan Ringkasan PDF untuk Dokter',
      fileName: fileName,
      bytes: bytes,
      mimeType: 'application/pdf',
    );
  }
}
