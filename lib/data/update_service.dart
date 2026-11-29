import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../theme/app_theme.dart';

class UpdateException implements Exception {
  final String message;
  const UpdateException(this.message);

  @override
  String toString() => message;
}

class UpdateInfo {
  final String currentVersion;
  final String latestVersion;
  final String tagName;
  final String releaseName;
  final String releaseNotes;
  final String? apkDownloadUrl;
  final String? apkFileName;
  final int? apkSizeBytes;
  final String htmlUrl;
  final bool hasUpdate;
  final bool noReleasePublishedYet;

  const UpdateInfo({
    required this.currentVersion,
    required this.latestVersion,
    required this.tagName,
    required this.releaseName,
    required this.releaseNotes,
    this.apkDownloadUrl,
    this.apkFileName,
    this.apkSizeBytes,
    required this.htmlUrl,
    required this.hasUpdate,
    this.noReleasePublishedYet = false,
  });
}

class UpdateService {
  static const String githubRepo = 'binolus/catat-sehat';
  static const String _channelName = 'id.catatsehat/updater';
  static const MethodChannel _channel = MethodChannel(_channelName);

  /// Parses semantic version strings like "v1.2.3", "1.2.3+4", "1.2.3-beta.1".
  static List<int> _parseVersionParts(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'^[vV]'), '');
    final core = cleaned.split('+').first.split('-').first;
    final parts = core.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    while (parts.length < 3) {
      parts.add(0);
    }
    return parts.take(3).toList();
  }

  /// Returns > 0 if [latest] is newer than [current], 0 if equal, < 0 if older.
  static int compareVersions(String current, String latest) {
    final cur = _parseVersionParts(current);
    final lat = _parseVersionParts(latest);
    for (int i = 0; i < 3; i++) {
      if (lat[i] != cur[i]) return lat[i] - cur[i];
    }
    return 0;
  }

  static Future<String> getCurrentVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return info.version;
    } catch (_) {
      return '1.0.0';
    }
  }

  /// Checks GitHub Releases (`releases/latest`) for a newer APK version.
  static Future<UpdateInfo> checkForUpdate() async {
    final currentVersion = await getCurrentVersion();
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 12);

    try {
      final uri = Uri.parse(
        'https://api.github.com/repos/$githubRepo/releases/latest',
      );
      final req = await client.getUrl(uri);
      req.headers.set('Accept', 'application/vnd.github+json');
      req.headers.set('User-Agent', 'CatatSehat/$currentVersion');
      final res = await req.close().timeout(const Duration(seconds: 15));

      if (res.statusCode == 404) {
        return UpdateInfo(
          currentVersion: currentVersion,
          latestVersion: currentVersion,
          tagName: 'v$currentVersion',
          releaseName: 'v$currentVersion',
          releaseNotes: '',
          htmlUrl: 'https://github.com/$githubRepo/releases',
          hasUpdate: false,
          noReleasePublishedYet: true,
        );
      }

      if (res.statusCode != 200) {
        throw UpdateException(
          'Gagal memeriksa pembaruan (HTTP ${res.statusCode}).',
        );
      }

      final body = await res.transform(utf8.decoder).join();
      final json = jsonDecode(body);
      if (json is! Map<String, dynamic>) {
        throw const UpdateException('Respons GitHub tidak valid.');
      }

      final tag = (json['tag_name'] as String? ?? '').trim();
      final latestVersion = tag.replaceFirst(RegExp(r'^[vV]'), '');
      final name = (json['name'] as String?)?.trim();
      final notes = (json['body'] as String?)?.trim() ?? '';
      final htmlUrl = (json['html_url'] as String?) ??
          'https://github.com/$githubRepo/releases';

      // Pick best .apk asset (prefer arm64 or universal, fallback to any .apk)
      String? apkUrl;
      String? apkName;
      int? apkSize;
      final assets = (json['assets'] as List?)?.whereType<Map>() ?? const [];
      for (final asset in assets) {
        final aName = (asset['name'] as String? ?? '');
        if (!aName.toLowerCase().endsWith('.apk')) continue;
        final url = asset['browser_download_url'] as String?;
        if (url == null) continue;
        final lower = aName.toLowerCase();
        final isPreferred = !lower.contains('armeabi') && !lower.contains('x86');
        if (apkUrl == null || isPreferred) {
          apkUrl = url;
          apkName = aName;
          apkSize = (asset['size'] as num?)?.toInt();
          if (isPreferred) break;
        }
      }

      final hasUpdate = latestVersion.isNotEmpty &&
          compareVersions(currentVersion, latestVersion) > 0;

      return UpdateInfo(
        currentVersion: currentVersion,
        latestVersion: latestVersion.isEmpty ? currentVersion : latestVersion,
        tagName: tag.isEmpty ? 'v$currentVersion' : tag,
        releaseName: (name == null || name.isEmpty) ? tag : name,
        releaseNotes: notes,
        apkDownloadUrl: apkUrl,
        apkFileName: apkName,
        apkSizeBytes: apkSize,
        htmlUrl: htmlUrl,
        hasUpdate: hasUpdate,
      );
    } on SocketException {
      throw const UpdateException(
        'Tidak ada koneksi internet untuk mengecek pembaruan.',
      );
    } on UpdateException {
      rethrow;
    } catch (e) {
      throw UpdateException('Gagal mengecek pembaruan: $e');
    } finally {
      client.close(force: true);
    }
  }

  /// Downloads the APK to temp cache directory with progress (0.0 .. 1.0).
  static Future<String> downloadApk(
    UpdateInfo info, {
    void Function(double progress)? onProgress,
  }) async {
    final url = info.apkDownloadUrl;
    if (url == null || url.isEmpty) {
      throw const UpdateException(
        'File APK tidak ditemukan pada rilis GitHub ini.',
      );
    }

    final cacheDir = await getTemporaryDirectory();
    final safeVer = info.latestVersion.replaceAll(RegExp(r'[^0-9A-Za-z._-]'), '_');
    final targetPath = p.join(cacheDir.path, 'catat_sehat_$safeVer.apk');
    final file = File(targetPath);
    if (file.existsSync()) {
      await file.delete();
    }

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final req = await client.getUrl(Uri.parse(url));
      req.headers.set('User-Agent', 'CatatSehat/${info.currentVersion}');
      final res = await req.close();
      if (res.statusCode != 200) {
        throw UpdateException('Gagal mengunduh APK (HTTP ${res.statusCode}).');
      }

      final total = res.contentLength > 0
          ? res.contentLength
          : (info.apkSizeBytes ?? 0);
      int received = 0;
      final sink = file.openWrite();

      await for (final chunk in res) {
        sink.add(chunk);
        received += chunk.length;
        if (total > 0 && onProgress != null) {
          onProgress((received / total).clamp(0.0, 1.0));
        }
      }
      await sink.flush();
      await sink.close();
      return targetPath;
    } catch (e) {
      if (file.existsSync()) {
        await file.delete();
      }
      if (e is UpdateException) rethrow;
      throw UpdateException('Unduhan APK gagal: $e');
    } finally {
      client.close(force: true);
    }
  }

  /// Launches the Android system package installer via FileProvider.
  static Future<void> installApk(String filePath) async {
    if (!Platform.isAndroid) {
      throw const UpdateException(
        'Pemasangan APK otomatis hanya tersedia di perangkat Android.',
      );
    }
    try {
      await _channel.invokeMethod<bool>('installApk', {'path': filePath});
    } on PlatformException catch (e) {
      throw UpdateException(e.message ?? 'Gagal membuka installer APK.');
    }
  }

  static String formatBytes(int? bytes) {
    if (bytes == null || bytes <= 0) return '';
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}

/// Interactive modal bottom sheet for reviewing changelog, downloading APK, and triggering install.
Future<void> showUpdateDialogSheet(
  BuildContext context,
  UpdateInfo info,
) async {
  double progress = 0;
  bool downloading = false;
  String? statusText;
  String? errorText;

  final cs = context.cs;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: true,
    backgroundColor: cs.sheetBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final pcs = ctx.cs;
        return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: pcs.dragHandle,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: pcs.primary.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      Icons.system_update_rounded,
                      color: pcs.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pembaruan Tersedia',
                          style: TextStyle(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w800,
                            color: pcs.textPrimary,
                          ),
                        ),
                        Text(
                          'v${info.currentVersion} → v${info.latestVersion}'
                          '${info.apkSizeBytes != null ? ' • ${UpdateService.formatBytes(info.apkSizeBytes)}' : ''}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: pcs.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (info.releaseNotes.isNotEmpty)
                Container(
                  constraints: const BoxConstraints(maxHeight: 190),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: pcs.surfaceAlt,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: pcs.border, width: pcs.borderWidth),
                  ),
                  child: SingleChildScrollView(
                    child: Text(
                      info.releaseNotes,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.45,
                        color: pcs.textPrimary,
                      ),
                    ),
                  ),
                ),
              if (downloading) ...[
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: progress > 0 ? progress : null,
                    minHeight: 8,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  statusText ??
                      'Mengunduh APK... ${(progress * 100).round()}%',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: pcs.textSecondary,
                  ),
                ),
              ],
              if (errorText != null) ...[
                const SizedBox(height: 10),
                Text(
                  errorText!,
                  style: TextStyle(
                    fontSize: 12.2,
                    color: pcs.statusFg(AppColors.highRed),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (info.apkDownloadUrl != null)
                FilledButton.icon(
                  onPressed: downloading
                      ? null
                      : () async {
                          setModalState(() {
                            downloading = true;
                            progress = 0;
                            errorText = null;
                            statusText = 'Mengunduh APK...';
                          });
                          try {
                            final path = await UpdateService.downloadApk(
                              info,
                              onProgress: (p) {
                                if (!ctx.mounted) return;
                                setModalState(() {
                                  progress = p;
                                  statusText =
                                      'Mengunduh APK... ${(p * 100).round()}%';
                                });
                              },
                            );
                            if (!ctx.mounted) return;
                            setModalState(() {
                              statusText = 'Membuka installer Android...';
                            });
                            await UpdateService.installApk(path);
                            if (ctx.mounted) Navigator.pop(ctx);
                          } on UpdateException catch (e) {
                            if (!ctx.mounted) return;
                            setModalState(() {
                              downloading = false;
                              errorText = e.message;
                            });
                          }
                        },
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: Text(
                    downloading ? 'Mengunduh...' : 'Unduh & Pasang Pembaruan',
                  ),
                )
              else
                Text(
                  'File APK belum dilampirkan pada rilis ini. Cek ${info.htmlUrl}',
                  style: TextStyle(
                    fontSize: 12.2,
                    color: pcs.textSecondary,
                  ),
                ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: downloading ? null : () => Navigator.pop(ctx),
                child: const Text('Nanti Saja'),
              ),
            ],
          ),
        ),
      );
      },
    ),
  );
}
