import 'dart:io';
import 'package:flutter/services.dart';

class OcrBpCandidate {
  final int systolic;
  final int diastolic;
  final int? pulse;

  const OcrBpCandidate({
    required this.systolic,
    required this.diastolic,
    this.pulse,
  });
}

class OcrLabCandidate {
  final double? bloodSugar;
  final double? hba1c;
  final double? totalCholesterol;
  final double? ldl;
  final double? hdl;
  final double? triglycerides;
  final double? uricAcid;
  final double? sgot;
  final double? sgpt;
  final double? creatinine;

  const OcrLabCandidate({
    this.bloodSugar,
    this.hba1c,
    this.totalCholesterol,
    this.ldl,
    this.hdl,
    this.triglycerides,
    this.uricAcid,
    this.sgot,
    this.sgpt,
    this.creatinine,
  });

  bool get isEmpty =>
      bloodSugar == null &&
      hba1c == null &&
      totalCholesterol == null &&
      ldl == null &&
      hdl == null &&
      triglycerides == null &&
      uricAcid == null &&
      sgot == null &&
      sgpt == null &&
      creatinine == null;

  List<(String, String)> toSummaryRows() {
    final rows = <(String, String)>[];
    if (bloodSugar != null) rows.add(('Gula Darah', '${bloodSugar!.toStringAsFixed(0)} mg/dL'));
    if (hba1c != null) rows.add(('HbA1c', '${hba1c!.toStringAsFixed(1)}%'));
    if (totalCholesterol != null) {
      rows.add(('Kolesterol Total', '${totalCholesterol!.toStringAsFixed(0)} mg/dL'));
    }
    if (ldl != null) rows.add(('LDL', '${ldl!.toStringAsFixed(0)} mg/dL'));
    if (hdl != null) rows.add(('HDL', '${hdl!.toStringAsFixed(0)} mg/dL'));
    if (triglycerides != null) {
      rows.add(('Trigliserida', '${triglycerides!.toStringAsFixed(0)} mg/dL'));
    }
    if (uricAcid != null) rows.add(('Asam Urat', '${uricAcid!.toStringAsFixed(1)} mg/dL'));
    if (sgot != null) rows.add(('SGOT / AST', '${sgot!.toStringAsFixed(0)} U/L'));
    if (sgpt != null) rows.add(('SGPT / ALT', '${sgpt!.toStringAsFixed(0)} U/L'));
    if (creatinine != null) {
      rows.add(('Kreatinin', '${creatinine!.toStringAsFixed(2)} mg/dL'));
    }
    return rows;
  }
}

class OcrHealthParser {
  static bool _validSys(int v) => v >= 70 && v <= 260;
  static bool _validDia(int v) => v >= 40 && v <= 160;
  static bool _validPulse(int v) => v >= 35 && v <= 220;

  /// Parses systolic, diastolic, and optional pulse from digital BP monitor
  /// photos or printed blood pressure slips.
  static OcrBpCandidate? parseBloodPressure(String rawText) {
    final text = rawText.replaceAll('\r', '\n').trim();
    if (text.isEmpty) return null;

    // 1. Slash notation: e.g. "128/82", "TD: 130 / 85 mmHg, Nadi 74"
    final slashMatch = RegExp(r'(\d{2,3})\s*/\s*(\d{2,3})').firstMatch(text);
    if (slashMatch != null) {
      final sys = int.tryParse(slashMatch.group(1)!);
      final dia = int.tryParse(slashMatch.group(2)!);
      if (sys != null && dia != null && _validSys(sys) && _validDia(dia) && sys > dia) {
        final pulse = _extractLabeledInt(
          text,
          RegExp(r'(?:pul|pulse|hr|nadi|bpm|pr)\s*[:=]?\s*(\d{2,3})', caseSensitive: false),
        );
        return OcrBpCandidate(
          systolic: sys,
          diastolic: dia,
          pulse: (pulse != null && _validPulse(pulse)) ? pulse : null,
        );
      }
    }

    // 2. Explicit labels: SYS / DIA / PUL
    final labeledSys = _extractLabeledInt(
      text,
      RegExp(r'(?:sys|sistolik|systolic)\s*[:=]?\s*(\d{2,3})', caseSensitive: false),
    );
    final labeledDia = _extractLabeledInt(
      text,
      RegExp(r'(?:dia|diastolik|diastolic)\s*[:=]?\s*(\d{2,3})', caseSensitive: false),
    );
    if (labeledSys != null &&
        labeledDia != null &&
        _validSys(labeledSys) &&
        _validDia(labeledDia) &&
        labeledSys > labeledDia) {
      final labeledPulse = _extractLabeledInt(
        text,
        RegExp(r'(?:pul|pulse|hr|nadi|bpm|pr)\s*[:=]?\s*(\d{2,3})', caseSensitive: false),
      );
      return OcrBpCandidate(
        systolic: labeledSys,
        diastolic: labeledDia,
        pulse: (labeledPulse != null && _validPulse(labeledPulse)) ? labeledPulse : null,
      );
    }

    // 3. Stacked LCD monitor numbers (e.g. Omron: 128 \n 82 \n 72)
    final nums = RegExp(r'\b(\d{2,3})\b')
        .allMatches(text)
        .map((m) => int.tryParse(m.group(1)!))
        .whereType<int>()
        .where((n) => n >= 35 && n <= 260)
        .toList();

    for (var i = 0; i < nums.length - 1; i++) {
      final s = nums[i];
      final d = nums[i + 1];
      if (_validSys(s) && _validDia(d) && s > d + 10) {
        int? pulse;
        if (i + 2 < nums.length && _validPulse(nums[i + 2])) {
          pulse = nums[i + 2];
        }
        return OcrBpCandidate(systolic: s, diastolic: d, pulse: pulse);
      }
    }

    return null;
  }

  /// Parses common lab values from printed laboratory result sheets.
  static OcrLabCandidate parseLabText(String rawText) {
    final text = rawText.replaceAll('\r', '\n');
    return OcrLabCandidate(
      bloodSugar: _extractLabeledDouble(
        text,
        RegExp(
          r'(?:gula\s*darah(?:\s*puasa|\s*sewaktu|\s*2\s*jam)?|glukosa|gdp|gds|glucose)\s*[:=]?\s*(\d{2,3}(?:[.,]\d)?)',
          caseSensitive: false,
        ),
        min: 30,
        max: 700,
      ),
      hba1c: _extractLabeledDouble(
        text,
        RegExp(r'(?:hba1c|hb\s*a1c)\s*[:=]?\s*(\d{1,2}(?:[.,]\d{1,2})?)', caseSensitive: false),
        min: 3.0,
        max: 20.0,
      ),
      totalCholesterol: _extractLabeledDouble(
        text,
        RegExp(
          r'(?:kolesterol\s*total|cholesterol\s*total|total\s*cholesterol)\s*[:=]?\s*(\d{2,3}(?:[.,]\d)?)',
          caseSensitive: false,
        ),
        min: 60,
        max: 600,
      ),
      ldl: _extractLabeledDouble(
        text,
        RegExp(r'(?:kolesterol\s*)?ldl\s*[:=]?\s*(\d{2,3}(?:[.,]\d)?)', caseSensitive: false),
        min: 20,
        max: 400,
      ),
      hdl: _extractLabeledDouble(
        text,
        RegExp(r'(?:kolesterol\s*)?hdl\s*[:=]?\s*(\d{2,3}(?:[.,]\d)?)', caseSensitive: false),
        min: 10,
        max: 150,
      ),
      triglycerides: _extractLabeledDouble(
        text,
        RegExp(r'(?:trigliserida|triglycerides?|tg)\s*[:=]?\s*(\d{2,4}(?:[.,]\d)?)', caseSensitive: false),
        min: 20,
        max: 2000,
      ),
      uricAcid: _extractLabeledDouble(
        text,
        RegExp(r'(?:asam\s*urat|uric\s*acid)\s*[:=]?\s*(\d{1,2}(?:[.,]\d{1,2})?)', caseSensitive: false),
        min: 1.0,
        max: 20.0,
      ),
      sgot: _extractLabeledDouble(
        text,
        RegExp(r'(?:sgot|ast)\s*[:=]?\s*(\d{1,4}(?:[.,]\d)?)', caseSensitive: false),
        min: 1,
        max: 2000,
      ),
      sgpt: _extractLabeledDouble(
        text,
        RegExp(r'(?:sgpt|alt)\s*[:=]?\s*(\d{1,4}(?:[.,]\d)?)', caseSensitive: false),
        min: 1,
        max: 2000,
      ),
      creatinine: _extractLabeledDouble(
        text,
        RegExp(r'(?:kreatinin|creatinine)\s*[:=]?\s*(\d{1,2}(?:[.,]\d{1,2})?)', caseSensitive: false),
        min: 0.2,
        max: 20.0,
      ),
    );
  }

  static int? _extractLabeledInt(String text, RegExp pattern) {
    final m = pattern.firstMatch(text);
    if (m == null) return null;
    return int.tryParse(m.group(1)!);
  }

  static double? _extractLabeledDouble(
    String text,
    RegExp pattern, {
    required double min,
    required double max,
  }) {
    final m = pattern.firstMatch(text);
    if (m == null) return null;
    final parsed = double.tryParse(m.group(1)!.replaceAll(',', '.'));
    if (parsed == null || parsed < min || parsed > max) return null;
    return parsed;
  }
}

class OcrService {
  static const MethodChannel _channel = MethodChannel('id.catatsehat/ocr');

  static Future<String> recognizeTextFromFile(String filePath) async {
    if (!Platform.isAndroid) {
      throw UnsupportedError('OCR offline di perangkat hanya tersedia di Android.');
    }
    final res = await _channel.invokeMapMethod<String, dynamic>(
      'recognizeTextFromImage',
      {'filePath': filePath},
    );
    return (res?['fullText'] as String?) ?? '';
  }
}
