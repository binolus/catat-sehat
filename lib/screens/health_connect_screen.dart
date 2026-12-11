import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../data/health_connect_service.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';

class HealthConnectScreen extends StatefulWidget {
  const HealthConnectScreen({super.key});

  @override
  State<HealthConnectScreen> createState() => _HealthConnectScreenState();
}

class _HealthConnectScreenState extends State<HealthConnectScreen> {
  HealthConnectAvailability _availability =
      HealthConnectAvailability.unavailable;
  bool _hasPermissions = false;
  bool _loading = true;
  bool _syncing = false;
  int _selectedDays = 14;
  DateTime? _lastSyncAt;
  HealthConnectSyncResult? _lastResult;
  bool _hasHiddenSyncedCards = false;

  Future<void> _checkHiddenSyncedCards(HealthConnectSyncResult res) async {
    final cards = await DatabaseHelper.instance.getCardSettings();
    final needSpo2 = res.spo2Imported > 0 &&
        cards.any((c) => c.type == MetricCardType.spo2Temp && !c.visible);
    final needSleep = res.sleepImported > 0 &&
        cards.any((c) => c.type == MetricCardType.sleep && !c.visible);
    if (!mounted) return;
    setState(() => _hasHiddenSyncedCards = needSpo2 || needSleep);
  }

  Future<void> _enableSyncedCardsOnHome() async {
    final res = _lastResult;
    if (res == null) return;
    final db = DatabaseHelper.instance;
    final cards = await db.getCardSettings();
    final updated = cards.map((c) {
      if (c.type == MetricCardType.spo2Temp && res.spo2Imported > 0) {
        return CardSetting(type: c.type, visible: true, sortOrder: c.sortOrder);
      }
      if (c.type == MetricCardType.sleep && res.sleepImported > 0) {
        return CardSetting(type: c.type, visible: true, sortOrder: c.sortOrder);
      }
      return c;
    }).toList();
    await db.saveCardSettings(updated);
    if (!mounted) return;
    setState(() => _hasHiddenSyncedCards = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Kartu SpO2/Tidur sekarang ditampilkan di Beranda.'),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _refreshStatus();
  }

  Future<void> _refreshStatus() async {
    setState(() => _loading = true);
    final avail = await HealthConnectService.getAvailability();
    final perms = avail == HealthConnectAvailability.available
        ? await HealthConnectService.hasPermissions()
        : false;
    final lastSync = await DatabaseHelper.instance.getHealthConnectLastSyncAt();
    if (!mounted) return;
    setState(() {
      _availability = avail;
      _hasPermissions = perms;
      _lastSyncAt = lastSync;
      _loading = false;
    });
  }

  Future<void> _requestPermissions() async {
    final granted = await HealthConnectService.requestPermissions();
    if (!mounted) return;
    setState(() => _hasPermissions = granted);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          granted
              ? 'Izin baca Health Connect disetujui.'
              : 'Izin belum lengkap. Pastikan Detak Jantung, SpO2, dan Tidur diizinkan.',
        ),
      ),
    );
  }

  Future<void> _syncNow() async {
    setState(() => _syncing = true);
    try {
      final res = await HealthConnectService.syncNow(days: _selectedDays);
      final lastSync =
          await DatabaseHelper.instance.getHealthConnectLastSyncAt();
      if (!mounted) return;
      setState(() {
        _lastResult = res;
        _lastSyncAt = lastSync;
      });
      await _checkHiddenSyncedCards(res);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sinkronisasi selesai: ${res.spo2Imported} SpO2, ${res.sleepImported} tidur baru, ${res.heartRateRead} data detak jantung dibaca.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal sinkronisasi Health Connect: $e')),
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final greenFg = cs.statusFg(AppColors.normalGreen);
    final greenBg = cs.statusBg(greenFg, AppColors.normalGreenBg);
    final warnFg = cs.statusFg(AppColors.riskOrange);
    final warnBg = cs.statusBg(warnFg, AppColors.riskOrangeBg);

    final statusLabel = switch (_availability) {
      HealthConnectAvailability.available => 'Health Connect Tersedia',
      HealthConnectAvailability.updateRequired =>
        'Perlu Instal / Perbarui Health Connect',
      HealthConnectAvailability.unavailable =>
        'Tidak Didukung di Perangkat Ini',
    };
    final statusOk = _availability == HealthConnectAvailability.available;

    return Scaffold(
      backgroundColor: cs.pageBg,
      appBar: AppBar(title: const Text('Android Health Connect')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
              children: [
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
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: statusOk ? greenBg : warnBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.watch_rounded,
                              color: statusOk ? greenFg : warnFg,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  statusLabel,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: cs.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  _lastSyncAt == null
                                      ? 'Belum pernah disinkronkan'
                                      : 'Sinkron terakhir: ${DateFormat('dd MMM yyyy, HH:mm').format(_lastSyncAt!)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: cs.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Baca data Detak Jantung, SpO2, dan Durasi Tidur dari smartwatch atau gelang pintar (Realme Link via Google Fit, Samsung Health, Mi Fitness, Zepp, Fitbit) secara 100% lokal di perangkat tanpa akun dan tanpa server cloud.',
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.45,
                          color: cs.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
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
                        'Rentang Data Sinkronisasi',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: cs.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: const [7, 14, 30].map((d) {
                          return ChoiceChip(
                            label: Text('$d Hari Terakhir'),
                            selected: _selectedDays == d,
                            onSelected: (sel) {
                              if (sel) setState(() => _selectedDays = d);
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      if (!statusOk)
                        FilledButton.icon(
                          onPressed:
                              HealthConnectService.openHealthConnectSettings,
                          icon: const Icon(Icons.open_in_new_rounded, size: 18),
                          label: const Text('Buka Health Connect'),
                        )
                      else if (!_hasPermissions)
                        FilledButton.icon(
                          onPressed: _requestPermissions,
                          icon: const Icon(Icons.verified_user_outlined, size: 18),
                          label: const Text('Berikan Izin Baca Health Connect'),
                        )
                      else
                        FilledButton.icon(
                          onPressed: _syncing ? null : _syncNow,
                          icon: _syncing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.sync_rounded, size: 18),
                          label: Text(
                            _syncing
                                ? 'Menyinkronkan...'
                                : 'Sinkronkan Sekarang',
                          ),
                        ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed:
                            HealthConnectService.openHealthConnectSettings,
                        icon: const Icon(Icons.settings_outlined, size: 18),
                        label: const Text('Kelola Izin di Health Connect'),
                      ),
                    ],
                  ),
                ),
                if (_lastResult != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: greenBg,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: greenFg.withValues(alpha: 0.35),
                        width: cs.borderWidth,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Hasil Sinkronisasi Terakhir',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: greenFg,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '• SpO2 tersimpan baru: ${_lastResult!.spo2Imported}\n'
                          '• Durasi tidur tersimpan baru: ${_lastResult!.sleepImported}\n'
                          '• Data detak jantung dibaca: ${_lastResult!.heartRateRead}'
                          '${_lastResult!.latestHeartRateBpm != null ? ' (terakhir ${_lastResult!.latestHeartRateBpm} bpm)' : ''}\n'
                          '• Duplikat dilewati otomatis: ${_lastResult!.skippedDuplicates}',
                          style: TextStyle(
                            fontSize: 12.8,
                            height: 1.5,
                            color: cs.textPrimary,
                          ),
                        ),
                        if (_hasHiddenSyncedCards) ...[
                          const SizedBox(height: 10),
                          FilledButton.tonalIcon(
                            onPressed: _enableSyncedCardsOnHome,
                            icon: const Icon(Icons.visibility_outlined, size: 18),
                            label: const Text('Tampilkan Kartu di Beranda'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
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
                        'Panduan Singkat Hubungkan Smartwatch',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: cs.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '1. Buka aplikasi jam/gelang pintar Anda (Samsung Health, Mi Fitness, Zepp, Fitbit, atau Realme Link melalui Google Fit).\n'
                        '2. Aktifkan sinkronisasi ke Android Health Connect di pengaturan aplikasi jam tersebut.\n'
                        '3. Kembali ke layar ini, berikan izin baca, lalu ketuk Sinkronkan Sekarang.',
                        style: TextStyle(
                          fontSize: 12.4,
                          height: 1.5,
                          color: cs.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
