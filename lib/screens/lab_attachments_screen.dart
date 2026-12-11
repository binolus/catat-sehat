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
      final rows = lab.toSummaryRows();
      if (bp != null) {
        rows.insert(
          0,
          (
            'Tekanan Darah',
            '${bp.systolic}/${bp.diastolic} mmHg${bp.pulse != null ? ' (Nadi ${bp.pulse})' : ''}',
          ),
        );
      }
      if (!viewerCtx.mounted) return;
      await showDialog<void>(
        context: viewerCtx,
        builder: (dCtx) {
          final dcs = dCtx.cs;
          return AlertDialog(
            title: const Text('Hasil Baca Foto (OCR Offline)'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Periksa kembali angka di bawah ini dengan lembar asli sebelum dicatat:',
                    style: TextStyle(fontSize: 12.2, color: dcs.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  if (rows.isEmpty)
                    Text(
                      'Tidak ada angka metrik lab/tensi yang terdeteksi otomatis.',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: dcs.textPrimary,
                      ),
                    )
                  else
                    for (final r in rows)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              r.$1,
                              style: TextStyle(
                                fontSize: 13,
                                color: dcs.textSecondary,
                              ),
                            ),
                            Text(
                              r.$2,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: dcs.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dCtx),
                child: const Text('Tutup'),
              ),
            ],
          );
        },
      );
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
