import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../theme/app_theme.dart';

class PdfPreviewScreen extends StatefulWidget {
  final Uint8List pdfBytes;
  final String periodLabel;
  final String suggestedFileName;

  const PdfPreviewScreen({
    super.key,
    required this.pdfBytes,
    required this.periodLabel,
    required this.suggestedFileName,
  });

  @override
  State<PdfPreviewScreen> createState() => _PdfPreviewScreenState();
}

class _PdfPreviewScreenState extends State<PdfPreviewScreen> {
  static const MethodChannel _systemChannel = MethodChannel('id.catatsehat/system');

  List<Uint8List> _pageImages = [];
  bool _loading = true;
  bool _saving = false;
  String? _renderError;
  double _zoom = 1.0;

  @override
  void initState() {
    super.initState();
    _renderPages();
  }

  Future<void> _renderPages() async {
    if (!Platform.isAndroid) {
      setState(() {
        _loading = false;
        _renderError = 'Pratinjau halaman PDF tersedia langsung di perangkat Android.';
      });
      return;
    }

    File? tempFile;
    try {
      final tempDir = await getTemporaryDirectory();
      tempFile = File(
        p.join(
          tempDir.path,
          'preview_${DateTime.now().millisecondsSinceEpoch}.pdf',
        ),
      );
      await tempFile.writeAsBytes(widget.pdfBytes, flush: true);

      final raw = await _systemChannel.invokeListMethod<Uint8List>(
        'renderPdfPages',
        {'path': tempFile.path, 'scale': 2.0},
      );
      if (!mounted) return;
      setState(() {
        _pageImages = raw ?? const [];
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _renderError = 'Gagal memuat pratinjau halaman PDF: $e';
      });
    } finally {
      try {
        if (tempFile != null && tempFile.existsSync()) {
          await tempFile.delete();
        }
      } catch (_) {}
    }
  }

  Future<void> _savePdf() async {
    setState(() => _saving = true);
    try {
      final uri = await FilePicker.saveFile(
        dialogTitle: 'Simpan Ringkasan PDF untuk Dokter',
        fileName: widget.suggestedFileName,
        bytes: widget.pdfBytes,
        mimeType: 'application/pdf',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            uri == null
                ? 'Penyimpanan PDF dibatalkan.'
                : 'Ringkasan PDF berhasil disimpan!',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan PDF: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _adjustZoom(double delta) {
    setState(() {
      _zoom = (_zoom + delta).clamp(0.8, 2.0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final kb = (widget.pdfBytes.length / 1024).toStringAsFixed(0);

    return Scaffold(
      backgroundColor: cs.pageBg,
      appBar: AppBar(
        title: const Text('Pratinjau Laporan PDF'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: FilledButton.icon(
              onPressed: _saving ? null : _savePdf,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.teal,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 38),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              icon: const Icon(Icons.save_alt_rounded, size: 17),
              label: Text(_saving ? 'Menyimpan...' : 'Simpan PDF'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: cs.surfaceAlt,
              border: Border(
                bottom: BorderSide(color: cs.border, width: cs.borderWidth),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${widget.periodLabel} • ${_pageImages.isNotEmpty ? '${_pageImages.length} halaman' : '$kb KB'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: cs.textSecondary,
                    ),
                  ),
                ),
                if (_pageImages.isNotEmpty) ...[
                  IconButton(
                    tooltip: 'Perkecil',
                    onPressed: _zoom <= 0.8 ? null : () => _adjustZoom(-0.2),
                    icon: const Icon(Icons.zoom_out_rounded, size: 20),
                    visualDensity: VisualDensity.compact,
                  ),
                  Text(
                    '${(_zoom * 100).round()}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: cs.textPrimary,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Perbesar',
                    onPressed: _zoom >= 2.0 ? null : () => _adjustZoom(0.2),
                    icon: const Icon(Icons.zoom_in_rounded, size: 20),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _pageImages.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.picture_as_pdf_outlined,
                                  size: 48, color: cs.primary),
                              const SizedBox(height: 12),
                              Text(
                                'Laporan PDF Siap ($kb KB)',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: cs.textPrimary,
                                ),
                              ),
                              if (_renderError != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  _renderError!,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: cs.textSecondary,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                onPressed: _saving ? null : _savePdf,
                                icon: const Icon(Icons.save_alt_rounded, size: 18),
                                label: const Text('Simpan PDF Sekarang'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : InteractiveViewer(
                        minScale: 0.8,
                        maxScale: 3.5,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
                          itemCount: _pageImages.length,
                          itemBuilder: (ctx, i) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Text(
                                    'Halaman ${i + 1} dari ${_pageImages.length}',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: cs.textMuted,
                                    ),
                                  ),
                                ),
                                Transform.scale(
                                  scale: _zoom,
                                  alignment: Alignment.topCenter,
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 16),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: cs.border),
                                      boxShadow: cs.cardShadow,
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: Image.memory(
                                      _pageImages[i],
                                      fit: BoxFit.fitWidth,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
