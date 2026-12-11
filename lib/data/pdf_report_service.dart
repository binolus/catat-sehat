import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../domain/health_classifier.dart';
import '../domain/trend_analyzer.dart';
import 'database_helper.dart';

class _PdfCellSpec {
  final String text;
  final String? subtext;
  final HealthStatusResult? statusBadge;
  final pw.Alignment alignment;

  const _PdfCellSpec.text(
    this.text, {
    this.subtext,
    this.alignment = pw.Alignment.centerLeft,
  }) : statusBadge = null;

  const _PdfCellSpec.badge(
    HealthStatusResult status,
  )   : text = '',
        subtext = null,
        statusBadge = status,
        alignment = pw.Alignment.center;
}

class PdfReportService {
  static const PdfColor _primary = PdfColor.fromInt(0xFF1565C0);
  static const PdfColor _textDark = PdfColor.fromInt(0xFF1A2433);
  static const PdfColor _textMuted = PdfColor.fromInt(0xFF5F6D7E);
  static const PdfColor _oddRowBg = PdfColor.fromInt(0xFFF6F9FD);
  static const PdfColor _borderColor = PdfColor.fromInt(0xFFD8E2EE);

  static PdfColor _toPdfColor(Color c) => PdfColor.fromInt(c.toARGB32());

  static pw.ThemeData? _cachedTheme;

  static Future<pw.ThemeData> _loadUnicodeTheme() async {
    if (_cachedTheme != null) return _cachedTheme!;
    try {
      final regData = await rootBundle.load('assets/fonts/Roboto-Regular.ttf');
      final boldData = await rootBundle.load('assets/fonts/Roboto-Bold.ttf');
      final regular = pw.Font.ttf(regData);
      final bold = pw.Font.ttf(boldData);
      _cachedTheme = pw.ThemeData.withFont(
        base: regular,
        bold: bold,
        italic: regular,
        boldItalic: bold,
      );
      return _cachedTheme!;
    } catch (_) {
      return pw.ThemeData.base();
    }
  }

  static String _shortReason(HealthStatusResult status) {
    final s = status.summary.trim();
    final idx = s.indexOf('. ');
    if (idx > 0 && idx < 95) {
      return s.substring(0, idx);
    }
    return s;
  }

  static _PdfCellSpec _reasonCell(HealthStatusResult status, String? notes) {
    final reason = _shortReason(status);
    final trimmedNote = notes?.trim() ?? '';
    return _PdfCellSpec.text(
      reason,
      subtext: trimmedNote.isNotEmpty ? 'Catatan: $trimmedNote' : null,
    );
  }

  static pw.Widget _buildStatusBadge(HealthStatusResult status) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
      decoration: pw.BoxDecoration(
        color: _toPdfColor(status.bgColor),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
        border: pw.Border.all(
          color: _toPdfColor(status.color),
          width: 0.45,
        ),
      ),
      child: pw.Text(
        status.label,
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: 7.8,
          fontWeight: pw.FontWeight.bold,
          color: _toPdfColor(status.color),
        ),
      ),
    );
  }

  static pw.Widget _buildStyledTable({
    required List<String> headers,
    required List<List<_PdfCellSpec>> rows,
    Map<int, pw.TableColumnWidth>? columnWidths,
  }) {
    return pw.Table(
      columnWidths: columnWidths,
      border: pw.TableBorder.all(color: _borderColor, width: 0.5),
      defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
      children: [
        pw.TableRow(
          repeat: true,
          decoration: const pw.BoxDecoration(color: _primary),
          children: headers
              .map(
                (h) => pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 5,
                  ),
                  child: pw.Text(
                    h,
                    style: pw.TextStyle(
                      fontSize: 8.5,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        for (var i = 0; i < rows.length; i++)
          pw.TableRow(
            decoration: i.isOdd ? const pw.BoxDecoration(color: _oddRowBg) : null,
            children: rows[i].map((cell) {
              if (cell.statusBadge != null) {
                return pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 4,
                  ),
                  child: pw.Align(
                    alignment: cell.alignment,
                    child: _buildStatusBadge(cell.statusBadge!),
                  ),
                );
              }
              return pw.Padding(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 4.5,
                ),
                child: pw.Align(
                  alignment: cell.alignment,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    mainAxisSize: pw.MainAxisSize.min,
                    children: [
                      pw.Text(
                        cell.text,
                        style: const pw.TextStyle(
                          fontSize: 8.3,
                          color: _textDark,
                        ),
                      ),
                      if (cell.subtext != null && cell.subtext!.isNotEmpty)
                        pw.Padding(
                          padding: const pw.EdgeInsets.only(top: 1.5),
                          child: pw.Text(
                            cell.subtext!,
                            style: const pw.TextStyle(
                              fontSize: 7.4,
                              color: _textMuted,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  static ({DateTime? start, DateTime? end}) normalizeDateBounds({
    DateTime? startDate,
    DateTime? endDate,
  }) {
    DateTime? s = startDate != null
        ? DateTime(startDate.year, startDate.month, startDate.day)
        : null;
    DateTime? e = endDate != null
        ? DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59, 999)
        : null;
    if (s != null && e != null && s.isAfter(e)) {
      final origStart = startDate!;
      final origEnd = endDate!;
      s = DateTime(origEnd.year, origEnd.month, origEnd.day);
      e = DateTime(origStart.year, origStart.month, origStart.day, 23, 59, 59, 999);
    }
    return (start: s, end: e);
  }

  static String buildPeriodLabel({
    int? lastDays,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    final shortFmt = DateFormat('d MMM yyyy');
    if (startDate != null || endDate != null) {
      final bounds = normalizeDateBounds(startDate: startDate, endDate: endDate);
      final s = bounds.start;
      final e = bounds.end;
      if (s != null && e != null) {
        final sameDay = s.year == e.year && s.month == e.month && s.day == e.day;
        return sameDay
            ? shortFmt.format(s)
            : '${shortFmt.format(s)} - ${shortFmt.format(e)}';
      }
      if (s != null) return 'Mulai ${shortFmt.format(s)}';
      return 'Sampai ${shortFmt.format(e!)}';
    }
    return lastDays == null ? 'Seluruh Riwayat' : '$lastDays Hari Terakhir';
  }

  static String buildFileName({
    int? lastDays,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? now,
  }) {
    final stampFmt = DateFormat('yyyyMMdd');
    if (startDate != null || endDate != null) {
      final bounds = normalizeDateBounds(startDate: startDate, endDate: endDate);
      final s = bounds.start;
      final e = bounds.end;
      if (s != null && e != null) {
        final sStr = stampFmt.format(s);
        final eStr = stampFmt.format(e);
        return sStr == eStr
            ? 'ringkasan_catat_sehat_$sStr.pdf'
            : 'ringkasan_catat_sehat_${sStr}_$eStr.pdf';
      }
      final only = stampFmt.format(s ?? e!);
      return 'ringkasan_catat_sehat_$only.pdf';
    }
    final stamp = stampFmt.format(now ?? DateTime.now());
    return 'ringkasan_catat_sehat_$stamp.pdf';
  }

  static Future<Uint8List> buildSummaryPdf({
    int? lastDays,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final db = DatabaseHelper.instance;
    final profile = await db.getProfile();
    final activeProfileId = profile.id;
    final isCustomRange = startDate != null || endDate != null;
    final bounds = isCustomRange
        ? normalizeDateBounds(startDate: startDate, endDate: endDate)
        : (start: null, end: null);
    final cutoff = !isCustomRange && lastDays != null
        ? DateTime.now().subtract(Duration(days: lastDays))
        : null;

    bool inRange(DateTime dt) {
      if (isCustomRange) {
        if (bounds.start != null && dt.isBefore(bounds.start!)) return false;
        if (bounds.end != null && dt.isAfter(bounds.end!)) return false;
        return true;
      }
      return cutoff == null || !dt.isBefore(cutoff);
    }

    final bmi = (await db.getBmiRecords(profileId: activeProfileId))
        .where((r) => inRange(r.recordedAt))
        .toList();
    final bp = (await db.getBloodPressureRecords(profileId: activeProfileId))
        .where((r) => inRange(r.recordedAt))
        .toList();
    final bs = (await db.getBloodSugarRecords(profileId: activeProfileId))
        .where((r) => inRange(r.recordedAt))
        .toList();
    final chol = (await db.getCholesterolRecords(profileId: activeProfileId))
        .where((r) => inRange(r.recordedAt))
        .toList();
    final uric = (await db.getUricAcidRecords(profileId: activeProfileId))
        .where((r) => inRange(r.recordedAt))
        .toList();
    final liver = (await db.getLiverRecords(profileId: activeProfileId))
        .where((r) => inRange(r.recordedAt))
        .toList();
    final kidney = (await db.getKidneyRecords(profileId: activeProfileId))
        .where((r) => inRange(r.recordedAt))
        .toList();
    final meds = (await db.getMedicationSchedules(profileId: activeProfileId))
        .where((m) => m.active)
        .toList();
    final medLogs = (await db.getMedicationLogs(profileId: activeProfileId))
        .where((l) => inRange(l.takenAt))
        .toList();
    final prnLogs = (await db.getPrnMedicationLogs(profileId: activeProfileId))
        .where((l) => inRange(l.takenAt))
        .toList();
    final hba1c = (await db.getHba1cRecords(profileId: activeProfileId))
        .where((r) => inRange(r.recordedAt))
        .toList();
    final spo2Temp = (await db.getSpo2TempRecords(profileId: activeProfileId))
        .where((r) => inRange(r.recordedAt))
        .toList();
    final sleep = (await db.getSleepRecords(profileId: activeProfileId))
        .where((r) => inRange(r.recordedAt))
        .toList();
    final waist = (await db.getWaistRecords(profileId: activeProfileId))
        .where((r) => inRange(r.recordedAt))
        .toList();
    final trendSummary = TrendAnalyzer.analyze(
      bpRecords: bp,
      bsRecords: bs,
      bmiRecords: bmi,
      schedules: meds,
      medLogs: medLogs,
      prnLogs: prnLogs,
      checkups: const [],
      windowDays: lastDays ?? 30,
    );

    final theme = await _loadUnicodeTheme();
    final doc = pw.Document(
      title: 'Ringkasan Catatan Kesehatan - Catat Sehat',
      author: profile.name,
      theme: theme,
    );

    final dateFmt = DateFormat('d MMM yyyy HH:mm');
    final shortFmt = DateFormat('d MMM yyyy');
    final periodLabel = buildPeriodLabel(
      lastDays: lastDays,
      startDate: startDate,
      endDate: endDate,
    );

    final bmiLatestStatus = bmi.isNotEmpty
        ? HealthClassifier.classifyBmi(bmi.first.bmi, profile.bmiStandard)
        : null;
    final bpLatestStatus = bp.isNotEmpty
        ? HealthClassifier.classifyBloodPressure(
            bp.first.systolic,
            bp.first.diastolic,
            profile.bpStandard,
          )
        : null;
    final bsLatestStatus = bs.isNotEmpty
        ? HealthClassifier.classifyBloodSugar(
            bs.first.valueMgDl,
            bs.first.type,
            profile.bloodSugarStandard,
          )
        : null;
    final cholLatestStatus = chol.isNotEmpty
        ? HealthClassifier.classifyLipidProfile(
            chol.first,
            profile.gender,
            profile.cholesterolStandard,
          )
        : null;
    final uricLatestStatus = uric.isNotEmpty
        ? HealthClassifier.classifyUricAcid(
            uric.first.valueMgDl,
            profile.gender,
            profile.uricAcidStandard,
          )
        : null;
    final liverLatestStatus = liver.isNotEmpty
        ? HealthClassifier.classifyLiver(
            liver.first.sgot,
            liver.first.sgpt,
            profile.gender,
            profile.liverStandard,
          )
        : null;
    final kidneyLatestStatus = kidney.isNotEmpty
        ? HealthClassifier.classifyKidney(
            kidney.first.ureum,
            kidney.first.creatinine,
            profile.gender,
            profile.kidneyStandard,
          )
        : null;

    final summaryRows = <List<_PdfCellSpec>>[
      [
        const _PdfCellSpec.text('IMT (Tinggi/Berat)'),
        _PdfCellSpec.text(
          bmi.isEmpty
              ? '-'
              : '${bmi.first.bmi.toStringAsFixed(1)} kg/m² (${bmi.first.weightKg.toStringAsFixed(1)} kg / ${bmi.first.heightCm.toStringAsFixed(0)} cm)',
        ),
        bmiLatestStatus != null
            ? _PdfCellSpec.badge(bmiLatestStatus)
            : const _PdfCellSpec.text('-', alignment: pw.Alignment.center),
        _PdfCellSpec.text(bmi.isEmpty ? '-' : shortFmt.format(bmi.first.recordedAt)),
      ],
      [
        const _PdfCellSpec.text('Tekanan Darah'),
        _PdfCellSpec.text(
          bp.isEmpty
              ? '-'
              : '${bp.first.systolic}/${bp.first.diastolic} mmHg${bp.first.heartRate != null ? ' (${bp.first.heartRate} bpm)' : ''}',
        ),
        bpLatestStatus != null
            ? _PdfCellSpec.badge(bpLatestStatus)
            : const _PdfCellSpec.text('-', alignment: pw.Alignment.center),
        _PdfCellSpec.text(bp.isEmpty ? '-' : shortFmt.format(bp.first.recordedAt)),
      ],
      [
        const _PdfCellSpec.text('Gula Darah'),
        _PdfCellSpec.text(
          bs.isEmpty
              ? '-'
              : '${bs.first.valueMgDl.round()} mg/dL (${bs.first.type.label})',
        ),
        bsLatestStatus != null
            ? _PdfCellSpec.badge(bsLatestStatus)
            : const _PdfCellSpec.text('-', alignment: pw.Alignment.center),
        _PdfCellSpec.text(bs.isEmpty ? '-' : shortFmt.format(bs.first.recordedAt)),
      ],
      [
        const _PdfCellSpec.text('Kolesterol & Lipid'),
        _PdfCellSpec.text(
          chol.isEmpty
              ? '-'
              : 'Total ${chol.first.totalMgDl.round()}${chol.first.ldlMgDl != null ? ' | LDL ${chol.first.ldlMgDl!.round()}' : ''}${chol.first.hdlMgDl != null ? ' | HDL ${chol.first.hdlMgDl!.round()}' : ''}${chol.first.triglyceridesMgDl != null ? ' | TG ${chol.first.triglyceridesMgDl!.round()}' : ''} mg/dL',
        ),
        cholLatestStatus != null
            ? _PdfCellSpec.badge(cholLatestStatus)
            : const _PdfCellSpec.text('-', alignment: pw.Alignment.center),
        _PdfCellSpec.text(chol.isEmpty ? '-' : shortFmt.format(chol.first.recordedAt)),
      ],
      [
        const _PdfCellSpec.text('Asam Urat'),
        _PdfCellSpec.text(
          uric.isEmpty ? '-' : '${uric.first.valueMgDl.toStringAsFixed(1)} mg/dL',
        ),
        uricLatestStatus != null
            ? _PdfCellSpec.badge(uricLatestStatus)
            : const _PdfCellSpec.text('-', alignment: pw.Alignment.center),
        _PdfCellSpec.text(uric.isEmpty ? '-' : shortFmt.format(uric.first.recordedAt)),
      ],
      [
        const _PdfCellSpec.text('SGOT / SGPT'),
        _PdfCellSpec.text(
          liver.isEmpty
              ? '-'
              : 'SGOT ${liver.first.sgot != null ? '${liver.first.sgot!.round()}' : '-'} | SGPT ${liver.first.sgpt != null ? '${liver.first.sgpt!.round()}' : '-'} U/L',
        ),
        liverLatestStatus != null
            ? _PdfCellSpec.badge(liverLatestStatus)
            : const _PdfCellSpec.text('-', alignment: pw.Alignment.center),
        _PdfCellSpec.text(liver.isEmpty ? '-' : shortFmt.format(liver.first.recordedAt)),
      ],
      [
        const _PdfCellSpec.text('Ureum / Kreatinin'),
        _PdfCellSpec.text(
          kidney.isEmpty
              ? '-'
              : 'Ureum ${kidney.first.ureum != null ? '${kidney.first.ureum!.round()}' : '-'} | Cr ${kidney.first.creatinine != null ? kidney.first.creatinine!.toStringAsFixed(2) : '-'} mg/dL',
        ),
        kidneyLatestStatus != null
            ? _PdfCellSpec.badge(kidneyLatestStatus)
            : const _PdfCellSpec.text('-', alignment: pw.Alignment.center),
        _PdfCellSpec.text(
          kidney.isEmpty ? '-' : shortFmt.format(kidney.first.recordedAt),
        ),
      ],
    ];

    pw.Widget sectionTitle(String title) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 14, bottom: 6),
          child: pw.Text(
            title,
            style: pw.TextStyle(
              fontSize: 11.5,
              fontWeight: pw.FontWeight.bold,
              color: _primary,
            ),
          ),
        );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        footer: (ctx) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 10),
          child: pw.Text(
            'Catat Sehat | Pencatatan mandiri, bukan diagnosis medis | Hal ${ctx.pageNumber}/${ctx.pagesCount}',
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
                      color: _primary,
                    ),
                  ),
                  pw.SizedBox(height: 3),
                  pw.Text(
                    'Nama: ${profile.name}  |  Jenis Kelamin: ${profile.gender.label}',
                    style: const pw.TextStyle(fontSize: 9.8, color: _textDark),
                  ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'Periode: $periodLabel',
                    style: pw.TextStyle(
                      fontSize: 9.5,
                      fontWeight: pw.FontWeight.bold,
                      color: _textDark,
                    ),
                  ),
                  pw.Text(
                    'Dicetak: ${dateFmt.format(DateTime.now())}',
                    style: const pw.TextStyle(fontSize: 8.5, color: _textMuted),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Divider(color: _primary, thickness: 1.1),
          sectionTitle('1. Ringkasan Nilai Terakhir'),
          _buildStyledTable(
            headers: ['Parameter', 'Nilai Terakhir', 'Status', 'Tanggal'],
            columnWidths: const {
              0: pw.FlexColumnWidth(2.1),
              1: pw.FlexColumnWidth(3.0),
              2: pw.FlexColumnWidth(1.6),
              3: pw.FlexColumnWidth(1.4),
            },
            rows: summaryRows,
          ),
          if (meds.isNotEmpty) ...[
            sectionTitle('2. Jadwal Obat Aktif'),
            _buildStyledTable(
              headers: ['Nama Obat', 'Dosis & Aturan', 'Jam Minum', 'Stok / Catatan'],
              columnWidths: const {
                0: pw.FlexColumnWidth(2.2),
                1: pw.FlexColumnWidth(2.2),
                2: pw.FlexColumnWidth(1.6),
                3: pw.FlexColumnWidth(2.2),
              },
              rows: meds.map((m) {
                final stockStr = m.stockCount != null
                    ? 'Sisa ${m.stockCount} ${m.form.toLowerCase()}'
                    : null;
                final noteStr = m.notes?.trim().isNotEmpty == true ? m.notes!.trim() : null;
                final combined = [
                  ?stockStr,
                  ?noteStr,
                ].join(' | ');
                return [
                  _PdfCellSpec.text(m.name),
                  _PdfCellSpec.text('${m.dosage} (${m.form}) | ${m.rule}'),
                  _PdfCellSpec.text(m.times.join(', ')),
                  _PdfCellSpec.text(combined.isEmpty ? '-' : combined),
                ];
              }).toList(),
            ),
          ],
          if (bp.isNotEmpty) ...[
            sectionTitle('Riwayat Tekanan Darah (${profile.bpStandard.label})'),
            _buildStyledTable(
              headers: [
                'Tanggal',
                'Sistolik/Diastolik',
                'Nadi',
                'Status',
                'Alasan / Rentang Nilai',
              ],
              columnWidths: const {
                0: pw.FlexColumnWidth(1.8),
                1: pw.FlexColumnWidth(1.6),
                2: pw.FlexColumnWidth(1.0),
                3: pw.FlexColumnWidth(1.5),
                4: pw.FlexColumnWidth(3.0),
              },
              rows: (isCustomRange ? bp : bp.take(20)).map((r) {
                final st = HealthClassifier.classifyBloodPressure(
                  r.systolic,
                  r.diastolic,
                  profile.bpStandard,
                );
                return [
                  _PdfCellSpec.text(dateFmt.format(r.recordedAt)),
                  _PdfCellSpec.text('${r.systolic}/${r.diastolic} mmHg'),
                  _PdfCellSpec.text(r.heartRate != null ? '${r.heartRate} bpm' : '-'),
                  _PdfCellSpec.badge(st),
                  _reasonCell(st, r.notes),
                ];
              }).toList(),
            ),
          ],
          if (bs.isNotEmpty) ...[
            sectionTitle('Riwayat Gula Darah (${profile.bloodSugarStandard.label})'),
            _buildStyledTable(
              headers: ['Tanggal', 'Jenis', 'Nilai', 'Status', 'Alasan / Rentang Nilai'],
              columnWidths: const {
                0: pw.FlexColumnWidth(1.8),
                1: pw.FlexColumnWidth(1.2),
                2: pw.FlexColumnWidth(1.3),
                3: pw.FlexColumnWidth(1.5),
                4: pw.FlexColumnWidth(3.1),
              },
              rows: (isCustomRange ? bs : bs.take(18)).map((r) {
                final st = HealthClassifier.classifyBloodSugar(
                  r.valueMgDl,
                  r.type,
                  profile.bloodSugarStandard,
                );
                return [
                  _PdfCellSpec.text(dateFmt.format(r.recordedAt)),
                  _PdfCellSpec.text(r.type.label),
                  _PdfCellSpec.text('${r.valueMgDl.round()} mg/dL'),
                  _PdfCellSpec.badge(st),
                  _reasonCell(st, r.notes),
                ];
              }).toList(),
            ),
          ],
          if (bmi.isNotEmpty) ...[
            sectionTitle('Riwayat IMT (${profile.bmiStandard.label})'),
            _buildStyledTable(
              headers: ['Tanggal', 'Berat / Tinggi', 'IMT', 'Status', 'Alasan / Rentang Nilai'],
              columnWidths: const {
                0: pw.FlexColumnWidth(1.6),
                1: pw.FlexColumnWidth(1.7),
                2: pw.FlexColumnWidth(1.2),
                3: pw.FlexColumnWidth(1.3),
                4: pw.FlexColumnWidth(3.1),
              },
              rows: (isCustomRange ? bmi : bmi.take(12)).map((r) {
                final st = HealthClassifier.classifyBmi(r.bmi, profile.bmiStandard);
                return [
                  _PdfCellSpec.text(shortFmt.format(r.recordedAt)),
                  _PdfCellSpec.text(
                    '${r.weightKg.toStringAsFixed(1)} kg / ${r.heightCm.toStringAsFixed(0)} cm',
                  ),
                  _PdfCellSpec.text('${r.bmi.toStringAsFixed(1)} kg/m²'),
                  _PdfCellSpec.badge(st),
                  _reasonCell(st, r.notes),
                ];
              }).toList(),
            ),
          ],
          if (chol.isNotEmpty) ...[
            sectionTitle(
              'Riwayat Kolesterol & Profil Lipid (${profile.cholesterolStandard.label})',
            ),
            _buildStyledTable(
              headers: [
                'Tanggal',
                'Total / LDL / HDL / TG',
                'Status',
                'Alasan / Rentang Nilai',
              ],
              columnWidths: const {
                0: pw.FlexColumnWidth(1.4),
                1: pw.FlexColumnWidth(2.6),
                2: pw.FlexColumnWidth(1.4),
                3: pw.FlexColumnWidth(3.4),
              },
              rows: (isCustomRange ? chol : chol.take(12)).map((r) {
                final st = HealthClassifier.classifyLipidProfile(
                  r,
                  profile.gender,
                  profile.cholesterolStandard,
                );
                final val =
                    'Total ${r.totalMgDl.round()}${r.ldlMgDl != null ? ' | LDL ${r.ldlMgDl!.round()}' : ''}${r.hdlMgDl != null ? ' | HDL ${r.hdlMgDl!.round()}' : ''}${r.triglyceridesMgDl != null ? ' | TG ${r.triglyceridesMgDl!.round()}' : ''} mg/dL';
                return [
                  _PdfCellSpec.text(shortFmt.format(r.recordedAt)),
                  _PdfCellSpec.text(val),
                  _PdfCellSpec.badge(st),
                  _reasonCell(st, r.notes),
                ];
              }).toList(),
            ),
          ],
          if (uric.isNotEmpty || liver.isNotEmpty || kidney.isNotEmpty) ...[
            sectionTitle('Riwayat Lab Lainnya (Asam Urat, Hati & Ginjal)'),
            _buildStyledTable(
              headers: [
                'Tanggal',
                'Pemeriksaan',
                'Hasil',
                'Status',
                'Alasan / Rentang Nilai',
              ],
              columnWidths: const {
                0: pw.FlexColumnWidth(1.4),
                1: pw.FlexColumnWidth(1.5),
                2: pw.FlexColumnWidth(1.6),
                3: pw.FlexColumnWidth(1.4),
                4: pw.FlexColumnWidth(3.0),
              },
              rows: [
                ...(isCustomRange ? uric : uric.take(8)).map((r) {
                  final st = HealthClassifier.classifyUricAcid(
                    r.valueMgDl,
                    profile.gender,
                    profile.uricAcidStandard,
                  );
                  return [
                    _PdfCellSpec.text(shortFmt.format(r.recordedAt)),
                    const _PdfCellSpec.text('Asam Urat'),
                    _PdfCellSpec.text('${r.valueMgDl.toStringAsFixed(1)} mg/dL'),
                    _PdfCellSpec.badge(st),
                    _reasonCell(st, r.notes),
                  ];
                }),
                ...(isCustomRange ? liver : liver.take(8)).map((r) {
                  final st = HealthClassifier.classifyLiver(
                    r.sgot,
                    r.sgpt,
                    profile.gender,
                    profile.liverStandard,
                  );
                  return [
                    _PdfCellSpec.text(shortFmt.format(r.recordedAt)),
                    const _PdfCellSpec.text('SGOT / SGPT'),
                    _PdfCellSpec.text(
                      '${r.sgot != null ? '${r.sgot!.round()}' : '-'} / ${r.sgpt != null ? '${r.sgpt!.round()}' : '-'} U/L',
                    ),
                    _PdfCellSpec.badge(st),
                    _reasonCell(st, r.notes),
                  ];
                }),
                ...(isCustomRange ? kidney : kidney.take(8)).map((r) {
                  final st = HealthClassifier.classifyKidney(
                    r.ureum,
                    r.creatinine,
                    profile.gender,
                    profile.kidneyStandard,
                  );
                  return [
                    _PdfCellSpec.text(shortFmt.format(r.recordedAt)),
                    const _PdfCellSpec.text('Ureum / Kreatinin'),
                    _PdfCellSpec.text(
                      '${r.ureum != null ? '${r.ureum!.round()}' : '-'} / ${r.creatinine != null ? r.creatinine!.toStringAsFixed(2) : '-'} mg/dL',
                    ),
                    _PdfCellSpec.badge(st),
                    _reasonCell(st, r.notes),
                  ];
                }),
              ],
            ),
          ],
          if (bp.length >= 2 || bs.length >= 2) ...[
            sectionTitle('Grafik Tren Ringkas'),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                if (bp.length >= 2)
                  pw.Expanded(
                    child: _buildMiniTrendChart(
                      title: 'Tekanan Darah (mmHg)',
                      primaryValues: bp.reversed.map((e) => e.systolic.toDouble()).toList(),
                      secondaryValues: bp.reversed.map((e) => e.diastolic.toDouble()).toList(),
                      primaryColor: _primary,
                      secondaryColor: const PdfColor.fromInt(0xFF00897B),
                    ),
                  ),
                if (bp.length >= 2 && bs.length >= 2) pw.SizedBox(width: 10),
                if (bs.length >= 2)
                  pw.Expanded(
                    child: _buildMiniTrendChart(
                      title: 'Gula Darah (mg/dL)',
                      primaryValues: bs.reversed.map((e) => e.valueMgDl).toList(),
                      primaryColor: const PdfColor.fromInt(0xFFD84315),
                    ),
                  ),
              ],
            ),
          ],
          if (trendSummary.medAdherencePercent != null || prnLogs.isNotEmpty) ...[
            sectionTitle('Kepatuhan Obat & Obat Insidental'),
            if (trendSummary.medAdherencePercent != null)
              pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 8),
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  color: _oddRowBg,
                  borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
                  border: pw.Border.all(color: _borderColor, width: 0.6),
                ),
                child: pw.Text(
                  'Kepatuhan obat rutin: ${trendSummary.medAdherencePercent!.round()}% '
                  '(${trendSummary.routineTakenCount}/${trendSummary.routineExpectedCount} dosis tercatat).',
                  style: pw.TextStyle(
                    fontSize: 8.8,
                    fontWeight: pw.FontWeight.bold,
                    color: _textDark,
                  ),
                ),
              ),
            if (prnLogs.isNotEmpty)
              _buildStyledTable(
                headers: ['Tanggal', 'Obat Insidental', 'Dosis', 'Alasan / Keluhan'],
                columnWidths: const {
                  0: pw.FlexColumnWidth(1.6),
                  1: pw.FlexColumnWidth(2.0),
                  2: pw.FlexColumnWidth(1.2),
                  3: pw.FlexColumnWidth(2.8),
                },
                rows: prnLogs.take(15).map((p) {
                  return [
                    _PdfCellSpec.text(dateFmt.format(p.takenAt)),
                    _PdfCellSpec.text(p.medicationName),
                    _PdfCellSpec.text('${p.dosage} (${p.form})'),
                    _PdfCellSpec.text(p.reason, subtext: p.notes),
                  ];
                }).toList(),
              ),
          ],
          if (hba1c.isNotEmpty ||
              spo2Temp.isNotEmpty ||
              sleep.isNotEmpty ||
              waist.isNotEmpty) ...[
            sectionTitle('Metrik Opsional Tambahan'),
            _buildStyledTable(
              headers: ['Tanggal', 'Metrik', 'Hasil', 'Status', 'Keterangan'],
              columnWidths: const {
                0: pw.FlexColumnWidth(1.4),
                1: pw.FlexColumnWidth(1.5),
                2: pw.FlexColumnWidth(1.6),
                3: pw.FlexColumnWidth(1.4),
                4: pw.FlexColumnWidth(3.0),
              },
              rows: [
                ...hba1c.take(8).map((r) {
                  final st = HealthClassifier.classifyHba1c(r.valuePercent);
                  return [
                    _PdfCellSpec.text(shortFmt.format(r.recordedAt)),
                    const _PdfCellSpec.text('HbA1c'),
                    _PdfCellSpec.text('${r.valuePercent.toStringAsFixed(1)} %'),
                    _PdfCellSpec.badge(st),
                    _reasonCell(st, r.notes),
                  ];
                }),
                ...spo2Temp.take(8).map((r) {
                  final st = HealthClassifier.classifySpo2Temp(
                    r.spo2Percent,
                    r.tempCelsius,
                  );
                  final parts = [
                    if (r.spo2Percent != null) '${r.spo2Percent!.toStringAsFixed(0)}%',
                    if (r.tempCelsius != null) '${r.tempCelsius!.toStringAsFixed(1)} C',
                  ];
                  return [
                    _PdfCellSpec.text(shortFmt.format(r.recordedAt)),
                    const _PdfCellSpec.text('SpO2 / Suhu'),
                    _PdfCellSpec.text(parts.join(' / ')),
                    _PdfCellSpec.badge(st),
                    _reasonCell(st, r.notes),
                  ];
                }),
                ...sleep.take(8).map((r) {
                  final st = HealthClassifier.classifySleep(r.durationMinutes);
                  return [
                    _PdfCellSpec.text(shortFmt.format(r.recordedAt)),
                    const _PdfCellSpec.text('Durasi Tidur'),
                    _PdfCellSpec.text(r.formattedDuration),
                    _PdfCellSpec.badge(st),
                    _reasonCell(st, r.notes),
                  ];
                }),
                ...waist.take(8).map((r) {
                  final st = HealthClassifier.classifyWaist(
                    r.circumferenceCm,
                    profile.gender,
                  );
                  return [
                    _PdfCellSpec.text(shortFmt.format(r.recordedAt)),
                    const _PdfCellSpec.text('Lingkar Perut'),
                    _PdfCellSpec.text('${r.circumferenceCm.toStringAsFixed(1)} cm'),
                    _PdfCellSpec.badge(st),
                    _reasonCell(st, r.notes),
                  ];
                }),
              ],
            ),
          ],
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _buildMiniTrendChart({
    required String title,
    required List<double> primaryValues,
    List<double>? secondaryValues,
    required PdfColor primaryColor,
    PdfColor? secondaryColor,
  }) {
    final allVals = [...primaryValues, ...?secondaryValues];
    final minVal = allVals.reduce((a, b) => a < b ? a : b);
    final maxVal = allVals.reduce((a, b) => a > b ? a : b);
    final span = (maxVal - minVal).abs() < 1 ? 10.0 : (maxVal - minVal) * 1.15;
    final baseMin = minVal - span * 0.08;

    return pw.Container(
      padding: const pw.EdgeInsets.all(8),
      decoration: pw.BoxDecoration(
        color: _oddRowBg,
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
        border: pw.Border.all(color: _borderColor, width: 0.6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                title,
                style: pw.TextStyle(
                  fontSize: 8.3,
                  fontWeight: pw.FontWeight.bold,
                  color: _textDark,
                ),
              ),
              pw.Text(
                '${minVal.round()} - ${maxVal.round()}',
                style: const pw.TextStyle(fontSize: 7.4, color: _textMuted),
              ),
            ],
          ),
          pw.SizedBox(height: 6),
          pw.SizedBox(
            height: 54,
            width: double.infinity,
            child: pw.CustomPaint(
              painter: (canvas, size) {
                void drawSeries(List<double> vals, PdfColor color) {
                  if (vals.length < 2) return;
                  canvas
                    ..setStrokeColor(color)
                    ..setLineWidth(1.3);
                  final stepX = size.x / (vals.length - 1);
                  for (var i = 0; i < vals.length; i++) {
                    final x = i * stepX;
                    final y = ((vals[i] - baseMin) / span).clamp(0.05, 0.95) * size.y;
                    if (i == 0) {
                      canvas.moveTo(x, y);
                    } else {
                      canvas.lineTo(x, y);
                    }
                  }
                  canvas.strokePath();
                }

                drawSeries(primaryValues, primaryColor);
                if (secondaryValues != null && secondaryColor != null) {
                  drawSeries(secondaryValues, secondaryColor);
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  static Future<Uri?> exportPdfViaSaf({
    int? lastDays,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final bytes = await buildSummaryPdf(
      lastDays: lastDays,
      startDate: startDate,
      endDate: endDate,
    );
    final fileName = buildFileName(
      lastDays: lastDays,
      startDate: startDate,
      endDate: endDate,
    );

    return FilePicker.saveFile(
      dialogTitle: 'Simpan Ringkasan PDF untuk Dokter',
      fileName: fileName,
      bytes: bytes,
      mimeType: 'application/pdf',
    );
  }
}
