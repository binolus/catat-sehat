import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../data/database_helper.dart';
import '../data/ocr_health_parser.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';

class LabAttachmentsScreen extends StatefulWidget {
  const LabAttachmentsScreen({super.key});

  @override
  State<LabAttachmentsScreen> createState() => _LabAttachmentsScreenState();
}

class _LabAttachmentsScreenState extends State<LabAttachmentsScreen> {
  List<LabAttachment> _items = [];
  AttachmentCategory? _filter;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final rows = await DatabaseHelper.instance.getLabAttachments();
    if (!mounted) return;
    setState(() {
      _items = rows;
      _loading = false;
    });
  }

  Future<void> _addAttachment(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 78,
      );
      if (picked == null || !mounted) return;

      final titleCtrl = TextEditingController();
      final notesCtrl = TextEditingController();
      AttachmentCategory category = AttachmentCategory.lab;
      DateTime recordedAt = DateTime.now();

      final confirmed = await showModalBottomSheet<bool>(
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
                      'Simpan Lampiran Foto (Lokal)',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: cs.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(
                        File(picked.path),
                        height: 150,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Judul Lampiran',
                        hintText: 'Contoh: Hasil Lab Prodia Desember',
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<AttachmentCategory>(
                      initialValue: category,
                      decoration: const InputDecoration(labelText: 'Kategori'),
                      items: AttachmentCategory.values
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
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Catatan (Opsional)',
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Simpan ke Penyimpanan Aplikasi'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );

      final titleText = titleCtrl.text.trim();
      final notesText = notesCtrl.text.trim();
      titleCtrl.dispose();
      notesCtrl.dispose();
      if (confirmed != true) return;

      final appDir = await getApplicationSupportDirectory();
      final attachDir = Directory(p.join(appDir.path, 'attachments'));
      if (!attachDir.existsSync()) {
        attachDir.createSync(recursive: true);
      }
      final ext = p.extension(picked.path).isEmpty ? '.jpg' : p.extension(picked.path);
      final targetPath = p.join(
        attachDir.path,
        'attach_${DateTime.now().millisecondsSinceEpoch}$ext',
      );
      await File(picked.path).copy(targetPath);

      await DatabaseHelper.instance.insertLabAttachment(
        LabAttachment(
          title: titleText.isEmpty ? category.label : titleText,
          category: category,
          filePath: targetPath,
          recordedAt: recordedAt,
          notes: notesText.isEmpty ? null : notesText,
        ),
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Foto tersimpan lokal di dalam aplikasi.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan foto: $e')),
      );
    }
  }

  Future<void> _deleteAttachment(LabAttachment item) async {
    if (item.id == null) return;
    await DatabaseHelper.instance.deleteLabAttachment(item.id!);
    try {
      final f = File(item.filePath);
      if (f.existsSync()) await f.delete();
    } catch (_) {}
    await _load();
  }

  Future<void> _scanAttachmentOcr(BuildContext viewerCtx, LabAttachment item) async {
    try {
      final rawText = await OcrService.recognizeTextFromFile(item.filePath);
      final lab = OcrHealthParser.parseLabText(rawText);
      final bp = OcrHealthParser.parseBloodPressure(rawText);
      if (!viewerCtx.mounted) return;

      if (lab.isEmpty && bp == null) {
        await showDialog<void>(
          context: viewerCtx,
          builder: (dCtx) => AlertDialog(
            title: const Text('Hasil Baca Foto (OCR Offline)'),
            content: const Text(
              'Tidak ada angka metrik lab atau tensi yang terdeteksi otomatis dari foto ini.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dCtx),
                child: const Text('Tutup'),
              ),
            ],
          ),
        );
        return;
      }

      bool saveBp = bp != null;
      final sysCtrl = TextEditingController(text: bp != null ? '${bp.systolic}' : '');
      final diaCtrl = TextEditingController(text: bp != null ? '${bp.diastolic}' : '');
      final hrCtrl = TextEditingController(text: bp?.pulse != null ? '${bp!.pulse}' : '');

      bool saveBs = lab.bloodSugar != null;
      final bsCtrl = TextEditingController(
        text: lab.bloodSugar != null ? lab.bloodSugar!.toStringAsFixed(0) : '',
      );

      bool saveHba1c = lab.hba1c != null;
      final hba1cCtrl = TextEditingController(
        text: lab.hba1c != null ? lab.hba1c!.toStringAsFixed(1) : '',
      );

      bool saveChol = lab.totalCholesterol != null;
      final cholTotalCtrl = TextEditingController(
        text: lab.totalCholesterol != null ? lab.totalCholesterol!.toStringAsFixed(0) : '',
      );
      final ldlCtrl = TextEditingController(
        text: lab.ldl != null ? lab.ldl!.toStringAsFixed(0) : '',
      );
      final hdlCtrl = TextEditingController(
        text: lab.hdl != null ? lab.hdl!.toStringAsFixed(0) : '',
      );
      final tgCtrl = TextEditingController(
        text: lab.triglycerides != null ? lab.triglycerides!.toStringAsFixed(0) : '',
      );

      bool saveUric = lab.uricAcid != null;
      final uricCtrl = TextEditingController(
        text: lab.uricAcid != null ? lab.uricAcid!.toStringAsFixed(1) : '',
      );

      bool saveLiver = lab.sgot != null || lab.sgpt != null;
      final sgotCtrl = TextEditingController(
        text: lab.sgot != null ? lab.sgot!.toStringAsFixed(0) : '',
      );
      final sgptCtrl = TextEditingController(
        text: lab.sgpt != null ? lab.sgpt!.toStringAsFixed(0) : '',
      );

      bool saveKidney = lab.creatinine != null;
      final creatCtrl = TextEditingController(
        text: lab.creatinine != null ? lab.creatinine!.toStringAsFixed(2) : '',
      );

      double? parseNum(TextEditingController c) {
        final t = c.text.trim().replaceAll(',', '.');
        return t.isEmpty ? null : double.tryParse(t);
      }

      int? parseInt(TextEditingController c) {
        final t = c.text.trim();
        return t.isEmpty ? null : int.tryParse(t);
      }

      final savedCount = await showModalBottomSheet<int>(
        context: viewerCtx,
        isScrollControlled: true,
        backgroundColor: viewerCtx.cs.sheetBg,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
        builder: (sCtx) => StatefulBuilder(
          builder: (sCtx, setSheetState) {
            final scs = sCtx.cs;
            return Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                14,
                18,
                MediaQuery.viewInsetsOf(sCtx).bottom + 18,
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
                          color: scs.dragHandle,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Konfirmasi Hasil Baca Foto (OCR)',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: scs.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Periksa dan edit angka jika ada yang kurang tepat, lalu centang metrik yang ingin langsung disimpan.',
                      style: TextStyle(fontSize: 12.2, color: scs.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    if (bp != null) ...[
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: saveBp,
                        onChanged: (v) => setSheetState(() => saveBp = v ?? false),
                        title: const Text('Tekanan Darah (mmHg)'),
                      ),
                      if (saveBp)
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: sysCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: 'Sistolik'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: diaCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: 'Diastolik'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: hrCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(labelText: 'Nadi'),
                              ),
                            ),
                          ],
                        ),
                    ],
                    if (lab.bloodSugar != null) ...[
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: saveBs,
                        onChanged: (v) => setSheetState(() => saveBs = v ?? false),
                        title: const Text('Gula Darah (mg/dL)'),
                      ),
                      if (saveBs)
                        TextField(
                          controller: bsCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Gula Darah',
                            suffixText: 'mg/dL',
                          ),
                        ),
                    ],
                    if (lab.hba1c != null) ...[
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: saveHba1c,
                        onChanged: (v) => setSheetState(() => saveHba1c = v ?? false),
                        title: const Text('HbA1c (%)'),
                      ),
                      if (saveHba1c)
                        TextField(
                          controller: hba1cCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'HbA1c',
                            suffixText: '%',
                          ),
                        ),
                    ],
                    if (lab.totalCholesterol != null) ...[
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: saveChol,
                        onChanged: (v) => setSheetState(() => saveChol = v ?? false),
                        title: const Text('Kolesterol (mg/dL)'),
                      ),
                      if (saveChol)
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: cholTotalCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(labelText: 'Total'),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: TextField(
                                controller: ldlCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(labelText: 'LDL'),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: TextField(
                                controller: hdlCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(labelText: 'HDL'),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: TextField(
                                controller: tgCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(labelText: 'TG'),
                              ),
                            ),
                          ],
                        ),
                    ],
                    if (lab.uricAcid != null) ...[
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: saveUric,
                        onChanged: (v) => setSheetState(() => saveUric = v ?? false),
                        title: const Text('Asam Urat (mg/dL)'),
                      ),
                      if (saveUric)
                        TextField(
                          controller: uricCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Asam Urat',
                            suffixText: 'mg/dL',
                          ),
                        ),
                    ],
                    if (lab.sgot != null || lab.sgpt != null) ...[
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: saveLiver,
                        onChanged: (v) => setSheetState(() => saveLiver = v ?? false),
                        title: const Text('Fungsi Hati (SGOT / SGPT)'),
                      ),
                      if (saveLiver)
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: sgotCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(labelText: 'SGOT (U/L)'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: sgptCtrl,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: const InputDecoration(labelText: 'SGPT (U/L)'),
                              ),
                            ),
                          ],
                        ),
                    ],
                    if (lab.creatinine != null) ...[
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: saveKidney,
                        onChanged: (v) => setSheetState(() => saveKidney = v ?? false),
                        title: const Text('Fungsi Ginjal (Kreatinin)'),
                      ),
                      if (saveKidney)
                        TextField(
                          controller: creatCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(
                            labelText: 'Kreatinin',
                            suffixText: 'mg/dL',
                          ),
                        ),
                    ],
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () async {
                        final db = DatabaseHelper.instance;
                        final ts = item.recordedAt;
                        const note = 'Hasil baca foto (OCR)';
                        int count = 0;

                        if (saveBp) {
                          final s = parseInt(sysCtrl);
                          final d = parseInt(diaCtrl);
                          final h = parseInt(hrCtrl);
                          if (s != null && d != null && s > d) {
                            await db.insertBloodPressure(
                              BloodPressureRecord(
                                systolic: s,
                                diastolic: d,
                                heartRate: h,
                                recordedAt: ts,
                                notes: note,
                              ),
                            );
                            count++;
                          }
                        }
                        if (saveBs) {
                          final v = parseNum(bsCtrl);
                          if (v != null && v > 0) {
                            await db.insertBloodSugar(
                              BloodSugarRecord(
                                valueMgDl: v,
                                type: BloodSugarType.puasa,
                                recordedAt: ts,
                                notes: note,
                              ),
                            );
                            count++;
                          }
                        }
                        if (saveHba1c) {
                          final v = parseNum(hba1cCtrl);
                          if (v != null && v > 0) {
                            await db.insertHba1c(
                              Hba1cRecord(
                                valuePercent: v,
                                recordedAt: ts,
                                notes: note,
                              ),
                            );
                            count++;
                          }
                        }
                        if (saveChol) {
                          final total = parseNum(cholTotalCtrl);
                          if (total != null && total > 0) {
                            await db.insertCholesterol(
                              CholesterolRecord(
                                totalMgDl: total,
                                ldlMgDl: parseNum(ldlCtrl),
                                hdlMgDl: parseNum(hdlCtrl),
                                triglyceridesMgDl: parseNum(tgCtrl),
                                recordedAt: ts,
                                notes: note,
                              ),
                            );
                            count++;
                          }
                        }
                        if (saveUric) {
                          final v = parseNum(uricCtrl);
                          if (v != null && v > 0) {
                            await db.insertUricAcid(
                              UricAcidRecord(
                                valueMgDl: v,
                                recordedAt: ts,
                                notes: note,
                              ),
                            );
                            count++;
                          }
                        }
                        if (saveLiver) {
                          final sgot = parseNum(sgotCtrl);
                          final sgpt = parseNum(sgptCtrl);
                          if (sgot != null || sgpt != null) {
                            await db.insertLiver(
                              LiverRecord(
                                sgot: sgot,
                                sgpt: sgpt,
                                recordedAt: ts,
                                notes: note,
                              ),
                            );
                            count++;
                          }
                        }
                        if (saveKidney) {
                          final creat = parseNum(creatCtrl);
                          if (creat != null && creat > 0) {
                            await db.insertKidney(
                              KidneyRecord(
                                creatinine: creat,
                                recordedAt: ts,
                                notes: note,
                              ),
                            );
                            count++;
                          }
                        }

                        if (sCtx.mounted) Navigator.pop(sCtx, count);
                      },
                      icon: const Icon(Icons.save_outlined, size: 18),
                      label: const Text('Simpan ke Catatan'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );

      sysCtrl.dispose();
      diaCtrl.dispose();
      hrCtrl.dispose();
      bsCtrl.dispose();
      hba1cCtrl.dispose();
      cholTotalCtrl.dispose();
      ldlCtrl.dispose();
      hdlCtrl.dispose();
      tgCtrl.dispose();
      uricCtrl.dispose();
      sgotCtrl.dispose();
      sgptCtrl.dispose();
      creatCtrl.dispose();

      if (savedCount != null && savedCount > 0 && viewerCtx.mounted) {
        ScaffoldMessenger.of(viewerCtx).showSnackBar(
          SnackBar(
            content: Text(
              '$savedCount catatan berhasil disimpan dari hasil baca foto.',
            ),
          ),
        );
      }
    } catch (e) {
      if (!viewerCtx.mounted) return;
      ScaffoldMessenger.of(viewerCtx).showSnackBar(
        SnackBar(content: Text('Gagal membaca angka dari foto: $e')),
      );
    }
  }

  void _openViewer(LabAttachment item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(item.title),
            actions: [
              TextButton.icon(
                onPressed: () => _scanAttachmentOcr(ctx, item),
                icon: const Icon(
                  Icons.document_scanner_outlined,
                  color: Colors.white,
                  size: 18,
                ),
                label: const Text(
                  'Baca Angka',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          body: Center(
            child: File(item.filePath).existsSync()
                ? InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 4.5,
                    child: Image.file(File(item.filePath)),
                  )
                : const Text(
                    'File foto tidak ditemukan di perangkat.',
                    style: TextStyle(color: Colors.white70),
                  ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final filtered = _filter == null
        ? _items
        : _items.where((e) => e.category == _filter).toList();

    return Scaffold(
      backgroundColor: cs.pageBg,
      appBar: AppBar(title: const Text('Foto Lembar Lab & Resep')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('Semua'),
                        selected: _filter == null,
                        onSelected: (_) => setState(() => _filter = null),
                      ),
                      const SizedBox(width: 8),
                      for (final c in AttachmentCategory.values) ...[
                        ChoiceChip(
                          label: Text(c.label),
                          selected: _filter == c,
                          onSelected: (_) => setState(() => _filter = c),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: filtered.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.photo_library_outlined,
                                    size: 48, color: cs.textMuted),
                                const SizedBox(height: 12),
                                Text(
                                  'Belum ada lampiran foto lab atau resep',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: cs.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Foto disimpan terkompresi di penyimpanan internal aplikasi tanpa memenuhi galeri utama HP.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: cs.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 100),
                          itemCount: filtered.length,
                          itemBuilder: (ctx, i) {
                            final item = filtered[i];
                            final exists = File(item.filePath).existsSync();
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: cs.cardBg,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: cs.border,
                                  width: cs.borderWidth,
                                ),
                              ),
                              child: ListTile(
                                onTap: () => _openViewer(item),
                                contentPadding: const EdgeInsets.all(10),
                                leading: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: exists
                                      ? Image.file(
                                          File(item.filePath),
                                          width: 56,
                                          height: 56,
                                          fit: BoxFit.cover,
                                        )
                                      : Container(
                                          width: 56,
                                          height: 56,
                                          color: cs.surfaceAlt,
                                          child: Icon(
                                            Icons.broken_image_outlined,
                                            color: cs.textMuted,
                                          ),
                                        ),
                                ),
                                title: Text(
                                  item.title,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14.5,
                                    color: cs.textPrimary,
                                  ),
                                ),
                                subtitle: Text(
                                  '${item.category.label} • ${DateFormat('d MMM yyyy', 'id_ID').format(item.recordedAt)}'
                                  '${item.notes != null ? '\n${item.notes}' : ''}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: cs.textSecondary,
                                  ),
                                ),
                                trailing: IconButton(
                                  tooltip: 'Hapus lampiran',
                                  onPressed: () => _deleteAttachment(item),
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    color: cs.statusFg(AppColors.highRed),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _addAttachment(ImageSource.gallery),
                  icon: const Icon(Icons.photo_outlined, size: 18),
                  label: const Text('Dari Galeri'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _addAttachment(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt_outlined, size: 18),
                  label: const Text('Ambil Foto'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
