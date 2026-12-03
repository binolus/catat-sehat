import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import '../models/health_models.dart';
import '../theme/app_theme.dart';
import 'database_helper.dart';
import 'notification_service.dart';

class BackupException implements Exception {
  final String message;
  const BackupException(this.message);

  @override
  String toString() => message;
}

class CatatSehatBackupCodec {
  static const List<int> _magic = [0x43, 0x53, 0x42, 0x4B]; // "CSBK"
  static const int _formatVersion = 1;
  static const int _flagPlainGzip = 0x00;
  static const int _flagEncryptedGzip = 0x01;
  static const int _saltLen = 16;
  static const int _nonceLen = 12;
  static const int _macLen = 16;
  static const int _pbkdf2Iterations = 100000;

  static final _aesGcm = AesGcm.with256bits();
  static final _pbkdf2 = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: _pbkdf2Iterations,
    bits: 256,
  );

  static bool _hasMagic(Uint8List bytes) {
    if (bytes.length < 6) return false;
    for (int i = 0; i < 4; i++) {
      if (bytes[i] != _magic[i]) return false;
    }
    return true;
  }

  static bool isEncrypted(Uint8List bytes) {
    if (!_hasMagic(bytes)) return false;
    return bytes[5] == _flagEncryptedGzip;
  }

  static List<int> _randomBytes(int length) {
    final rng = Random.secure();
    return List<int>.generate(length, (_) => rng.nextInt(256));
  }

  /// Encodes backup map into `.catatsehat` binary format (gzipped, optional AES-256-GCM encryption).
  static Future<Uint8List> encode(
    Map<String, dynamic> payload, {
    String? password,
  }) {
    return Isolate.run(() => _encodeWorker(payload, password));
  }

  static Future<Uint8List> _encodeWorker(
    Map<String, dynamic> payload,
    String? password,
  ) async {
    final jsonBytes = utf8.encode(jsonEncode(payload));
    final compressed = gzip.encode(jsonBytes);
    final pwd = password?.trim() ?? '';

    if (pwd.isEmpty) {
      final out = BytesBuilder(copy: false)
        ..add(_magic)
        ..addByte(_formatVersion)
        ..addByte(_flagPlainGzip)
        ..add(compressed);
      return out.toBytes();
    }

    final salt = _randomBytes(_saltLen);
    final nonce = _randomBytes(_nonceLen);
    final secretKey = await _pbkdf2.deriveKeyFromPassword(
      password: pwd,
      nonce: salt,
    );
    final secretBox = await _aesGcm.encrypt(
      compressed,
      secretKey: secretKey,
      nonce: nonce,
    );

    final out = BytesBuilder(copy: false)
      ..add(_magic)
      ..addByte(_formatVersion)
      ..addByte(_flagEncryptedGzip)
      ..add(salt)
      ..add(secretBox.nonce)
      ..add(secretBox.mac.bytes)
      ..add(secretBox.cipherText);
    return out.toBytes();
  }

  /// Decodes `.catatsehat` (plain or AES-256-GCM encrypted) or legacy `.json` backup.
  static Future<Map<String, dynamic>> decode(
    Uint8List bytes, {
    String? password,
  }) {
    return Isolate.run(() => _decodeWorker(bytes, password));
  }

  static Future<Map<String, dynamic>> _decodeWorker(
    Uint8List bytes,
    String? password,
  ) async {
    if (bytes.isEmpty) {
      throw const BackupException('File backup kosong.');
    }

    // Legacy plain JSON support
    if (!_hasMagic(bytes)) {
      try {
        final text = utf8.decode(bytes).trimLeft();
        if (!text.startsWith('{')) {
          throw const BackupException(
            'Format file tidak dikenali. Pilih file .catatsehat yang valid.',
          );
        }
        final decoded = jsonDecode(text);
        if (decoded is! Map<String, dynamic>) {
          throw const BackupException('Isi file backup tidak valid.');
        }
        return decoded;
      } on BackupException {
        rethrow;
      } catch (_) {
        throw const BackupException(
          'Format file tidak dikenali. Pilih file .catatsehat yang valid.',
        );
      }
    }

    final version = bytes[4];
    final flags = bytes[5];
    if (version != _formatVersion) {
      throw BackupException(
        'Versi format backup ($version) belum didukung aplikasi ini.',
      );
    }

    List<int> compressed;
    if (flags == _flagPlainGzip) {
      compressed = bytes.sublist(6);
    } else if (flags == _flagEncryptedGzip) {
      final pwd = password?.trim() ?? '';
      if (pwd.isEmpty) {
        throw const BackupException('Backup ini terkunci. Masukkan kata sandi.');
      }
      const headerLen = 6 + _saltLen + _nonceLen + _macLen;
      if (bytes.length <= headerLen) {
        throw const BackupException('File backup terenkripsi rusak atau terpotong.');
      }
      final salt = bytes.sublist(6, 6 + _saltLen);
      final nonce = bytes.sublist(6 + _saltLen, 6 + _saltLen + _nonceLen);
      final macBytes = bytes.sublist(
        6 + _saltLen + _nonceLen,
        headerLen,
      );
      final cipherText = bytes.sublist(headerLen);

      final secretKey = await _pbkdf2.deriveKeyFromPassword(
        password: pwd,
        nonce: salt,
      );
      try {
        compressed = await _aesGcm.decrypt(
          SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes)),
          secretKey: secretKey,
        );
      } on SecretBoxAuthenticationError {
        throw const BackupException(
          'Kata sandi backup salah atau file telah berubah.',
        );
      }
    } else {
      throw const BackupException('Header file backup tidak valid.');
    }

    try {
      final rawJson = utf8.decode(gzip.decode(compressed));
      final decoded = jsonDecode(rawJson);
      if (decoded is! Map<String, dynamic>) {
        throw const BackupException('Struktur data backup tidak valid.');
      }
      return decoded;
    } on BackupException {
      rethrow;
    } catch (_) {
      throw const BackupException('File backup rusak dan tidak bisa dibaca.');
    }
  }
}

class BackupService {
  /// Exports `.catatsehat` file using Android Storage Access Framework (Google Drive / Lokal)
  /// or native desktop save dialog.
  static Future<Uri?> exportBackupViaSaf({
    String? password,
    bool allProfiles = false,
  }) async {
    final map = allProfiles
        ? await DatabaseHelper.instance.exportAllProfilesBackupMap()
        : await DatabaseHelper.instance.exportBackupMap();
    final bytes = await CatatSehatBackupCodec.encode(map, password: password);
    final stamp = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
    final suffix = allProfiles ? '_semua_profil' : '';
    final fileName = 'catat_sehat_$stamp$suffix.catatsehat';

    return FilePicker.saveFile(
      dialogTitle: allProfiles
          ? 'Simpan Backup Semua Profil (.catatsehat)'
          : 'Simpan Backup Profil Aktif (.catatsehat)',
      fileName: fileName,
      bytes: bytes,
      mimeType: 'application/octet-stream',
    );
  }

  /// Opens native Android SAF / Windows picker so user can pick `.catatsehat` from Google Drive or local storage.
  static Future<({String fileName, Uint8List bytes})?> pickBackupFile() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Pilih File Backup (.catatsehat)',
      type: FileType.any,
    );
    if (picked == null) return null;
    final bytes = await picked.readAsBytes();
    return (fileName: picked.name, bytes: bytes);
  }

  /// Decodes backup bytes and restores SQLite (merge or overwrite) + medication notifications.
  static Future<RestoreResult> restoreFromBytes(
    Uint8List bytes, {
    String? password,
    RestoreMode mode = RestoreMode.merge,
  }) async {
    final decoded = await CatatSehatBackupCodec.decode(
      bytes,
      password: password,
    );
    final result = await DatabaseHelper.instance.importBackupMap(
      decoded,
      mode: mode,
    );
    // A newly restored profile becomes the active profile (v1.2.0 multi-profile).
    final profile = await DatabaseHelper.instance.getProfile();
    AppSettingsController.instance.applyProfile(profile);
    // Re-sync local notifications for restored medication schedules
    final schedules = await DatabaseHelper.instance.getMedicationSchedules();
    await NotificationService.instance.syncMedicationNotifications(
      schedules,
      enabled: profile.medReminderEnabled,
    );
    return result;
  }
}
