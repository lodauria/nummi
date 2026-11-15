// Security layer (see MECHANICS.md, Security):
// * the data file is encrypted with XChaCha20-Poly1305 using a random 256-bit data key;
// * the data key lives in the Android Keystore-backed secure storage, never on disk in clear;
// * the app is unlocked with a 6-digit PIN (Argon2id hash, attempt limit with growing waits)
//   or with the fingerprint;
// * backups are encrypted with a separate backup password so they can be restored elsewhere.

import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'l10n/l10n.dart';
import 'model.dart';

const pinLength = 6;
const maxFailedAttempts = 5;
const firstLockoutSeconds = 30;
const maxLockoutSeconds = 3600;
const argonMemoryKib = 19456; // 19 MiB (OWASP minimum for Argon2id)
const argonIterations = 2;
const argonParallelism = 1;
const minBackupPasswordLength = 8;

const _dataMagic = [0x4E, 0x4D, 0x56, 0x31]; // "NMV1": data file, key from secure storage
const _backupMagic = [0x4E, 0x4D, 0x42, 0x31]; // "NMB1": password-protected backup
/// Header of backups made by the app before it was renamed: same layout and encryption as
/// "NMB1", still accepted by "Ripristina backup" so old backups can be moved into Nummi.
const _legacyBackupMagic = [0x4D, 0x46, 0x42, 0x31];
const saltLen = 16;
const nonceLen = 24;
const macLen = 16;

class WrongPassword implements Exception {}

class CorruptFile implements Exception {
  final String message;
  CorruptFile(this.message);
  @override
  String toString() => message;
}

Uint8List randomBytes(int n) {
  final r = Random.secure();
  return Uint8List.fromList(List.generate(n, (_) => r.nextInt(256)));
}

/// Argon2id in a background isolate so the screen stays responsive.
Future<Uint8List> deriveKey(String secret, List<int> salt) {
  final pw = utf8.encode(secret);
  final s = List<int>.from(salt);
  return Isolate.run(() async {
    final algo = Argon2id(parallelism: argonParallelism, memory: argonMemoryKib, iterations: argonIterations, hashLength: 32);
    final key = await algo.deriveKey(secretKey: SecretKey(pw), nonce: s);
    return Uint8List.fromList(await key.extractBytes());
  });
}

bool _constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

Future<Uint8List> _seal(List<int> magic, List<int> header, List<int> key, List<int> plain) async {
  final nonce = randomBytes(nonceLen);
  final box = await Xchacha20.poly1305Aead().encrypt(plain, secretKey: SecretKey(key), nonce: nonce, aad: magic);
  return (BytesBuilder(copy: false)
        ..add(magic)
        ..add(header)
        ..add(nonce)
        ..add(box.cipherText)
        ..add(box.mac.bytes))
      .takeBytes();
}

Future<List<int>> _open(List<int> magic, Uint8List bytes, int headerLen, List<int> key) async {
  final start = 4 + headerLen;
  if (bytes.length < start + nonceLen + macLen) throw CorruptFile(appText.corruptTooShort);
  final nonce = bytes.sublist(start, start + nonceLen);
  final body = bytes.sublist(start + nonceLen);
  try {
    return await Xchacha20.poly1305Aead().decrypt(
      SecretBox(body.sublist(0, body.length - macLen), nonce: nonce, mac: Mac(body.sublist(body.length - macLen))),
      secretKey: SecretKey(key),
      aad: magic,
    );
  } on SecretBoxAuthenticationError {
    throw WrongPassword();
  }
}

bool _hasMagic(Uint8List b, List<int> magic) => b.length >= 4 && List.generate(4, (i) => b[i] == magic[i]).every((x) => x);

/// Keys and PIN in the platform secure storage (Android Keystore).
class SecureKeys {
  static const _storage = FlutterSecureStorage(aOptions: AndroidOptions());
  static const _kData = 'data_key_v1';
  static const _kPinHash = 'pin_hash_v1';
  static const _kPinSalt = 'pin_salt_v1';
  static const _kFailures = 'pin_failures_v1';
  static const _kLockUntil = 'pin_lock_until_v1';
  static const _kBio = 'biometric_v1';

  static const _kPinOn = 'pin_enabled_v1';
  static const _kLanguage = 'language_v1';
  static const _kDrive = 'drive_backup_v1';

  /// Language choice ('system', 'en', 'it'); null when never chosen.
  static Future<String?> language() => _storage.read(key: _kLanguage);
  static Future<void> setLanguage(String v) => _storage.write(key: _kLanguage, value: v);

  /// Google Drive backup settings of this phone (JSON, see DriveBackupConfig), null when never set.
  static Future<String?> driveConfig() => _storage.read(key: _kDrive);
  static Future<void> setDriveConfig(String json) => _storage.write(key: _kDrive, value: json);
  static Future<void> clearDriveConfig() => _storage.delete(key: _kDrive);

  /// A PIN has been set and is required at start (default after first run).
  static Future<bool> hasPin() async => (await _storage.read(key: _kPinHash)) != null;

  /// The person turned the PIN off: the app opens directly (data stays encrypted on disk).
  static Future<bool> pinDisabled() async => (await _storage.read(key: _kPinOn)) == '0';

  static Future<void> disablePin() async {
    await _storage.delete(key: _kPinHash);
    await _storage.delete(key: _kPinSalt);
    await _storage.write(key: _kPinOn, value: '0');
    await _storage.write(key: _kBio, value: '0');
    await _storage.write(key: _kFailures, value: '0');
    await _storage.delete(key: _kLockUntil);
  }

  static Future<Uint8List> dataKey() async {
    final v = await _storage.read(key: _kData);
    if (v != null) return base64Decode(v);
    final k = randomBytes(32);
    await _storage.write(key: _kData, value: base64Encode(k));
    return k;
  }

  static Future<void> setPin(String pin) async {
    final salt = randomBytes(saltLen);
    final hash = await deriveKey(pin, salt);
    await _storage.write(key: _kPinSalt, value: base64Encode(salt));
    await _storage.write(key: _kPinHash, value: base64Encode(hash));
    await _storage.write(key: _kPinOn, value: '1');
    await _storage.write(key: _kFailures, value: '0');
    await _storage.delete(key: _kLockUntil);
  }

  /// Seconds still to wait before another attempt (0 = may try now).
  static Future<int> waitSeconds() async {
    final v = await _storage.read(key: _kLockUntil);
    if (v == null) return 0;
    final until = DateTime.fromMillisecondsSinceEpoch(int.parse(v));
    final left = until.difference(DateTime.now()).inSeconds;
    return left > 0 ? left + 1 : 0;
  }

  /// Checks the PIN. Every [maxFailedAttempts] wrong tries add a wait that doubles each time.
  static Future<bool> verifyPin(String pin) async {
    if (await waitSeconds() > 0) return false;
    final salt = await _storage.read(key: _kPinSalt);
    final hash = await _storage.read(key: _kPinHash);
    if (salt == null || hash == null) return false;
    final h = await deriveKey(pin, base64Decode(salt));
    if (_constantTimeEquals(h, base64Decode(hash))) {
      await _storage.write(key: _kFailures, value: '0');
      await _storage.delete(key: _kLockUntil);
      return true;
    }
    final failures = int.parse(await _storage.read(key: _kFailures) ?? '0') + 1;
    await _storage.write(key: _kFailures, value: '$failures');
    if (failures % maxFailedAttempts == 0) {
      final rounds = failures ~/ maxFailedAttempts;
      final secs = min(firstLockoutSeconds * pow(2, rounds - 1).toInt(), maxLockoutSeconds);
      await _storage.write(key: _kLockUntil, value: '${DateTime.now().add(Duration(seconds: secs)).millisecondsSinceEpoch}');
    }
    return false;
  }

  static Future<int> failures() async => int.parse(await _storage.read(key: _kFailures) ?? '0');

  static Future<bool> biometricEnabled() async => (await _storage.read(key: _kBio)) == '1';
  static Future<void> setBiometric(bool on) => _storage.write(key: _kBio, value: on ? '1' : '0');
}

/// The encrypted data file.
class DataStore {
  final File file;
  final Uint8List key;
  DataStore(this.file, this.key);

  Future<Data?> load() async {
    if (!await file.exists()) return null;
    final bytes = await file.readAsBytes();
    if (!_hasMagic(bytes, _dataMagic)) throw CorruptFile(appText.corruptUnknownFormat);
    final plain = await _open(_dataMagic, bytes, 0, key);
    try {
      return Data.fromJson(jsonDecode(utf8.decode(plain)) as Map<String, dynamic>);
    } catch (e) {
      throw CorruptFile('$e');
    }
  }

  /// Encrypts with a fresh nonce, writes a temp file, keeps a .bak, then renames.
  Future<void> save(Data data) async {
    final plain = Uint8List.fromList(utf8.encode(jsonEncode(data.toJson())));
    final out = await _seal(_dataMagic, const [], key, plain);
    plain.fillRange(0, plain.length, 0);
    await file.parent.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsBytes(out, flush: true);
    if (await file.exists()) await file.copy('${file.path}.bak');
    await tmp.rename(file.path);
  }
}

/// Password-protected backup ("Crea backup" / "Ripristina backup").
Future<Uint8List> makeBackup(Data data, String password) async {
  final salt = randomBytes(saltLen);
  final key = await deriveKey(password, salt);
  try {
    return await makeBackupWithKey(data, salt, key);
  } finally {
    key.fillRange(0, key.length, 0);
  }
}

/// Same backup format, with a key already derived from the backup password and its salt
/// (automatic backups run Argon2id once, when they are turned on). [key] is left untouched.
Future<Uint8List> makeBackupWithKey(Data data, List<int> salt, List<int> key) async {
  final plain = Uint8List.fromList(utf8.encode(jsonEncode(data.toJson())));
  final out = await _seal(_backupMagic, salt, key, plain);
  plain.fillRange(0, plain.length, 0);
  return out;
}

Future<Data> readBackup(Uint8List bytes, String password) async {
  final magic = _hasMagic(bytes, _backupMagic)
      ? _backupMagic
      : _hasMagic(bytes, _legacyBackupMagic)
          ? _legacyBackupMagic
          : throw CorruptFile(appText.corruptNotBackup);
  final salt = bytes.sublist(4, 4 + saltLen);
  final key = await deriveKey(password, salt);
  final plain = await _open(magic, bytes, saltLen, key);
  key.fillRange(0, key.length, 0);
  try {
    return Data.fromJson(jsonDecode(utf8.decode(plain)) as Map<String, dynamic>);
  } catch (e) {
    throw CorruptFile('$e');
  }
}

/// 0..4 rough strength score for backup passwords.
int passwordStrength(String p) {
  var s = 0;
  if (p.length >= minBackupPasswordLength) s++;
  if (p.length >= 12) s++;
  final classes = [
    RegExp(r'[a-z]').hasMatch(p),
    RegExp(r'[A-Z]').hasMatch(p),
    RegExp(r'\d').hasMatch(p),
    RegExp(r'[^A-Za-z0-9]').hasMatch(p),
  ].where((b) => b).length;
  if (classes >= 3) s++;
  if (classes == 4 && p.length >= 14) s++;
  return s;
}

/// PINs that are too easy to guess.
bool isWeakPin(String pin) {
  if (RegExp(r'^(\d)\1+$').hasMatch(pin)) return true;
  const seqs = ['0123456789', '9876543210'];
  return seqs.any((s) => s.contains(pin));
}
