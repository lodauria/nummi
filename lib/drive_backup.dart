// Google Drive backups: connecting the account, automatic backups when due, and listing /
// downloading backups for a restore. No UI: AppState and the Backup screen call it.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'auto_backup.dart';
import 'drive.dart';
import 'google_auth.dart';
import 'google_config.dart';
import 'model.dart';
import 'vault.dart';

abstract class DriveConfigStore {
  Future<DriveBackupConfig> load();
  Future<void> save(DriveBackupConfig c);
  Future<void> clear();
}

class SecureDriveConfigStore implements DriveConfigStore {
  @override
  Future<DriveBackupConfig> load() async {
    try {
      final s = await SecureKeys.driveConfig();
      if (s == null) return DriveBackupConfig();
      return DriveBackupConfig.fromJson(jsonDecode(s) as Map<String, dynamic>);
    } catch (e) {
      // only the type: the message of a decoding error can quote the stored key
      debugPrint('Drive backup settings unreadable, using defaults: ${e.runtimeType}');
      return DriveBackupConfig();
    }
  }

  @override
  Future<void> save(DriveBackupConfig c) => SecureKeys.setDriveConfig(jsonEncode(c.toJson()));

  @override
  Future<void> clear() => SecureKeys.clearDriveConfig();
}

/// No token while the app is being left: try again when it comes back.
class _NotNow implements Exception {}

class DriveBackupService extends ChangeNotifier {
  final DriveAuth auth;
  final DriveConfigStore store;
  final DriveClient Function(String token) clientFor;
  final DateTime Function() now;

  /// Longest wait for a silent Google token request (the platform channel can hang); one that
  /// may show Google's consent screen gets ten times as long. A timeout counts as offline.
  final Duration authTimeout;
  DriveBackupConfig config = DriveBackupConfig();
  bool running = false;

  DriveBackupService({required this.auth, required this.store, required this.clientFor, DateTime Function()? now, this.authTimeout = const Duration(seconds: 30)})
      : now = now ?? DateTime.now;

  factory DriveBackupService.google() {
    final h = http.Client();
    return DriveBackupService(auth: GoogleDriveAuth(), store: SecureDriveConfigStore(), clientFor: (t) => DriveClient(h, t));
  }

  /// Drive backups are offered only when this build has a Google OAuth client id.
  bool get available => googleWebClientId.isNotEmpty;

  Future<void> load() async {
    config = await store.load();
    notifyListeners();
  }

  Future<void> _save() async {
    await store.save(config);
    notifyListeners();
  }

  /// Account picker and consent (also to reconnect after Google refused the access).
  Future<void> connect() async {
    final email = await auth.connect();
    // A different account has none of the previous backups: start over.
    if (email != config.accountEmail) {
      config
        ..lastHash = null
        ..lastSuccess = null;
    }
    config
      ..accountEmail = email
      ..needsReconnect = false
      ..lastError = null;
    await _save();
  }

  /// Revokes the access and forgets the account, the key and the settings. Returns false when
  /// Google could not be told: then the access is forgotten only on this phone.
  Future<bool> disconnect() async {
    var revoked = true;
    final email = config.accountEmail;
    // The plugin revokes only the accounts it has seen in this process: a silent token request
    // for the account makes sure it has.
    if (email != null) {
      try {
        await _token(email);
      } catch (e) {
        revoked = false;
        debugPrint('Google account not found before revoking: ${e.runtimeType}');
      }
    }
    try {
      await auth.disconnect().timeout(authTimeout);
    } catch (e) {
      revoked = false;
      debugPrint('Google access not revoked: ${e.runtimeType}');
    }
    config.key?.fillRange(0, config.key!.length, 0);
    config = DriveBackupConfig();
    await store.clear();
    notifyListeners();
    return revoked;
  }

  /// Turns automatic backups on, or changes their password. Argon2id runs only here.
  Future<void> setPassword(String password) async {
    final salt = randomBytes(saltLen);
    final key = await deriveKey(password, salt);
    config.key?.fillRange(0, config.key!.length, 0);
    config
      ..salt = salt
      ..key = key
      ..enabled = true;
    await _save();
  }

  Future<void> disableAuto() async {
    config.key?.fillRange(0, config.key!.length, 0);
    config
      ..enabled = false
      ..salt = null
      ..key = null;
    await _save();
  }

  Future<void> setFrequency(BackupFrequency f) async {
    config.frequency = f;
    await _save();
  }

  /// Automatic backup, when due. [foreground] is false while the app is being left: then no
  /// Google screen may appear. Errors are kept in [config], never thrown.
  Future<void> backupIfDue(Data data, {required bool foreground}) async {
    // The interval first: hashing all the data on every pause / resume is slow on old phones.
    if (running || !config.canAutoBackup || !intervalElapsed(config, now())) return;
    running = true;
    notifyListeners();
    final c = config;
    final salt = Uint8List.fromList(c.salt!);
    final key = Uint8List.fromList(c.key!);
    try {
      final hash = await dataHash(data);
      if (!identical(config, c) || !isDue(c, now(), hash)) return;
      final bytes = await makeBackupWithKey(data, salt, key);
      await _upload(c, bytes, hash, foreground: foreground);
    } on _NotNow {
      // tried again when the app comes back
    } on DriveError {
      // already kept in the config by _upload
    } catch (e) {
      // only the type: never anything that could hold the data or the key
      debugPrint('automatic Drive backup failed: ${e.runtimeType}');
      if (identical(config, c)) {
        c.lastError = '${e.runtimeType}';
        try {
          await store.save(c);
        } catch (e) {
          debugPrint('Drive backup settings not saved: ${e.runtimeType}');
        }
      }
    } finally {
      key.fillRange(0, key.length, 0);
      running = false;
      notifyListeners();
    }
  }

  /// "Back up now": uses the automatic backup key, or [password] when automatic backups are off.
  /// Throws [DriveBusy] while another backup runs.
  Future<void> backupNow(Data data, {String? password}) async {
    if (running) throw DriveBusy();
    running = true;
    notifyListeners();
    final c = config;
    final salt = c.salt == null ? null : Uint8List.fromList(c.salt!);
    final key = c.key == null ? null : Uint8List.fromList(c.key!);
    try {
      final hash = await dataHash(data);
      final bytes = key != null ? await makeBackupWithKey(data, salt!, key) : await makeBackup(data, password!);
      await _upload(c, bytes, hash, foreground: true, interactive: true);
    } finally {
      key?.fillRange(0, key.length, 0);
      running = false;
      notifyListeners();
    }
  }

  Future<List<DriveFile>> listBackups() => _withDrive(config, (c) async => c.list(await c.findOrCreateFolder()), foreground: true, interactive: true);

  Future<Uint8List> download(String fileId) => _withDrive(config, (c) => c.download(fileId), foreground: true, interactive: true);

  Future<String?> _token(String? email, {bool interactive = false}) => auth.token(email: email, interactive: interactive).timeout(
        interactive ? authTimeout * 10 : authTimeout,
        onTimeout: () => throw DriveError(DriveErrorKind.offline, 'timeout'),
      );

  /// Token for [c]'s account. None means Google needs the person: while the app is being left
  /// it is tried again later, in the foreground the person has to reconnect.
  Future<String> _tokenFor(DriveBackupConfig c, {required bool foreground, bool interactive = false}) async {
    final token = await _token(c.accountEmail, interactive: interactive);
    if (token != null) return token;
    if (!foreground) throw _NotNow();
    throw DriveError(DriveErrorKind.unauthorized, 'not authorized');
  }

  /// Runs [op] with a Drive client for [c]'s account. A cached token can be stale: on a 401 it
  /// is cleared and [op] runs once more with a new token, asked silently.
  Future<T> _withDrive<T>(DriveBackupConfig c, Future<T> Function(DriveClient client) op, {required bool foreground, bool interactive = false}) async {
    final token = await _tokenFor(c, foreground: foreground, interactive: interactive);
    try {
      return await op(clientFor(token));
    } on DriveError catch (e) {
      if (e.kind != DriveErrorKind.unauthorized) rethrow;
      try {
        await auth.clearToken(token).timeout(authTimeout);
      } catch (e) {
        debugPrint('stale Google token not cleared: ${e.runtimeType}');
      }
      return op(clientFor(await _tokenFor(c, foreground: foreground)));
    }
  }

  /// Uploads for [c]. If the config was replaced meanwhile (disconnected), it stops and leaves
  /// the current config and the store untouched.
  Future<void> _upload(DriveBackupConfig c, Uint8List bytes, String hash, {required bool foreground, bool interactive = false}) async {
    try {
      final (client, folder) = await _withDrive(c, (client) async {
        final folder = await client.findOrCreateFolder();
        await client.upload(folder, backupName(now()), bytes);
        return (client, folder);
      }, foreground: foreground, interactive: interactive);
      if (!identical(config, c)) return;
      c
        ..lastSuccess = now()
        ..lastHash = hash
        ..lastError = null
        ..needsReconnect = false;
      await _save();
      try {
        for (final id in toDelete(await client.list(folder))) {
          await client.delete(id);
        }
      } catch (e) {
        debugPrint('old Drive backups not removed: $e');
      }
    } on DriveError catch (e) {
      if (identical(config, c)) {
        if (e.kind == DriveErrorKind.unauthorized) {
          c.needsReconnect = true;
          c.lastError = null;
        } else {
          c.lastError = e.kind == DriveErrorKind.offline ? offlineError : e.message;
        }
        await _save();
      }
      rethrow;
    }
  }
}
