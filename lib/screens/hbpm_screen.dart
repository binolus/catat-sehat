import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../data/notification_service.dart';
import '../domain/health_classifier.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';

class HbpmScreen extends StatefulWidget {
  final BpStandard bpStandard;

  const HbpmScreen({
    super.key,
    this.bpStandard = BpStandard.kemenkesEsc,
  });

  @override
  State<HbpmScreen> createState() => _HbpmScreenState();
}

class _HbpmScreenState extends State<HbpmScreen> {
  BpReminderSetting _setting = const BpReminderSetting();
  bool _loading = true;

  // HBPM pre-measurement checklist (InaSH / AHA / ESC).
  final List<bool> _checklist = [false, false, false, false];
  static const _checklistLabels = [
    'Sudah duduk tenang bersandar selama 5 menit',
    'Tidak minum kopi, teh kental, atau merokok 30 menit terakhir',
    'Kandung kemih sudah dikosongkan',
    'Kaki menapak lantai (tidak disilangkan) dan manset sejajar jantung',
  ];

  final _sys1Ctrl = TextEditingController();
  final _dia1Ctrl = TextEditingController();
  final _hr1Ctrl = TextEditingController();
  final _sys2Ctrl = TextEditingController();
  final _dia2Ctrl = TextEditingController();
  final _hr2Ctrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  Timer? _timer;
  int _secondsLeft = 0;
  static const MethodChannel _systemChannel =
      MethodChannel('id.catatsehat/system');

  Future<void> _notifyTimerDone() async {
    try {
      await HapticFeedback.heavyImpact();
    } catch (_) {}
    if (Platform.isAndroid) {
      try {
        await _systemChannel.invokeMethod('playTimerDoneSound');
      } catch (_) {}
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Jeda 1 menit selesai. Silakan lanjut pengukuran ke-2.'),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _sys1Ctrl.dispose();
    _dia1Ctrl.dispose();
    _hr1Ctrl.dispose();
    _sys2Ctrl.dispose();
    _dia2Ctrl.dispose();
    _hr2Ctrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final s = await DatabaseHelper.instance.getBpReminderSetting();
    if (!mounted) return;
    setState(() {
      _setting = s;
      _loading = false;
    });
  }

  Future<void> _saveSetting(BpReminderSetting next) async {
    setState(() => _setting = next);
    await DatabaseHelper.instance.saveBpReminderSetting(next);
    await NotificationService.instance.syncBpReminders();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          next.enabled
              ? 'Pengingat cek tensi aktif (${next.mode.label}).'
              : 'Pengingat cek tensi dimatikan.',
        ),
      ),
    );
  }

  Future<void> _pickTime({required bool isMorning}) async {
    final current = (isMorning ? _setting.morningTime : _setting.eveningTime)
        .split(':');
    final initial = TimeOfDay(
      hour: current.length == 2 ? (int.tryParse(current[0]) ?? 7) : 7,
      minute: current.length == 2 ? (int.tryParse(current[1]) ?? 0) : 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null) return;
    final formatted =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    await _saveSetting(
      isMorning
          ? _setting.copyWith(morningTime: formatted)
          : _setting.copyWith(eveningTime: formatted),
    );
  }

  void _startRestTimer() {
    _timer?.cancel();
    setState(() => _secondsLeft = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_secondsLeft <= 1) {
        t.cancel();
        setState(() => _secondsLeft = 0);
        _notifyTimerDone();
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  ({int sys, int dia, int? hr})? _computeAverage() {
    final s1 = int.tryParse(_sys1Ctrl.text.trim());
    final d1 = int.tryParse(_dia1Ctrl.text.trim());
    final s2 = int.tryParse(_sys2Ctrl.text.trim());
    final d2 = int.tryParse(_dia2Ctrl.text.trim());
    if (s1 == null || d1 == null || s2 == null || d2 == null) return null;
    if (s1 < 50 || s1 > 260 || s2 < 50 || s2 > 260) return null;
    if (d1 < 30 || d1 > 180 || d2 < 30 || d2 > 180) return null;

    final h1 = int.tryParse(_hr1Ctrl.text.trim());
    final h2 = int.tryParse(_hr2Ctrl.text.trim());
    int? avgHr;
    if (h1 != null && h2 != null) {
      avgHr = ((h1 + h2) / 2).round();
    } else {
      avgHr = h1 ?? h2;
    }
    return (
      sys: ((s1 + s2) / 2).round(),
      dia: ((d1 + d2) / 2).round(),
      hr: avgHr,
    );
  }

  Future<void> _saveHbpmRecord() async {
    final avg = _computeAverage();
    if (avg == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi Sistolik & Diastolik untuk Pengukuran 1 dan 2 terlebih dahulu.'),
        ),
      );
      return;
    }
    final s1 = _sys1Ctrl.text.trim();
    final d1 = _dia1Ctrl.text.trim();
    final s2 = _sys2Ctrl.text.trim();
    final d2 = _dia2Ctrl.text.trim();
    final extra = _notesCtrl.text.trim();
    final note =
        '[HBPM 2x ukur: $s1/$d1 & $s2/$d2]${extra.isNotEmpty ? ' $extra' : ''}';

    await DatabaseHelper.instance.insertBloodPressure(
      BloodPressureRecord(
        systolic: avg.sys,
        diastolic: avg.dia,
        heartRate: avg.hr,
        recordedAt: DateTime.now(),
        notes: note,
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Rata-rata HBPM ${avg.sys}/${avg.dia} mmHg tersimpan.'),
      ),
    );
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final avg = _computeAverage();
    final avgStatus = avg != null
        ? HealthClassifier.classifyBloodPressure(
            avg.sys,
            avg.dia,
            widget.bpStandard,
          )
        : null;

    return Scaffold(
      backgroundColor: cs.pageBg,
      appBar: AppBar(title: const Text('Mode HBPM & Pengingat Tensi')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
              children: [
                // Reminder configuration card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: cs.border, width: cs.borderWidth),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.notifications_active_outlined, color: cs.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Pengingat Cek Tensi Berkala',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: cs.textPrimary,
                              ),
                            ),
                          ),
                          Switch(
                            value: _setting.enabled,
                            onChanged: (v) => _saveSetting(
                              _setting.copyWith(
                                enabled: v,
                                hbpmStartAt: v ? DateTime.now() : _setting.hbpmStartAt,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<BpReminderMode>(
                        initialValue: _setting.mode,
                        decoration: const InputDecoration(labelText: 'Pola Jadwal'),
                        items: BpReminderMode.values
                            .map(
                              (m) => DropdownMenuItem(
                                value: m,
                                child: Text(m.label, style: const TextStyle(fontSize: 13)),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) _saveSetting(_setting.copyWith(mode: v));
                        },
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _pickTime(isMorning: true),
                              icon: const Icon(Icons.wb_sunny_outlined, size: 17),
                              label: Text('Pagi: ${_setting.morningTime}'),
                            ),
                          ),
                          if (_setting.mode == BpReminderMode.hbpm7d) ...[
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _pickTime(isMorning: false),
                                icon: const Icon(Icons.nights_stay_outlined, size: 17),
                                label: Text('Malam: ${_setting.eveningTime}'),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // HBPM Checklist card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: cs.border, width: cs.borderWidth),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Checklist Sebelum Ukur (InaSH / AHA / ESC)',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: cs.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      for (int i = 0; i < _checklistLabels.length; i++)
                        CheckboxListTile(
                          value: _checklist[i],
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          controlAffinity: ListTileControlAffinity.leading,
                          title: Text(
                            _checklistLabels[i],
                            style: TextStyle(fontSize: 12.8, color: cs.textPrimary),
                          ),
                          onChanged: (v) => setState(() => _checklist[i] = v ?? false),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 2x Measurement + 1-Minute Timer
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cs.cardBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: cs.border, width: cs.borderWidth),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Ukur 2x & Hitung Rata-Rata Otomatis',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: cs.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Pengukuran 1',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: cs.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _sys1Ctrl,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(labelText: 'Sistolik 1'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _dia1Ctrl,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(labelText: 'Diastolik 1'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _hr1Ctrl,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(labelText: 'Nadi 1'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _secondsLeft > 0 ? null : _startRestTimer,
                        icon: const Icon(Icons.timer_outlined, size: 18),
                        label: Text(
                          _secondsLeft > 0
                              ? 'Jeda 1 Menit: $_secondsLeft detik tersisa...'
                              : 'Mulai Timer Jeda 1 Menit',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Pengukuran 2 (setelah jeda 1 menit)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: cs.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _sys2Ctrl,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(labelText: 'Sistolik 2'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _dia2Ctrl,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(labelText: 'Diastolik 2'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _hr2Ctrl,
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                              decoration: const InputDecoration(labelText: 'Nadi 2'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _notesCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Catatan Tambahan (Opsional)',
                          hintText: 'Contoh: Pagi sebelum minum obat',
                        ),
                      ),
                      if (avg != null && avgStatus != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: cs.statusBg(
                              cs.statusFg(avgStatus.color),
                              avgStatus.bgColor,
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Rata-rata HBPM: ${avg.sys}/${avg.dia} mmHg'
                                      '${avg.hr != null ? ' • ${avg.hr} bpm' : ''}',
                                      style: TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w800,
                                        color: cs.statusFg(avgStatus.color),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      avgStatus.label,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: cs.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _saveHbpmRecord,
                        icon: const Icon(Icons.save_rounded, size: 18),
                        label: const Text('Simpan Rata-Rata HBPM'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
