import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import '../data/database_helper.dart';
import '../data/notification_service.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';

class CheckupRemindersScreen extends StatefulWidget {
  const CheckupRemindersScreen({super.key});

  @override
  State<CheckupRemindersScreen> createState() => _CheckupRemindersScreenState();
}

class _CheckupRemindersScreenState extends State<CheckupRemindersScreen> {
  List<CheckupReminder> _reminders = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await DatabaseHelper.instance.getCheckupReminders();
    if (!mounted) return;
    setState(() {
      _reminders = rows;
      _loading = false;
    });
  }

  DateTime _addMonths(DateTime date, int months) {
    final totalMonths = date.year * 12 + (date.month - 1) + months;
    final newYear = totalMonths ~/ 12;
    final newMonth = (totalMonths % 12) + 1;
    final maxDay = DateTime(newYear, newMonth + 1, 0).day;
    final newDay = date.day > maxDay ? maxDay : date.day;
    return DateTime(newYear, newMonth, newDay, date.hour, date.minute);
  }

  Future<void> _markCompleted(CheckupReminder r) async {
    if (r.id == null) return;
    if (r.intervalMonths > 0) {
      final nextDate = _addMonths(r.nextDate, r.intervalMonths);
      await DatabaseHelper.instance.updateCheckupReminder(
        r.copyWith(nextDate: nextDate),
      );
      await NotificationService.instance.syncCheckupReminders();
      await _load();
      if (!mounted) return;
      final label = DateFormat('d MMM yyyy', 'id_ID').format(nextDate);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Jadwal berikutnya digeser ke $label.')),
      );
    } else {
      await DatabaseHelper.instance.updateCheckupReminder(
        r.copyWith(active: false),
      );
      await NotificationService.instance.syncCheckupReminders();
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${r.title} ditandai selesai.')),
      );
    }
  }

  Future<void> _deleteReminder(CheckupReminder r) async {
    if (r.id == null) return;
    await DatabaseHelper.instance.deleteCheckupReminder(r.id!);
    await NotificationService.instance.syncCheckupReminders();
    await _load();
  }

  Future<void> _openForm({CheckupReminder? editing}) async {
    final titleCtrl = TextEditingController(text: editing?.title ?? '');
    final locCtrl = TextEditingController(text: editing?.location ?? '');
    final notesCtrl = TextEditingController(text: editing?.notes ?? '');
    CheckupCategory category = editing?.category ?? CheckupCategory.dokter;
    DateTime nextDate =
        editing?.nextDate ?? DateTime.now().add(const Duration(days: 30));
    int intervalMonths = editing?.intervalMonths ?? 3;

    const presets = [
      ('Kontrol Dokter', CheckupCategory.dokter, 1),
      ('Cek HbA1c', CheckupCategory.lab, 3),
      ('Cek Profil Lipid', CheckupCategory.lab, 6),
      ('Cek Fungsi Ginjal & Hati', CheckupCategory.lab, 6),
    ];

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.cs.sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final cs = ctx.cs;
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 14,
              bottom: MediaQuery.viewInsetsOf(ctx).bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: cs.dragHandle,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    editing == null
                        ? 'Tambah Jadwal Kontrol / Cek Lab'
                        : 'Ubah Jadwal Kontrol / Cek Lab',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: cs.textPrimary,
                    ),
                  ),
                  if (editing == null) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: presets
                          .map(
                            (p) => ActionChip(
                              label: Text(p.$1, style: const TextStyle(fontSize: 12)),
                              onPressed: () {
                                setModalState(() {
                                  titleCtrl.text = p.$1;
                                  category = p.$2;
                                  intervalMonths = p.$3;
                                  nextDate = _addMonths(DateTime.now(), p.$3);
                                });
                              },
                            ),
                          )
                          .toList(),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Nama Jadwal',
                      hintText: 'Contoh: Kontrol Poli Penyakit Dalam',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<CheckupCategory>(
                          initialValue: category,
                          decoration: const InputDecoration(labelText: 'Kategori'),
                          items: CheckupCategory.values
                              .map(
                                (c) => DropdownMenuItem(
                                  value: c,
                                  child: Text(c.label),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setModalState(() => category = v);
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<int>(
                          initialValue: intervalMonths,
                          decoration: const InputDecoration(labelText: 'Pengulangan'),
                          items: const [
                            DropdownMenuItem(value: 0, child: Text('Sekali saja')),
                            DropdownMenuItem(value: 1, child: Text('Tiap 1 bulan')),
                            DropdownMenuItem(value: 3, child: Text('Tiap 3 bulan')),
                            DropdownMenuItem(value: 6, child: Text('Tiap 6 bulan')),
                            DropdownMenuItem(value: 12, child: Text('Tiap 1 tahun')),
                          ],
                          onChanged: (v) {
                            if (v != null) setModalState(() => intervalMonths = v);
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.event_rounded, color: cs.primary),
                    title: Text(
                      'Tanggal: ${DateFormat('d MMMM yyyy', 'id_ID').format(nextDate)}',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: cs.textPrimary,
                      ),
                    ),
                    trailing: TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: nextDate,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2035),
                        );
                        if (picked != null) {
                          setModalState(() => nextDate = picked);
                        }
                      },
                      child: const Text('Pilih'),
                    ),
                  ),
                  TextField(
                    controller: locCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Lokasi / Klinik / Lab (Opsional)',
                      hintText: 'Contoh: RSUD / Prodia',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: notesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Catatan (Opsional)',
                      hintText: 'Contoh: Puasa 10 jam sebelum ambil darah',
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      final title = titleCtrl.text.trim();
                      if (title.isEmpty) return;
                      final item = CheckupReminder(
                        id: editing?.id,
                        title: title,
                        category: category,
                        nextDate: nextDate,
                        intervalMonths: intervalMonths,
                        location: locCtrl.text.trim().isEmpty
                            ? null
                            : locCtrl.text.trim(),
                        notes: notesCtrl.text.trim().isEmpty
                            ? null
                            : notesCtrl.text.trim(),
                        active: editing?.active ?? true,
                        createdAt: editing?.createdAt ?? DateTime.now(),
                      );
                      if (editing == null) {
                        await DatabaseHelper.instance.insertCheckupReminder(item);
                      } else {
                        await DatabaseHelper.instance.updateCheckupReminder(item);
                      }
                      await NotificationService.instance.syncCheckupReminders();
                      if (ctx.mounted) Navigator.pop(ctx, true);
                    },
                    child: const Text('Simpan Jadwal'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    titleCtrl.dispose();
    locCtrl.dispose();
    notesCtrl.dispose();
    if (saved == true) await _load();
  }

  String _countdownLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(today).inDays;
    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Besok';
    if (diff > 1) return '$diff hari lagi';
    return 'Terlewat ${diff.abs()} hari';
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    return Scaffold(
      backgroundColor: cs.pageBg,
      appBar: AppBar(title: const Text('Kontrol Dokter & Cek Lab')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _reminders.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.event_note_rounded, size: 48, color: cs.textMuted),
                        const SizedBox(height: 12),
                        Text(
                          'Belum ada jadwal kontrol atau cek lab berkala',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: cs.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Catat jadwal kontrol dokter atau cek HbA1c / lipid tiap 3 sampai 6 bulan agar tidak terlewat.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 13, color: cs.textSecondary),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
                  itemCount: _reminders.length,
                  itemBuilder: (ctx, i) {
                    final r = _reminders[i];
                    final today = DateTime.now();
                    final isDueSoon = r.nextDate.difference(today).inDays <= 3;
                    final badgeColor = !r.active
                        ? cs.textMuted
                        : (isDueSoon ? AppColors.riskOrange : cs.primary);
                    final fg = cs.statusFg(badgeColor);
                    final bg = cs.statusBg(fg, badgeColor.withValues(alpha: 0.14));

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: cs.cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: cs.border, width: cs.borderWidth),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: bg,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  r.active ? _countdownLabel(r.nextDate) : 'Selesai',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: fg,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                r.category.label,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: cs.textSecondary,
                                ),
                              ),
                              const Spacer(),
                              if (r.intervalMonths > 0)
                                Text(
                                  'Tiap ${r.intervalMonths} bln',
                                  style: TextStyle(fontSize: 11.5, color: cs.textMuted),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            r.title,
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: cs.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(r.nextDate) +
                                (r.location != null ? ' • ${r.location}' : ''),
                            style: TextStyle(fontSize: 12.5, color: cs.textSecondary),
                          ),
                          if (r.notes != null && r.notes!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              r.notes!,
                              style: TextStyle(fontSize: 12, color: cs.textMuted),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (r.active)
                                TextButton.icon(
                                  onPressed: () => _markCompleted(r),
                                  icon: const Icon(Icons.check_circle_outline, size: 16),
                                  label: Text(
                                    r.intervalMonths > 0 ? 'Selesai & Geser' : 'Selesai',
                                  ),
                                ),
                              TextButton(
                                onPressed: () => _openForm(editing: r),
                                child: const Text('Ubah'),
                              ),
                              TextButton(
                                onPressed: () => _deleteReminder(r),
                                style: TextButton.styleFrom(
                                  foregroundColor: cs.statusFg(AppColors.highRed),
                                ),
                                child: const Text('Hapus'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
          child: FilledButton.icon(
            onPressed: () => _openForm(),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Tambah Jadwal Kontrol / Cek Lab'),
          ),
        ),
      ),
    );
  }
}
