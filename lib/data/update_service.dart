import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/release_notes_view.dart';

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

class _ActiveAndroidDownload {
  final int downloadId;
  final String version;
  final String filePath;

  const _ActiveAndroidDownload({
    required this.downloadId,
    required this.version,
    required this.filePath,
  });
}

class UpdateService {
  static const String githubRepo = 'binolus/catat-sehat';
  static const String _channelName = 'id.catatsehat/updater';
  static const MethodChannel _channel = MethodChannel(_channelName);

  static _ActiveAndroidDownload? _activeDownload;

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

  /// Deletes leftover update APK files from previous updates. Called on app
  /// startup and after a successful install, so no stale APKs pile up in
  /// external storage.
  static Future<void> cleanupOldApks({String? keepFileName}) async {
    if (!Platform.isAndroid) return;
    try {
      final dir = Directory(
        p.join(
          (await getApplicationSupportDirectory()).parent.path,
          'files',
          'Download',
        ),
      );
      if (!dir.existsSync()) return;
      for (final f in dir.listSync()) {
        if (f is! File) continue;
        final name = p.basename(f.path).toLowerCase();
        if (!name.endsWith('.apk')) continue;
        if (keepFileName != null && name == keepFileName.toLowerCase()) continue;
        try {
          await f.delete();
        } catch (_) {}
      }
    } catch (_) {}
  }

  static Future<String> getCurrentVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return info.version;
    } catch (_) {
      return '1.2.0';
    }
  }

  static Future<List<String>> getSupportedAbis() async {
    if (!Platform.isAndroid) return const [];
    try {
      final raw = await _channel.invokeListMethod<String>('getSupportedAbis');
      return raw ?? const [];
    } catch (_) {
      return const [];
    }
  }

  static bool _matchesAbi(String lowerName, String abi) {
    final a = abi.toLowerCase();
    if (a == 'arm64-v8a' || a == 'arm64') {
      return lowerName.contains('arm64');
    }
    if (a == 'armeabi-v7a') {
      return lowerName.contains('armeabi-v7a') || lowerName.contains('armv7');
    }
    if (a == 'x86_64') {
      return lowerName.contains('x86_64');
    }
    if (a == 'x86') {
      return lowerName.contains('x86') && !lowerName.contains('x86_64');
    }
    return lowerName.contains(a);
  }

  static bool _isUniversalApkName(String lowerName) {
    if (lowerName.contains('universal')) return true;
    return !lowerName.contains('arm64') &&
        !lowerName.contains('armeabi') &&
        !lowerName.contains('armv7') &&
        !lowerName.contains('x86');
  }

  /// Selects the smallest compatible `.apk` asset for [supportedAbis],
  /// preferring exact ABI match (e.g. `arm64-v8a`), then `universal`, then fallback.
  static Map<String, dynamic>? selectBestApkAsset(
    List<Map<String, dynamic>> assets,
    List<String> supportedAbis,
  ) {
    final apks = assets.where((asset) {
      final name = (asset['name'] as String? ?? '').toLowerCase();
      final url = asset['browser_download_url'] as String?;
      return name.endsWith('.apk') && url != null && url.isNotEmpty;
    }).toList();
    if (apks.isEmpty) return null;

    for (final abi in supportedAbis) {
      for (final asset in apks) {
        final lower = (asset['name'] as String).toLowerCase();
        if (_matchesAbi(lower, abi)) return asset;
      }
    }

    for (final asset in apks) {
      final lower = (asset['name'] as String).toLowerCase();
      if (_isUniversalApkName(lower)) return asset;
    }

    return apks.first;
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

      // Pick best compatible .apk asset based on Android CPU ABI (arm64-v8a -> universal fallback)
      final supportedAbis = await getSupportedAbis();
      final assets = (json['assets'] as List?)
              ?.whereType<Map>()
              .map((m) => Map<String, dynamic>.from(m))
              .toList() ??
          const <Map<String, dynamic>>[];
      final bestAsset = selectBestApkAsset(assets, supportedAbis);
      final apkUrl = bestAsset?['browser_download_url'] as String?;
      final apkName = bestAsset?['name'] as String?;
      final apkSize = (bestAsset?['size'] as num?)?.toInt();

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

  /// Downloads APK using Android system DownloadManager (survives background/Home)
  /// or HttpClient fallback on desktop.
  static Future<String> downloadApk(
    UpdateInfo info, {
    void Function(double progress, String statusText)? onProgress,
  }) async {
    final url = info.apkDownloadUrl;
    if (url == null || url.isEmpty) {
      throw const UpdateException(
        'File APK tidak ditemukan pada rilis GitHub ini.',
      );
    }

    if (Platform.isAndroid) {
      return _downloadViaAndroidManager(info, onProgress: onProgress);
    }
    return _downloadViaHttpClient(info, onProgress: onProgress);
  }

  static Future<String> _downloadViaAndroidManager(
    UpdateInfo info, {
    void Function(double progress, String statusText)? onProgress,
  }) async {
    final safeVer = info.latestVersion.replaceAll(RegExp(r'[^0-9A-Za-z._-]'), '_');
    final fileName = 'catat_sehat_$safeVer.apk';

    // Reuse an already-running or already-finished download for the same version
    _ActiveAndroidDownload? current = _activeDownload;
    if (current != null && current.version == info.latestVersion) {
      try {
        final st = await _channel.invokeMapMethod<String, dynamic>(
          'getDownloadStatus',
          {'downloadId': current.downloadId},
        );
        final state = st?['status'] as String? ?? 'unknown';
        if (state == 'successful' && File(current.filePath).existsSync()) {
          onProgress?.call(1.0, 'Unduhan selesai. Membuka installer...');
          return current.filePath;
        }
        if (state != 'pending' && state != 'running' && state != 'paused') {
          _activeDownload = null;
          current = null;
        }
      } catch (_) {
        _activeDownload = null;
        current = null;
      }
    }

    if (current == null) {
      try {
        final started = await _channel.invokeMapMethod<String, dynamic>(
          'startDownload',
          {
            'url': info.apkDownloadUrl,
            'fileName': fileName,
            'title': 'Catat Sehat v${info.latestVersion}',
            'description': 'Mengunduh pembaruan aplikasi...',
          },
        );
        final dlId = (started?['downloadId'] as num?)?.toInt();
        final dlPath = started?['filePath'] as String?;
        if (dlId == null || dlId <= 0 || dlPath == null || dlPath.isEmpty) {
          throw const UpdateException('Gagal memulai layanan unduhan Android.');
        }
        current = _ActiveAndroidDownload(
          downloadId: dlId,
          version: info.latestVersion,
          filePath: dlPath,
        );
        _activeDownload = current;
      } on PlatformException catch (e) {
        throw UpdateException(
          e.message ?? 'Gagal memulai unduhan di latar belakang.',
        );
      }
    }

    final expectedTotal = info.apkSizeBytes ?? 0;

    while (true) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      Map<String, dynamic>? st;
      try {
        st = await _channel.invokeMapMethod<String, dynamic>(
          'getDownloadStatus',
          {'downloadId': current.downloadId},
        );
      } on PlatformException catch (e) {
        throw UpdateException(e.message ?? 'Gagal memeriksa status unduhan.');
      }

      final status = st?['status'] as String? ?? 'unknown';
      final downloaded = (st?['downloadedBytes'] as num?)?.toInt() ?? 0;
      final reportedTotal = (st?['totalBytes'] as num?)?.toInt() ?? 0;
      final total = reportedTotal > 0 ? reportedTotal : expectedTotal;
      final ratio = total > 0 ? (downloaded / total).clamp(0.0, 1.0) : 0.0;

      if (status == 'successful') {
        onProgress?.call(1.0, 'Unduhan selesai. Membuka installer...');
        if (!File(current.filePath).existsSync()) {
          _activeDownload = null;
          throw const UpdateException(
            'File APK selesai diunduh tetapi tidak ditemukan. Coba unduh ulang.',
          );
        }
        return current.filePath;
      }

      if (status == 'failed') {
        _activeDownload = null;
        throw const UpdateException(
          'Unduhan APK gagal. Periksa koneksi internet lalu coba lagi.',
        );
      }

      if (status == 'unknown') {
        _activeDownload = null;
        throw const UpdateException('Unduhan dibatalkan oleh sistem.');
      }

      if (status == 'paused') {
        onProgress?.call(
          ratio,
          'Unduhan dijeda — menunggu koneksi stabil... ${(ratio * 100).round()}%',
        );
      } else if (status == 'pending') {
        onProgress?.call(0.0, 'Menyiapkan unduhan di latar belakang...');
      } else {
        final pct = (ratio * 100).round();
        final dlStr = formatBytes(downloaded);
        final totStr = total > 0 ? ' / ${formatBytes(total)}' : '';
        onProgress?.call(
          ratio,
          total > 0
              ? 'Mengunduh APK... $pct% ($dlStr$totStr)'
              : 'Mengunduh APK... $dlStr',
        );
      }
    }
  }

  static Future<String> _downloadViaHttpClient(
    UpdateInfo info, {
    void Function(double progress, String statusText)? onProgress,
  }) async {
    final cacheDir = await getTemporaryDirectory();
    final safeVer = info.latestVersion.replaceAll(RegExp(r'[^0-9A-Za-z._-]'), '_');
    final targetPath = p.join(cacheDir.path, 'catat_sehat_$safeVer.apk');
    final file = File(targetPath);
    if (file.existsSync()) {
      await file.delete();
    }

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
    try {
      final req = await client.getUrl(Uri.parse(info.apkDownloadUrl!));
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
          final ratio = (received / total).clamp(0.0, 1.0);
          onProgress(ratio, 'Mengunduh APK... ${(ratio * 100).round()}%');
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

  static bool hasOngoingDownloadFor(String version) {
    return _activeDownload != null && _activeDownload!.version == version;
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

/// Interactive modal bottom sheet for reviewing formatted release notes,
/// downloading APK via Android DownloadManager, and triggering install.
Future<void> showUpdateDialogSheet(
  BuildContext context,
  UpdateInfo info,
) async {
  double progress = 0;
  bool downloading = false;
  String? statusText;
  String? errorText;
  bool autoResumeTriggered = false;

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

        Future<void> startOrResumeDownload() async {
          if (downloading) return;
          setModalState(() {
            downloading = true;
            progress = 0;
            errorText = null;
            statusText = 'Menyiapkan unduhan...';
          });
          try {
            final path = await UpdateService.downloadApk(
              info,
              onProgress: (p, msg) {
                if (!ctx.mounted) return;
                setModalState(() {
                  progress = p;
                  statusText = msg;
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
        }

        // If user closed & reopened sheet while DownloadManager is still running, attach automatically
        if (!autoResumeTriggered &&
            UpdateService.hasOngoingDownloadFor(info.latestVersion)) {
          autoResumeTriggered = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (ctx.mounted) startOrResumeDownload();
          });
        }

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
                    constraints: const BoxConstraints(maxHeight: 240),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: pcs.surfaceAlt,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: pcs.border,
                        width: pcs.borderWidth,
                      ),
                    ),
                    child: SingleChildScrollView(
                      child: ReleaseNotesView(
                        markdown: info.releaseNotes,
                        hideTechnicalSection: true,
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
                      fontSize: 12.2,
                      fontWeight: FontWeight.w600,
                      color: pcs.textPrimary,
                    ),
                  ),
                  if (Platform.isAndroid) ...[
                    const SizedBox(height: 3),
                    Text(
                      'Unduhan berjalan di latar belakang Android. Aman bila keluar sebentar ke beranda.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.2,
                        color: pcs.textMuted,
                      ),
                    ),
                  ],
                ],
                if (errorText != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: pcs.statusBg(
                        pcs.statusFg(AppColors.highRed),
                        const Color(0xFFFFEBEE),
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      errorText!,
                      style: TextStyle(
                        fontSize: 12.2,
                        color: pcs.statusFg(AppColors.highRed),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                if (info.apkDownloadUrl != null)
                  FilledButton.icon(
                    onPressed: downloading ? null : startOrResumeDownload,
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
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    downloading ? 'Sembunyikan (Lanjut di Latar)' : 'Nanti Saja',
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
