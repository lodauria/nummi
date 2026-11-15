# Google Drive Backup Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Encrypted backups of the Nummi data to a "Nummi" folder on the user's Google Drive, made automatically when the app is left (if due), plus restore from Drive in the Backup screen and on first run.

**Architecture:** A UI-free `DriveBackupService` (lib/drive_backup.dart) combines a sign-in wrapper (`DriveAuth`, lib/google_auth.dart), a small Drive REST client (`DriveClient`, lib/drive.dart), pure scheduling rules (lib/auto_backup.dart) and a device-local config kept in secure storage. `AppState` calls it from the app lifecycle (`paused`, `resumed`, unlock); the Backup screen, Settings and first-run screen call it from buttons.

**Tech Stack:** Flutter / Dart, `google_sign_in` ^7.2.0 (Android: Credential Manager + AuthorizationClient, minSdk 24), `http` ^1.6.0 (+ `package:http/testing.dart` in tests), `cryptography` (already used: XChaCha20-Poly1305, Argon2id, Sha256), `flutter_secure_storage` (already used).

**Spec:** `docs/superpowers/specs/2026-11-15-google-drive-backup-design.md`

## Global Constraints

- Code comments, logs, docs and identifiers in English; comments short, no history comments (CLAUDE.md).
- Every user-facing string goes in **both** `lib/l10n/app_en.arb` and `lib/l10n/app_it.arb` (the `l10n_test.dart` "same texts" test enforces it). No hardcoded UI text.
- Drive scope: only `https://www.googleapis.com/auth/drive.file`.
- Folder name on Drive: `Nummi`. File names: `Nummi_Backup_yyyy-MM-dd_HHmm.nummi`. Keep the newest **10**.
- Backup format: unchanged `NMB1` (`readBackup(bytes, password)` must open every Drive backup).
- The derived key and salt live only in `flutter_secure_storage`, never in `Data` (Data goes into backups).
- Frequencies: everyChange, daily (default), weekly, monthly. No backup when the data hash equals the last uploaded one.
- No Drive activity in demo mode.
- Git: **ask the user before every non-read-only git command** (CLAUDE.md). Never add Claude as author or co-author.
- `adb` / `flutter run`: emulator only, always with `-s emulator-XXXX` / `-d emulator-XXXX`. Never the physical phone without asking.
- Toolchain (Git Bash), before any flutter command:
  ```sh
  export JAVA_HOME="$USERPROFILE/dev/jdk-17.0.21+9"
  export ANDROID_SDK="$LOCALAPPDATA/Android/Sdk"
  export PATH="$JAVA_HOME/bin:$USERPROFILE/dev/flutter/bin:$ANDROID_SDK/platform-tools:$ANDROID_SDK/emulator:$PATH"
  ```

## File Structure

| File | Responsibility |
|---|---|
| `lib/google_config.dart` (new) | The Web OAuth client id constant; empty = Drive hidden. |
| `lib/drive.dart` (new) | `DriveFile`, `DriveError`, `DriveCancelled`, `DriveClient` (REST v3: folder, upload, list, download, delete). |
| `lib/auto_backup.dart` (new) | `BackupFrequency`, `DriveBackupConfig` (+ JSON), `isDue`, `toDelete`, `backupName`, `dataHash`. |
| `lib/google_auth.dart` (new) | `DriveAuth` interface + `GoogleDriveAuth` (google_sign_in 7). |
| `lib/drive_backup.dart` (new) | `DriveConfigStore`, `SecureDriveConfigStore`, `DriveBackupService`. |
| `lib/screens/drive_section.dart` (new) | `DriveBackupCard`, `pickDriveBackup`, `driveErrorText`, `frequencyLabel`. |
| `lib/vault.dart` | `makeBackupWithKey`; `SecureKeys` drive config entries. |
| `lib/format.dart` | `fmtDateTime`. |
| `lib/state.dart` | `drive` field, lifecycle hooks, `finishOnboarding(driveBackupPassword:)`. |
| `lib/screens/data_screens.dart` | Drive card in Backup screen; Settings entry. |
| `lib/screens/lock.dart` | "Restore from Google Drive" on the welcome cards. |
| `android/app/src/main/AndroidManifest.xml` | `INTERNET` permission. |
| `lib/l10n/app_en.arb`, `lib/l10n/app_it.arb` | New strings; updated `securityInfo`, `aboutText`. |
| `MECHANICS.md`, `CLAUDE.md`, `docs/google-drive-setup.md` (new) | Security model, setup guide. |
| `test/auto_backup_test.dart`, `test/drive_test.dart`, `test/drive_backup_test.dart` (new) | Tests. |

---

### Task 1: Dependencies, permission, config constant, `makeBackupWithKey`

**Files:**
- Modify: `pubspec.yaml` (dependencies)
- Modify: `android/app/src/main/AndroidManifest.xml`
- Create: `lib/google_config.dart`
- Modify: `lib/vault.dart:220-229` (`makeBackup`)
- Test: `test/auto_backup_test.dart` (new)

**Interfaces:**
- Produces: `const String googleWebClientId` (lib/google_config.dart); `Future<Uint8List> makeBackupWithKey(Data data, List<int> salt, List<int> key)` (lib/vault.dart).

- [ ] **Step 1: Add the packages**

Run: `flutter pub add google_sign_in:^7.2.0 http:^1.6.0`
Expected: `pubspec.yaml` lists `google_sign_in: ^7.2.0` and `http: ^1.6.0` under `dependencies`, `pubspec.lock` updated, exit 0.

- [ ] **Step 2: Add the INTERNET permission to the release manifest**

In `android/app/src/main/AndroidManifest.xml`, right after the opening `<manifest ...>` line, add:

```xml
    <!-- Only used to reach Google sign-in and the Drive API, once Google Drive is connected. -->
    <uses-permission android:name="android.permission.INTERNET"/>
```

- [ ] **Step 3: Create `lib/google_config.dart`**

```dart
// OAuth client id of type "Web application" from the Nummi Google Cloud project, passed to
// Google sign-in as serverClientId (see docs/google-drive-setup.md). Client ids are not secrets.
// While empty, the Google Drive backup is hidden.
const googleWebClientId = '';
```

- [ ] **Step 4: Write the failing test** — create `test/auto_backup_test.dart`:

```dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:nummi/model.dart';
import 'package:nummi/vault.dart';

void main() {
  test('a backup sealed with a stored key opens with the password', () async {
    final d = Data.withDefaults();
    final salt = randomBytes(saltLen);
    final key = await deriveKey('correct horse 9', salt);
    final bytes = await makeBackupWithKey(d, salt, key);
    final back = await readBackup(bytes, 'correct horse 9');
    expect(jsonEncode(back.toJson()), jsonEncode(d.toJson()));
    await expectLater(readBackup(bytes, 'wrong password'), throwsA(isA<WrongPassword>()));
    expect(key.any((b) => b != 0), isTrue, reason: 'the stored key must not be wiped');
  });
}
```

- [ ] **Step 5: Run it to see it fail**

Run: `flutter test test/auto_backup_test.dart`
Expected: compile error, `makeBackupWithKey` isn't defined.

- [ ] **Step 6: Implement** — in `lib/vault.dart` replace `makeBackup` (lines 220-229) with:

```dart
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
```

- [ ] **Step 7: Run the tests**

Run: `flutter test`
Expected: all tests pass (including the existing backup test in `widget_test.dart`).

- [ ] **Step 8: Commit** (ask the user first)

```bash
git add pubspec.yaml pubspec.lock android/app/src/main/AndroidManifest.xml lib/google_config.dart lib/vault.dart test/auto_backup_test.dart
git commit -m "Add Drive backup dependencies and backups sealed with a stored key"
```

---

### Task 2: Scheduling rules and config (`lib/auto_backup.dart`) + `DriveFile`

**Files:**
- Create: `lib/drive.dart` (only the data types in this task)
- Create: `lib/auto_backup.dart`
- Test: `test/auto_backup_test.dart`

**Interfaces:**
- Produces (lib/drive.dart): `class DriveFile { final String id; final String name; final int size; final DateTime created; }`, `enum DriveErrorKind { offline, unauthorized, other }`, `class DriveError implements Exception { final DriveErrorKind kind; final String message; }`, `class DriveCancelled implements Exception {}`.
- Produces (lib/auto_backup.dart): `enum BackupFrequency { everyChange, daily, weekly, monthly }`, `const keptDriveBackups = 10`, `const offlineError = 'offline'`, `class DriveBackupConfig` (fields `enabled`, `frequency`, `accountEmail`, `lastSuccess`, `lastHash`, `lastError`, `needsReconnect`, `salt`, `key`; getters `connected`, `canAutoBackup`; `toJson()`, `DriveBackupConfig.fromJson`), `bool isDue(DriveBackupConfig c, DateTime now, String hash)`, `List<String> toDelete(List<DriveFile> backups, {int keep = keptDriveBackups})`, `String backupName(DateTime t)`, `Future<String> dataHash(Data d)`.

- [ ] **Step 1: Create the Drive data types** — `lib/drive.dart`:

```dart
// Google Drive REST v3 client for the backup files. With the drive.file scope Nummi only
// sees the files and folders it created itself.

/// A backup file in the Nummi folder.
class DriveFile {
  final String id;
  final String name;
  final int size;
  final DateTime created;
  const DriveFile({required this.id, required this.name, required this.size, required this.created});
}

enum DriveErrorKind { offline, unauthorized, other }

class DriveError implements Exception {
  final DriveErrorKind kind;
  final String message;
  DriveError(this.kind, this.message);
  @override
  String toString() => message;
}

/// The person closed Google's account or consent screen.
class DriveCancelled implements Exception {}
```

- [ ] **Step 2: Write the failing tests** — append to `test/auto_backup_test.dart` (add the imports at the top, the tests inside `main()`):

```dart
import 'dart:typed_data';

import 'package:nummi/auto_backup.dart';
import 'package:nummi/drive.dart';
```

```dart
  DriveBackupConfig cfg({BackupFrequency f = BackupFrequency.daily, DateTime? last, String? hash}) => DriveBackupConfig(
        enabled: true,
        frequency: f,
        accountEmail: 'me@example.com',
        lastSuccess: last,
        lastHash: hash,
        salt: Uint8List(16),
        key: Uint8List(32),
      );

  group('isDue', () {
    final now = DateTime(2026, 11, 15, 21, 30);
    test('never when off, not connected, waiting for reconnection or without a key', () {
      expect(isDue(cfg()..enabled = false, now, 'h'), isFalse);
      expect(isDue(cfg()..accountEmail = null, now, 'h'), isFalse);
      expect(isDue(cfg()..needsReconnect = true, now, 'h'), isFalse);
      expect(isDue(cfg()..key = null, now, 'h'), isFalse);
    });
    test('the first backup is due at once', () => expect(isDue(cfg(), now, 'h'), isTrue));
    test('never when the data did not change', () {
      expect(isDue(cfg(f: BackupFrequency.everyChange, last: now, hash: 'h'), now, 'h'), isFalse);
      expect(isDue(cfg(last: DateTime(2020), hash: 'h'), now, 'h'), isFalse);
    });
    test('every change', () => expect(isDue(cfg(f: BackupFrequency.everyChange, last: now, hash: 'old'), now, 'h'), isTrue));
    test('daily: 24 hours after the last one', () {
      final c = cfg(last: DateTime(2026, 11, 14, 22, 0), hash: 'old');
      expect(isDue(c, now, 'h'), isFalse);
      expect(isDue(c, DateTime(2026, 11, 15, 22, 0), 'h'), isTrue);
    });
    test('weekly: 7 days after the last one', () {
      final c = cfg(f: BackupFrequency.weekly, last: DateTime(2026, 11, 9, 21, 30), hash: 'old');
      expect(isDue(c, now, 'h'), isFalse);
      expect(isDue(c, DateTime(2026, 11, 16, 21, 30), 'h'), isTrue);
    });
    test('monthly: same day next month, clamped to the month end', () {
      final c = cfg(f: BackupFrequency.monthly, last: DateTime(2026, 1, 31, 10, 0), hash: 'old');
      expect(isDue(c, DateTime(2026, 2, 27, 23, 0), 'h'), isFalse);
      expect(isDue(c, DateTime(2026, 2, 28, 10, 0), 'h'), isTrue);
    });
  });

  test('retention keeps the newest 10', () {
    final files = [for (var i = 0; i < 13; i++) DriveFile(id: 'f$i', name: 'n$i.nummi', size: 1, created: DateTime(2026, 1, 1 + i))];
    expect(toDelete(files.reversed.toList()), ['f2', 'f1', 'f0']);
    expect(toDelete(files.take(4).toList()), isEmpty);
  });

  test('backup file name', () => expect(backupName(DateTime(2026, 3, 5, 9, 7)), 'Nummi_Backup_2026-03-05_0907.nummi'));

  test('config survives JSON, defaults when empty', () {
    final c = cfg(f: BackupFrequency.weekly, last: DateTime(2026, 11, 15, 21, 30), hash: 'abc')
      ..lastError = offlineError
      ..salt = Uint8List.fromList(List.generate(16, (i) => i))
      ..key = Uint8List.fromList(List.generate(32, (i) => 255 - i));
    final back = DriveBackupConfig.fromJson(jsonDecode(jsonEncode(c.toJson())) as Map<String, dynamic>);
    expect(back.toJson(), c.toJson());
    final empty = DriveBackupConfig.fromJson({});
    expect(empty.enabled, isFalse);
    expect(empty.frequency, BackupFrequency.daily);
    expect(empty.connected, isFalse);
  });

  test('data hash changes with the data', () async {
    final d = Data.withDefaults();
    final h1 = await dataHash(d);
    expect(h1, hasLength(64));
    expect(await dataHash(d), h1);
    d.settings.currency = 'CHF';
    expect(await dataHash(d), isNot(h1));
  });
```

- [ ] **Step 3: Run them to see them fail**

Run: `flutter test test/auto_backup_test.dart`
Expected: compile error, `package:nummi/auto_backup.dart` not found.

- [ ] **Step 4: Implement** — create `lib/auto_backup.dart`:

```dart
// Automatic backups to Google Drive: the settings kept on this phone and the rules that decide
// when a backup is due and which old ones to delete.

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'drive.dart';
import 'model.dart';

enum BackupFrequency { everyChange, daily, weekly, monthly }

/// Backups kept in the Nummi folder on Drive; older ones are deleted.
const keptDriveBackups = 10;

/// [DriveBackupConfig.lastError] value for "no connection" (shown with its own text).
const offlineError = 'offline';

/// Drive backup settings of this phone. Kept in secure storage, never inside [Data]:
/// Data goes into the backups and [key] must not travel with them.
class DriveBackupConfig {
  bool enabled; // automatic backups on
  BackupFrequency frequency;
  String? accountEmail; // null = Google Drive not connected
  DateTime? lastSuccess;
  String? lastHash; // dataHash of the last uploaded data
  String? lastError;
  bool needsReconnect; // Google refused the access: automatic backups wait for the person
  Uint8List? salt; // salt and Argon2id key of the backup password, while automatic backups are on
  Uint8List? key;

  DriveBackupConfig({
    this.enabled = false,
    this.frequency = BackupFrequency.daily,
    this.accountEmail,
    this.lastSuccess,
    this.lastHash,
    this.lastError,
    this.needsReconnect = false,
    this.salt,
    this.key,
  });

  bool get connected => accountEmail != null;
  bool get canAutoBackup => enabled && connected && !needsReconnect && salt != null && key != null;

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'frequency': frequency.name,
        'accountEmail': accountEmail,
        'lastSuccess': lastSuccess?.toIso8601String(),
        'lastHash': lastHash,
        'lastError': lastError,
        'needsReconnect': needsReconnect,
        'salt': salt == null ? null : base64Encode(salt!),
        'key': key == null ? null : base64Encode(key!),
      };

  factory DriveBackupConfig.fromJson(Map<String, dynamic> j) => DriveBackupConfig(
        enabled: j['enabled'] == true,
        frequency: BackupFrequency.values.asNameMap()[j['frequency']] ?? BackupFrequency.daily,
        accountEmail: j['accountEmail'] as String?,
        lastSuccess: j['lastSuccess'] == null ? null : DateTime.parse(j['lastSuccess'] as String),
        lastHash: j['lastHash'] as String?,
        lastError: j['lastError'] as String?,
        needsReconnect: j['needsReconnect'] == true,
        salt: j['salt'] == null ? null : base64Decode(j['salt'] as String),
        key: j['key'] == null ? null : base64Decode(j['key'] as String),
      );
}

DateTime _oneMonthAfter(DateTime t) {
  final lastDay = DateTime(t.year, t.month + 2, 0).day;
  return DateTime(t.year, t.month + 1, min(t.day, lastDay), t.hour, t.minute, t.second);
}

/// An automatic backup is due when it is possible, the data changed since the last upload
/// and the chosen interval has passed.
bool isDue(DriveBackupConfig c, DateTime now, String hash) {
  if (!c.canAutoBackup || hash == c.lastHash) return false;
  final last = c.lastSuccess;
  if (last == null) return true;
  final next = switch (c.frequency) {
    BackupFrequency.everyChange => last,
    BackupFrequency.daily => last.add(const Duration(days: 1)),
    BackupFrequency.weekly => last.add(const Duration(days: 7)),
    BackupFrequency.monthly => _oneMonthAfter(last),
  };
  return !now.isBefore(next);
}

/// Ids of the backups beyond the newest [keep].
List<String> toDelete(List<DriveFile> backups, {int keep = keptDriveBackups}) {
  final sorted = [...backups]..sort((a, b) => b.created.compareTo(a.created));
  return [for (final f in sorted.skip(keep)) f.id];
}

/// e.g. Nummi_Backup_2026-11-15_2130.nummi
String backupName(DateTime t) {
  String d2(int v) => v.toString().padLeft(2, '0');
  return 'Nummi_Backup_${t.year}-${d2(t.month)}-${d2(t.day)}_${d2(t.hour)}${d2(t.minute)}.nummi';
}

/// SHA-256 (hex) of the data as saved, to tell whether anything changed.
Future<String> dataHash(Data d) async {
  final h = await Sha256().hash(utf8.encode(jsonEncode(d.toJson())));
  return h.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}
```

- [ ] **Step 5: Run the tests**

Run: `flutter test test/auto_backup_test.dart`
Expected: all pass.

- [ ] **Step 6: Commit** (ask the user first)

```bash
git add lib/drive.dart lib/auto_backup.dart test/auto_backup_test.dart
git commit -m "Add the rules for automatic Drive backups"
```

---

### Task 3: Drive REST client (`DriveClient`)

**Files:**
- Modify: `lib/drive.dart`
- Test: `test/drive_test.dart` (new)

**Interfaces:**
- Consumes: `DriveFile`, `DriveError`, `DriveErrorKind` (Task 2).
- Produces: `class DriveClient { DriveClient(http.Client http, String token); static const folderName = 'Nummi'; Future<String> findOrCreateFolder(); Future<String> upload(String folderId, String name, Uint8List bytes); Future<List<DriveFile>> list(String folderId); Future<Uint8List> download(String fileId); Future<void> delete(String fileId); }`. Errors: `DriveError` (`offline` on network failures, `unauthorized` on 401 or 403 scope errors, `other` with `HTTP <code>: <message>`).

- [ ] **Step 1: Write the failing tests** — create `test/drive_test.dart`:

```dart
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:nummi/drive.dart';

bool _contains(List<int> hay, List<int> needle) {
  for (var i = 0; i + needle.length <= hay.length; i++) {
    var ok = true;
    for (var j = 0; j < needle.length && ok; j++) {
      ok = hay[i + j] == needle[j];
    }
    if (ok) return true;
  }
  return false;
}

void main() {
  test('finds the Nummi folder', () async {
    final c = DriveClient(MockClient((r) async {
      expect(r.headers['Authorization'], 'Bearer tok');
      expect(r.method, 'GET');
      expect(r.url.path, '/drive/v3/files');
      expect(r.url.queryParameters['q'], contains("name = 'Nummi'"));
      expect(r.url.queryParameters['q'], contains('trashed = false'));
      return http.Response('{"files":[{"id":"F1"}]}', 200);
    }), 'tok');
    expect(await c.findOrCreateFolder(), 'F1');
  });

  test('creates the folder when missing', () async {
    final calls = <String>[];
    final c = DriveClient(MockClient((r) async {
      calls.add(r.method);
      if (r.method == 'GET') return http.Response('{"files":[]}', 200);
      expect(jsonDecode(r.body), {'name': 'Nummi', 'mimeType': 'application/vnd.google-apps.folder'});
      return http.Response('{"id":"NEW"}', 200);
    }), 'tok');
    expect(await c.findOrCreateFolder(), 'NEW');
    expect(calls, ['GET', 'POST']);
  });

  test('uploads the bytes with a multipart request', () async {
    final payload = Uint8List.fromList([0x4E, 0x4D, 0x42, 0x31, 0, 255, 13, 10, 7]);
    final c = DriveClient(MockClient((r) async {
      expect(r.url.path, '/upload/drive/v3/files');
      expect(r.url.queryParameters['uploadType'], 'multipart');
      final type = r.headers['content-type']!;
      expect(type, startsWith('multipart/related; boundary='));
      final text = latin1.decode(r.bodyBytes);
      expect(text, contains('"name":"b.nummi"'));
      expect(text, contains('"parents":["F1"]'));
      expect(_contains(r.bodyBytes, payload), isTrue);
      expect(text.trimRight(), endsWith('--${type.split('boundary=').last}--'));
      return http.Response('{"id":"U1"}', 200);
    }), 'tok');
    expect(await c.upload('F1', 'b.nummi', payload), 'U1');
  });

  test('lists only backup files', () async {
    final c = DriveClient(MockClient((r) async {
      expect(r.url.queryParameters['q'], "'F1' in parents and trashed = false");
      return http.Response(
          jsonEncode({
            'files': [
              {'id': 'a', 'name': 'Nummi_Backup_2026-11-15_2130.nummi', 'size': '2048', 'createdTime': '2026-11-15T20:30:00.000Z'},
              {'id': 'b', 'name': 'notes.txt', 'size': '5', 'createdTime': '2026-11-14T10:00:00.000Z'},
            ]
          }),
          200);
    }), 'tok');
    final files = await c.list('F1');
    expect(files.map((f) => f.id), ['a']);
    expect(files.first.size, 2048);
    expect(files.first.created, DateTime.utc(2026, 11, 15, 20, 30).toLocal());
  });

  test('downloads and deletes', () async {
    final seen = <String>[];
    final c = DriveClient(MockClient((r) async {
      seen.add('${r.method} ${r.url.path} ${r.url.queryParameters['alt'] ?? ''}'.trim());
      return r.method == 'GET' ? http.Response.bytes([1, 2, 3], 200) : http.Response('', 204);
    }), 'tok');
    expect(await c.download('X'), [1, 2, 3]);
    await c.delete('X');
    expect(seen, ['GET /drive/v3/files/X media', 'DELETE /drive/v3/files/X']);
  });

  test('errors', () async {
    Future<DriveError> errorOf(MockClient m) async {
      try {
        await DriveClient(m, 'tok').findOrCreateFolder();
      } on DriveError catch (e) {
        return e;
      }
      throw StateError('no DriveError');
    }

    expect((await errorOf(MockClient((_) async => http.Response('{}', 401)))).kind, DriveErrorKind.unauthorized);
    expect((await errorOf(MockClient((_) async => http.Response('{"error":{"errors":[{"reason":"insufficientPermissions"}]}}', 403)))).kind, DriveErrorKind.unauthorized);
    final other = await errorOf(MockClient((_) async => http.Response('{"error":{"message":"Backend Error"}}', 500)));
    expect(other.kind, DriveErrorKind.other);
    expect(other.message, 'HTTP 500: Backend Error');
    expect((await errorOf(MockClient((_) async => throw http.ClientException('no route')))).kind, DriveErrorKind.offline);
  });
}
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/drive_test.dart`
Expected: compile error, `DriveClient` isn't defined.

- [ ] **Step 3: Implement** — add to `lib/drive.dart`: the imports at the top (below the header comment) and the class at the end:

```dart
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
```

```dart
/// Calls Drive with an OAuth access token for the drive.file scope.
class DriveClient {
  static const folderName = 'Nummi';
  static const _folderMime = 'application/vnd.google-apps.folder';
  static const _host = 'www.googleapis.com';
  final http.Client _http;
  final String _token;
  DriveClient(this._http, this._token);

  Map<String, String> get _auth => {'Authorization': 'Bearer $_token'};

  Future<http.Response> _send(Future<http.Response> Function() call) async {
    final http.Response r;
    try {
      r = await call();
    } on SocketException catch (e) {
      throw DriveError(DriveErrorKind.offline, e.message);
    } on http.ClientException catch (e) {
      throw DriveError(DriveErrorKind.offline, e.message);
    }
    if (r.statusCode < 300) return r;
    final scope = r.body.contains('insufficientPermissions') || r.body.contains('ACCESS_TOKEN_SCOPE_INSUFFICIENT');
    final kind = r.statusCode == 401 || (r.statusCode == 403 && scope) ? DriveErrorKind.unauthorized : DriveErrorKind.other;
    throw DriveError(kind, _errorMessage(r));
  }

  static String _errorMessage(http.Response r) {
    try {
      final m = (jsonDecode(r.body) as Map<String, dynamic>)['error']?['message'];
      if (m is String && m.isNotEmpty) return 'HTTP ${r.statusCode}: $m';
    } catch (_) {
      // not a JSON error body
    }
    return 'HTTP ${r.statusCode}';
  }

  static List<Map<String, dynamic>> _files(http.Response r) =>
      ((jsonDecode(r.body) as Map<String, dynamic>)['files'] as List).cast<Map<String, dynamic>>();

  /// Id of the "Nummi" folder in the Drive root, created when missing.
  Future<String> findOrCreateFolder() async {
    final q = "name = '$folderName' and mimeType = '$_folderMime' and trashed = false and 'root' in parents";
    final r = await _send(() => _http.get(Uri.https(_host, '/drive/v3/files', {'q': q, 'fields': 'files(id)', 'spaces': 'drive'}), headers: _auth));
    final found = _files(r);
    if (found.isNotEmpty) return found.first['id'] as String;
    final c = await _send(() => _http.post(
          Uri.https(_host, '/drive/v3/files', {'fields': 'id'}),
          headers: {..._auth, 'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode({'name': folderName, 'mimeType': _folderMime}),
        ));
    return (jsonDecode(c.body) as Map<String, dynamic>)['id'] as String;
  }

  /// Uploads [bytes] as [name] into [folderId]; returns the new file id.
  Future<String> upload(String folderId, String name, Uint8List bytes) async {
    final boundary = 'nummi-${Random.secure().nextInt(1 << 32).toRadixString(16)}${Random.secure().nextInt(1 << 32).toRadixString(16)}';
    final meta = jsonEncode({'name': name, 'parents': [folderId], 'mimeType': 'application/octet-stream'});
    final body = (BytesBuilder(copy: false)
          ..add(utf8.encode('--$boundary\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n$meta\r\n'))
          ..add(utf8.encode('--$boundary\r\nContent-Type: application/octet-stream\r\n\r\n'))
          ..add(bytes)
          ..add(utf8.encode('\r\n--$boundary--\r\n')))
        .takeBytes();
    final r = await _send(() => _http.post(
          Uri.https(_host, '/upload/drive/v3/files', {'uploadType': 'multipart', 'fields': 'id'}),
          headers: {..._auth, 'Content-Type': 'multipart/related; boundary=$boundary'},
          body: body,
        ));
    return (jsonDecode(r.body) as Map<String, dynamic>)['id'] as String;
  }

  /// Backup files (.nummi) in [folderId], newest first.
  Future<List<DriveFile>> list(String folderId) async {
    final r = await _send(() => _http.get(
          Uri.https(_host, '/drive/v3/files', {
            'q': "'$folderId' in parents and trashed = false",
            'fields': 'files(id,name,size,createdTime)',
            'orderBy': 'createdTime desc',
            'pageSize': '100',
            'spaces': 'drive',
          }),
          headers: _auth,
        ));
    return [
      for (final f in _files(r))
        if ((f['name'] as String).endsWith('.nummi'))
          DriveFile(
            id: f['id'] as String,
            name: f['name'] as String,
            size: int.tryParse('${f['size']}') ?? 0,
            created: DateTime.parse(f['createdTime'] as String).toLocal(),
          ),
    ];
  }

  Future<Uint8List> download(String fileId) async {
    final r = await _send(() => _http.get(Uri.https(_host, '/drive/v3/files/$fileId', {'alt': 'media'}), headers: _auth));
    return r.bodyBytes;
  }

  Future<void> delete(String fileId) => _send(() => _http.delete(Uri.https(_host, '/drive/v3/files/$fileId'), headers: _auth));
}
```

- [ ] **Step 4: Run the tests**

Run: `flutter test test/drive_test.dart && flutter analyze`
Expected: all pass, no analyzer issues.

- [ ] **Step 5: Commit** (ask the user first)

```bash
git add lib/drive.dart test/drive_test.dart
git commit -m "Add a small Google Drive REST client for backups"
```

---

### Task 4: Sign-in wrapper and config storage

**Files:**
- Create: `lib/google_auth.dart`
- Modify: `lib/vault.dart` (`SecureKeys`, after `setLanguage`)

**Interfaces:**
- Consumes: `googleWebClientId` (Task 1), `DriveError`, `DriveErrorKind`, `DriveCancelled` (Task 2).
- Produces: `abstract class DriveAuth { Future<String> connect(); Future<String?> token({bool interactive = false}); Future<bool> resumeSession(); Future<void> disconnect(); }`, `class GoogleDriveAuth implements DriveAuth`; `SecureKeys.driveConfig() → Future<String?>`, `SecureKeys.setDriveConfig(String json)`, `SecureKeys.clearDriveConfig()`.

No unit test here: `GoogleDriveAuth` only forwards to the plugin (checked on the emulator in Task 9) and `SecureKeys` needs the platform. `DriveAuth` is faked in Task 5.

- [ ] **Step 1: Create `lib/google_auth.dart`**

```dart
// Google sign-in for the Drive backups (google_sign_in 7): the account, consent to the
// drive.file scope and the access tokens for the Drive API.

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'drive.dart';
import 'google_config.dart';

abstract class DriveAuth {
  /// Account picker and consent screen; returns the account email.
  /// Throws [DriveCancelled] when the person closes them, [DriveError] on other failures.
  Future<String> connect();

  /// Access token for drive.file, or null when getting one needs the person.
  /// With [interactive] Google's consent screen may be shown.
  Future<String?> token({bool interactive = false});

  /// Finds again, without asking, the account connected earlier (after the app restarted).
  /// Only while the app is in the foreground.
  Future<bool> resumeSession();

  /// Signs out and revokes Nummi's access to Drive.
  Future<void> disconnect();
}

class GoogleDriveAuth implements DriveAuth {
  static const scopes = ['https://www.googleapis.com/auth/drive.file'];
  Future<void>? _init;
  GoogleSignInAccount? _account;

  GoogleSignIn get _signIn => GoogleSignIn.instance;

  Future<void> _ready() => _init ??= _signIn.initialize(serverClientId: googleWebClientId);

  GoogleSignInAuthorizationClient get _authz => _account?.authorizationClient ?? _signIn.authorizationClient;

  Future<T> _guard<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) throw DriveCancelled();
      throw DriveError(DriveErrorKind.other, e.description ?? e.code.name);
    }
  }

  @override
  Future<String> connect() => _guard(() async {
        await _ready();
        final a = await _signIn.authenticate(scopeHint: scopes);
        await a.authorizationClient.authorizeScopes(scopes);
        _account = a;
        return a.email;
      });

  @override
  Future<String?> token({bool interactive = false}) => _guard(() async {
        await _ready();
        final a = interactive ? await _authz.authorizeScopes(scopes) : await _authz.authorizationForScopes(scopes);
        return a?.accessToken;
      });

  @override
  Future<bool> resumeSession() async {
    try {
      await _ready();
      _account ??= await _signIn.attemptLightweightAuthentication();
    } catch (e) {
      debugPrint('Google session not resumed: $e');
    }
    return _account != null;
  }

  @override
  Future<void> disconnect() async {
    await _ready();
    _account = null;
    await _signIn.disconnect();
  }
}
```

- [ ] **Step 2: Add the config entry to `SecureKeys`** — in `lib/vault.dart`, add the key next to `_kLanguage` and the methods right after `setLanguage`:

```dart
  static const _kDrive = 'drive_backup_v1';
```

```dart
  /// Google Drive backup settings of this phone (JSON, see DriveBackupConfig), null when never set.
  static Future<String?> driveConfig() => _storage.read(key: _kDrive);
  static Future<void> setDriveConfig(String json) => _storage.write(key: _kDrive, value: json);
  static Future<void> clearDriveConfig() => _storage.delete(key: _kDrive);
```

- [ ] **Step 3: Analyze**

Run: `flutter analyze && flutter test`
Expected: no issues, all tests pass.

- [ ] **Step 4: Commit** (ask the user first)

```bash
git add lib/google_auth.dart lib/vault.dart
git commit -m "Add Google sign-in for Drive and the Drive settings storage"
```

---

### Task 5: `DriveBackupService`

**Files:**
- Create: `lib/drive_backup.dart`
- Test: `test/drive_backup_test.dart` (new)

**Interfaces:**
- Consumes: Tasks 1–4 (`makeBackup`, `makeBackupWithKey`, `deriveKey`, `randomBytes`, `saltLen`, `DriveClient`, `DriveError*`, `DriveAuth`, `GoogleDriveAuth`, `SecureKeys.*Drive*`, `DriveBackupConfig`, `isDue`, `toDelete`, `backupName`, `dataHash`, `offlineError`, `googleWebClientId`).
- Produces:
  - `abstract class DriveConfigStore { Future<DriveBackupConfig> load(); Future<void> save(DriveBackupConfig c); Future<void> clear(); }`, `class SecureDriveConfigStore implements DriveConfigStore`.
  - `class DriveBackupService extends ChangeNotifier` with: constructor `DriveBackupService({required DriveAuth auth, required DriveConfigStore store, required DriveClient Function(String token) clientFor, DateTime Function()? now})`, `factory DriveBackupService.google()`, `DriveBackupConfig config`, `bool running`, `bool get available`, `Future<void> load()`, `Future<void> connect()`, `Future<void> disconnect()`, `Future<void> setPassword(String password)`, `Future<void> disableAuto()`, `Future<void> setFrequency(BackupFrequency f)`, `Future<void> backupIfDue(Data data, {required bool foreground})` (never throws), `Future<void> backupNow(Data data, {String? password})` (throws `DriveError`/`DriveCancelled`), `Future<List<DriveFile>> listBackups()`, `Future<Uint8List> download(String fileId)`.

- [ ] **Step 1: Write the failing tests** — create `test/drive_backup_test.dart`:

```dart
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:nummi/auto_backup.dart';
import 'package:nummi/drive.dart';
import 'package:nummi/drive_backup.dart';
import 'package:nummi/google_auth.dart';
import 'package:nummi/model.dart';
import 'package:nummi/vault.dart';

class FakeAuth implements DriveAuth {
  String? tokenValue = 'tok';
  bool canResume = false;
  int resumes = 0;
  @override
  Future<String> connect() async => 'me@example.com';
  @override
  Future<String?> token({bool interactive = false}) async => tokenValue;
  @override
  Future<bool> resumeSession() async {
    resumes++;
    return canResume;
  }

  @override
  Future<void> disconnect() async {}
}

class MemoryStore implements DriveConfigStore {
  Map<String, dynamic>? saved;
  @override
  Future<DriveBackupConfig> load() async => saved == null ? DriveBackupConfig() : DriveBackupConfig.fromJson(saved!);
  @override
  Future<void> save(DriveBackupConfig c) async => saved = jsonDecode(jsonEncode(c.toJson())) as Map<String, dynamic>;
  @override
  Future<void> clear() async => saved = null;
}

/// In-memory Drive answering the requests DriveClient makes.
class FakeDrive {
  final files = <String, (String, DateTime, Uint8List)>{}; // id → name, created, content
  String? folderId;
  int failWith = 0; // HTTP status for every request (0 = work)
  bool offline = false;
  var _n = 0;
  late final client = MockClient(_handle);

  static int _indexOf(List<int> hay, List<int> needle, [int from = 0]) {
    for (var i = from; i + needle.length <= hay.length; i++) {
      var ok = true;
      for (var j = 0; j < needle.length && ok; j++) {
        ok = hay[i + j] == needle[j];
      }
      if (ok) return i;
    }
    return -1;
  }

  Future<http.Response> _handle(http.Request r) async {
    if (offline) throw http.ClientException('offline');
    if (failWith != 0) return http.Response('{"error":{"message":"boom"}}', failWith);
    final p = r.url.path;
    final q = r.url.queryParameters['q'] ?? '';
    if (r.method == 'GET' && p == '/drive/v3/files' && q.contains("name = 'Nummi'")) {
      return http.Response(jsonEncode({'files': [if (folderId != null) {'id': folderId}]}), 200);
    }
    if (r.method == 'POST' && p == '/drive/v3/files') {
      folderId = 'folder';
      return http.Response('{"id":"folder"}', 200);
    }
    if (r.method == 'POST' && p == '/upload/drive/v3/files') {
      final boundary = r.headers['content-type']!.split('boundary=').last;
      final b = r.bodyBytes;
      final name = RegExp(r'"name":"([^"]+)"').firstMatch(latin1.decode(b))!.group(1)!;
      final marker = utf8.encode('Content-Type: application/octet-stream\r\n\r\n');
      final start = _indexOf(b, marker) + marker.length;
      final end = b.length - utf8.encode('\r\n--$boundary--\r\n').length;
      final id = 'f${_n++}';
      files[id] = (name, DateTime(2026, 1, 1).add(Duration(minutes: _n)), Uint8List.fromList(b.sublist(start, end)));
      return http.Response(jsonEncode({'id': id}), 200);
    }
    if (r.method == 'GET' && p == '/drive/v3/files') {
      return http.Response(
          jsonEncode({
            'files': [
              for (final e in files.entries) {'id': e.key, 'name': e.value.$1, 'size': '${e.value.$3.length}', 'createdTime': e.value.$2.toUtc().toIso8601String()}
            ]
          }),
          200);
    }
    if (r.method == 'GET' && p.startsWith('/drive/v3/files/')) return http.Response.bytes(files[p.split('/').last]!.$3, 200);
    if (r.method == 'DELETE') {
      files.remove(p.split('/').last);
      return http.Response('', 204);
    }
    return http.Response('unexpected ${r.method} $p', 500);
  }
}

void main() {
  const password = 'correct horse 9';
  late Uint8List salt;
  late Uint8List key;
  setUpAll(() async {
    salt = randomBytes(saltLen);
    key = await deriveKey(password, salt);
  });

  late FakeAuth auth;
  late MemoryStore store;
  late FakeDrive drive;
  late DriveBackupService service;
  var clock = DateTime(2026, 11, 15, 21, 30);

  setUp(() {
    auth = FakeAuth();
    store = MemoryStore();
    drive = FakeDrive();
    clock = DateTime(2026, 11, 15, 21, 30);
    service = DriveBackupService(auth: auth, store: store, clientFor: (t) => DriveClient(drive.client, t), now: () => clock);
    service.config = DriveBackupConfig(
      enabled: true,
      frequency: BackupFrequency.everyChange,
      accountEmail: 'me@example.com',
      salt: Uint8List.fromList(salt),
      key: Uint8List.fromList(key),
    );
  });

  test('uploads a due backup that opens with the password, then waits for a change', () async {
    final d = Data.withDefaults();
    await service.backupIfDue(d, foreground: false);
    expect(drive.files, hasLength(1));
    final (name, _, bytes) = drive.files.values.single;
    expect(name, 'Nummi_Backup_2026-11-15_2130.nummi');
    expect((await readBackup(bytes, password)).toJson(), d.toJson());
    expect(service.config.lastSuccess, clock);
    expect(store.saved!['lastHash'], await dataHash(d));

    await service.backupIfDue(d, foreground: false);
    expect(drive.files, hasLength(1), reason: 'same data');
    d.settings.currency = 'CHF';
    await service.backupIfDue(d, foreground: false);
    expect(drive.files, hasLength(2));
  });

  test('nothing when automatic backups are off', () async {
    service.config.enabled = false;
    await service.backupIfDue(Data.withDefaults(), foreground: true);
    expect(drive.files, isEmpty);
  });

  test('keeps the newest 10 backups', () async {
    final d = Data.withDefaults();
    for (var i = 0; i < 12; i++) {
      d.settings.currency = 'C$i';
      clock = clock.add(const Duration(minutes: 1));
      await service.backupIfDue(d, foreground: false);
    }
    expect(drive.files, hasLength(10));
    expect(drive.files.keys, isNot(contains('f0')));
    expect(drive.files.keys, isNot(contains('f1')));
  });

  test('offline: the error is kept and the backup is tried again later', () async {
    drive.offline = true;
    final d = Data.withDefaults();
    await service.backupIfDue(d, foreground: false);
    expect(service.config.lastError, offlineError);
    expect(service.config.needsReconnect, isFalse);
    drive.offline = false;
    await service.backupIfDue(d, foreground: true);
    expect(drive.files, hasLength(1));
    expect(service.config.lastError, isNull);
  });

  test('access refused: automatic backups wait for a reconnection', () async {
    drive.failWith = 401;
    await service.backupIfDue(Data.withDefaults(), foreground: false);
    expect(service.config.needsReconnect, isTrue);
    drive.failWith = 0;
    await service.backupIfDue(Data.withDefaults(), foreground: true);
    expect(drive.files, isEmpty);
    await service.connect();
    expect(service.config.needsReconnect, isFalse);
  });

  test('no token while leaving the app: skipped quietly; in the foreground: reconnect', () async {
    auth.tokenValue = null;
    await service.backupIfDue(Data.withDefaults(), foreground: false);
    expect(auth.resumes, 0);
    expect(service.config.needsReconnect, isFalse);
    expect(service.config.lastError, isNull);
    await service.backupIfDue(Data.withDefaults(), foreground: true);
    expect(auth.resumes, 1);
    expect(service.config.needsReconnect, isTrue);
  });

  test('back up now with a password when automatic backups are off', () async {
    service.config
      ..enabled = false
      ..salt = null
      ..key = null;
    final d = Data.withDefaults();
    await service.backupNow(d, password: 'another pass 1');
    expect((await readBackup(drive.files.values.single.$3, 'another pass 1')).toJson(), d.toJson());
  });

  test('back up now reports errors', () async {
    drive.failWith = 500;
    await expectLater(service.backupNow(Data.withDefaults()), throwsA(isA<DriveError>()));
    expect(service.config.lastError, 'HTTP 500: boom');
  });

  test('list and download for a restore', () async {
    await service.backupIfDue(Data.withDefaults(), foreground: true);
    final list = await service.listBackups();
    expect(list.single.name, 'Nummi_Backup_2026-11-15_2130.nummi');
    expect(await service.download(list.single.id), drive.files.values.single.$3);
  });

  test('turning on and disconnecting', () async {
    service.config = DriveBackupConfig();
    await service.connect();
    expect(service.config.accountEmail, 'me@example.com');
    await service.setPassword(password);
    expect(service.config.canAutoBackup, isTrue);
    await service.setFrequency(BackupFrequency.weekly);
    expect(store.saved!['frequency'], 'weekly');
    await service.disableAuto();
    expect(service.config.key, isNull);
    await service.disconnect();
    expect(service.config.connected, isFalse);
    expect(store.saved, isNull);
  });
}
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/drive_backup_test.dart`
Expected: compile error, `package:nummi/drive_backup.dart` not found.

- [ ] **Step 3: Implement** — create `lib/drive_backup.dart`:

```dart
// Google Drive backups: connecting the account, automatic backups when due, and listing /
// downloading backups for a restore. No UI: AppState and the Backup screen call it.

import 'dart:convert';
import 'dart:typed_data';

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
    final s = await SecureKeys.driveConfig();
    return s == null ? DriveBackupConfig() : DriveBackupConfig.fromJson(jsonDecode(s) as Map<String, dynamic>);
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
  DriveBackupConfig config = DriveBackupConfig();
  bool running = false;

  DriveBackupService({required this.auth, required this.store, required this.clientFor, DateTime Function()? now}) : now = now ?? DateTime.now;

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
    config
      ..accountEmail = email
      ..needsReconnect = false
      ..lastError = null;
    await _save();
  }

  /// Revokes the access and forgets the account, the key and the settings.
  Future<void> disconnect() async {
    try {
      await auth.disconnect();
    } catch (e) {
      debugPrint('Google disconnect failed: $e');
    }
    config.key?.fillRange(0, config.key!.length, 0);
    config = DriveBackupConfig();
    await store.clear();
    notifyListeners();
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
    if (running || !config.canAutoBackup) return;
    running = true;
    try {
      final hash = await dataHash(data);
      if (!isDue(config, now(), hash)) return;
      final bytes = await makeBackupWithKey(data, config.salt!, config.key!);
      await _upload(bytes, hash, foreground: foreground);
    } catch (e) {
      if (e is! _NotNow) debugPrint('automatic Drive backup failed: $e');
    } finally {
      running = false;
      notifyListeners();
    }
  }

  /// "Back up now": uses the automatic backup key, or [password] when automatic backups are off.
  Future<void> backupNow(Data data, {String? password}) async {
    if (running) return;
    running = true;
    notifyListeners();
    try {
      final hash = await dataHash(data);
      final bytes = config.key != null ? await makeBackupWithKey(data, config.salt!, config.key!) : await makeBackup(data, password!);
      await _upload(bytes, hash, foreground: true, interactive: true);
    } finally {
      running = false;
      notifyListeners();
    }
  }

  Future<List<DriveFile>> listBackups() async {
    final c = await _client(foreground: true, interactive: true);
    return c.list(await c.findOrCreateFolder());
  }

  Future<Uint8List> download(String fileId) async => (await _client(foreground: true, interactive: true)).download(fileId);

  Future<DriveClient> _client({required bool foreground, bool interactive = false}) async {
    var token = await auth.token(interactive: interactive);
    if (token == null && !foreground) throw _NotNow();
    if (token == null && await auth.resumeSession()) token = await auth.token();
    if (token == null) throw DriveError(DriveErrorKind.unauthorized, 'not authorized');
    return clientFor(token);
  }

  Future<void> _upload(Uint8List bytes, String hash, {required bool foreground, bool interactive = false}) async {
    try {
      final c = await _client(foreground: foreground, interactive: interactive);
      final folder = await c.findOrCreateFolder();
      await c.upload(folder, backupName(now()), bytes);
      config
        ..lastSuccess = now()
        ..lastHash = hash
        ..lastError = null
        ..needsReconnect = false;
      await _save();
      try {
        for (final id in toDelete(await c.list(folder))) {
          await c.delete(id);
        }
      } catch (e) {
        debugPrint('old Drive backups not removed: $e');
      }
    } on DriveError catch (e) {
      if (e.kind == DriveErrorKind.unauthorized) {
        config.needsReconnect = true;
        config.lastError = null;
      } else {
        config.lastError = e.kind == DriveErrorKind.offline ? offlineError : e.message;
      }
      await _save();
      rethrow;
    }
  }
}
```

- [ ] **Step 4: Run the tests**

Run: `flutter test test/drive_backup_test.dart && flutter analyze`
Expected: all pass, no analyzer issues.

- [ ] **Step 5: Commit** (ask the user first)

```bash
git add lib/drive_backup.dart test/drive_backup_test.dart
git commit -m "Add the Drive backup service"
```

---

### Task 6: Wire the service into `AppState`

**Files:**
- Modify: `lib/state.dart` (class fields, constructor, `init`, `finishOnboarding`, `_loadAndOpen`, `paused`, `resumed`)
- Test: `test/drive_backup_test.dart`

**Interfaces:**
- Consumes: `DriveBackupService` (Task 5).
- Produces: `AppState({DriveBackupService? drive})`, `final DriveBackupService drive`, `finishOnboarding(..., String? driveBackupPassword)`.

- [ ] **Step 1: Write the failing tests** — append to `test/drive_backup_test.dart` (import `package:nummi/state.dart` at the top; the class above `main()`, the tests inside `main()`):

```dart
class RecordingDrive extends DriveBackupService {
  final calls = <bool>[];
  RecordingDrive() : super(auth: FakeAuth(), store: MemoryStore(), clientFor: (t) => DriveClient(MockClient((_) async => http.Response('', 500)), t));
  @override
  Future<void> backupIfDue(Data data, {required bool foreground}) async => calls.add(foreground);
}
```

```dart
  test('leaving the app and coming back check for a due Drive backup', () {
    final rec = RecordingDrive();
    final s = AppState(drive: rec)
      ..gate = Gate.open
      ..data = Data.withDefaults();
    s.paused();
    s.resumed();
    expect(rec.calls, [false, true]);
  });

  test('no Drive backup with sample data', () {
    final rec = RecordingDrive();
    final s = AppState(drive: rec)
      ..gate = Gate.open
      ..demo = true
      ..data = Data.withDefaults();
    s.paused();
    s.resumed();
    expect(rec.calls, isEmpty);
  });
```

- [ ] **Step 2: Run them to see them fail**

Run: `flutter test test/drive_backup_test.dart`
Expected: compile error, no named parameter `drive` in `AppState()`.

- [ ] **Step 3: Implement** in `lib/state.dart`:

Import (with the other local imports):

```dart
import 'drive_backup.dart';
```

Fields and constructor, at the top of `class AppState`:

```dart
  AppState({DriveBackupService? drive}) : drive = drive ?? DriveBackupService.google();

  /// Google Drive backups (settings kept on this phone, outside the encrypted data).
  final DriveBackupService drive;
```

In `init`, right after `applyLocale();` in the non-demo path (before `final dir = ...`):

```dart
    await drive.load();
```

`finishOnboarding`: add the named parameter `String? driveBackupPassword` to the signature, and right after `await _store!.save(data);`:

```dart
      // automatic Drive backup turned on while restoring from Drive on the welcome cards
      if (driveBackupPassword != null) await drive.setPassword(driveBackupPassword);
```

`_loadAndOpen`: just before the final `return null;`:

```dart
    unawaited(drive.backupIfDue(data, foreground: true));
```

Replace `paused()` with:

```dart
  /// App left (home button, other app, screen turned off).
  void paused() {
    if (_outside > 0) return;
    // The backup keeps a reference to the data, so lock() below may clear the screen meanwhile.
    if (gate == Gate.open && !demo) unawaited(drive.backupIfDue(data, foreground: false));
    if (!_canLock) return;
    if (data.settings.autoLockMinutes == 0) {
      lock(); // ask the PIN as soon as the app is left or the phone locked
    } else {
      _pausedAt = DateTime.now();
    }
  }
```

In `resumed()`, after the last `if / else if` block (the one that may call `lock()` or `save()`), append:

```dart
    if (gate == Gate.open) unawaited(drive.backupIfDue(data, foreground: true));
```

- [ ] **Step 4: Run all tests**

Run: `flutter test && flutter analyze`
Expected: all pass (the existing `AppState()` tests still build the default service without touching platform channels), no issues.

- [ ] **Step 5: Commit** (ask the user first)

```bash
git add lib/state.dart test/drive_backup_test.dart
git commit -m "Back up to Drive when the app is left or reopened"
```

---

### Task 7: Strings, Backup screen card, Settings entry

**Files:**
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_it.arb`
- Modify: `lib/format.dart` (after `fmtDate`)
- Create: `lib/screens/drive_section.dart`
- Modify: `lib/screens/data_screens.dart` (`BackupScreen.build`, `_SettingsScreenState.build`)

**Interfaces:**
- Consumes: `AppState.drive`, `DriveBackupService` API (Task 5), `askBackupPassword`, `confirmDialog`, `SectionCard`.
- Produces: `String fmtDateTime(DateTime t)` (format.dart); `String driveErrorText(AppLocalizations l, Object e)`, `String frequencyLabel(AppLocalizations l, BackupFrequency f)`, `Future<DriveFile?> pickDriveBackup(BuildContext context, List<DriveFile> files)`, `class DriveBackupCard extends StatelessWidget { const DriveBackupCard({super.key, required AppState state}); }` (lib/screens/drive_section.dart).

- [ ] **Step 1: Add the strings** — insert before the closing `}` of `lib/l10n/app_en.arb` (add a comma after the current last entry):

```json
  "googleDrive": "Google Drive",
  "driveBackupText": "Keep encrypted copies of your data in a \"Nummi\" folder on your Google Drive. Nummi can only see the files it creates there.",
  "connectDrive": "Connect Google Drive",
  "disconnectDrive": "Disconnect",
  "disconnectDriveQuestion": "Disconnect Google Drive?",
  "disconnectDriveText": "Automatic backups stop. The backups already on Drive stay there.",
  "driveConnectedAs": "Connected as {email}",
  "@driveConnectedAs": {
    "placeholders": {
      "email": {
        "type": "String"
      }
    }
  },
  "driveNotConnected": "Not connected",
  "automaticBackup": "Automatic backup",
  "automaticBackupHint": "When you leave the app, if your data changed",
  "driveAutoOff": "Automatic backup off",
  "backupFrequency": "Frequency",
  "freqEveryChange": "At every change",
  "freqDaily": "Daily",
  "freqWeekly": "Weekly",
  "freqMonthly": "Monthly",
  "backUpNow": "Back up now",
  "lastBackupAt": "Last backup: {when}",
  "@lastBackupAt": {
    "placeholders": {
      "when": {
        "type": "String"
      }
    }
  },
  "noDriveBackupYet": "No backup on Drive yet",
  "driveNoConnection": "no internet connection",
  "driveError": "Google Drive: {error}",
  "@driveError": {
    "placeholders": {
      "error": {
        "type": "String"
      }
    }
  },
  "driveLastAttemptFailed": "Last attempt failed: {error}. Nummi tries again next time.",
  "@driveLastAttemptFailed": {
    "placeholders": {
      "error": {
        "type": "String"
      }
    }
  },
  "driveReconnect": "Google refused the access: connect Google Drive again",
  "reconnectDrive": "Reconnect",
  "restoreFromDrive": "Restore from Google Drive",
  "chooseDriveBackup": "Choose a backup",
  "noDriveBackups": "No backups in the Nummi folder on Drive",
  "sizeKb": "{size} KB",
  "@sizeKb": {
    "placeholders": {
      "size": {
        "type": "String"
      }
    }
  },
  "changeBackupPassword": "Change backup password",
  "backupPasswordChanged": "The next backups use the new password",
  "driveBackupDone": "Backup saved to Google Drive",
  "driveBackupSettings": "Google Drive backup",
  "enableDriveAfterRestoreQuestion": "Turn on automatic backup?",
  "enableDriveAfterRestoreText": "Nummi will keep backing up to this Google Drive with the password you just used.",
  "turnOn": "Turn on"
```

and before the closing `}` of `lib/l10n/app_it.arb` (comma after the current last entry):

```json
  "googleDrive": "Google Drive",
  "driveBackupText": "Tieni copie cifrate dei tuoi dati in una cartella \"Nummi\" del tuo Google Drive. Nummi vede solo i file che crea lì.",
  "connectDrive": "Collega Google Drive",
  "disconnectDrive": "Scollega",
  "disconnectDriveQuestion": "Scollegare Google Drive?",
  "disconnectDriveText": "I backup automatici si fermano. I backup già su Drive restano lì.",
  "driveConnectedAs": "Collegato come {email}",
  "driveNotConnected": "Non collegato",
  "automaticBackup": "Backup automatico",
  "automaticBackupHint": "Quando esci dall'app, se i dati sono cambiati",
  "driveAutoOff": "Backup automatico spento",
  "backupFrequency": "Frequenza",
  "freqEveryChange": "Ad ogni modifica",
  "freqDaily": "Giornaliero",
  "freqWeekly": "Settimanale",
  "freqMonthly": "Mensile",
  "backUpNow": "Esegui backup ora",
  "lastBackupAt": "Ultimo backup: {when}",
  "noDriveBackupYet": "Nessun backup su Drive finora",
  "driveNoConnection": "nessuna connessione a internet",
  "driveError": "Google Drive: {error}",
  "driveLastAttemptFailed": "Ultimo tentativo non riuscito: {error}. Nummi riproverà la prossima volta.",
  "driveReconnect": "Google ha rifiutato l'accesso: ricollega Google Drive",
  "reconnectDrive": "Ricollega",
  "restoreFromDrive": "Ripristina da Google Drive",
  "chooseDriveBackup": "Scegli un backup",
  "noDriveBackups": "Nessun backup nella cartella Nummi di Drive",
  "sizeKb": "{size} KB",
  "changeBackupPassword": "Cambia password di backup",
  "backupPasswordChanged": "I prossimi backup useranno la nuova password",
  "driveBackupDone": "Backup salvato su Google Drive",
  "driveBackupSettings": "Backup su Google Drive",
  "enableDriveAfterRestoreQuestion": "Attivare il backup automatico?",
  "enableDriveAfterRestoreText": "Nummi continuerà a fare backup su questo Google Drive con la password appena usata.",
  "turnOn": "Attiva"
```

Run: `flutter gen-l10n && flutter test test/l10n_test.dart`
Expected: generation succeeds, "every language has the same texts" passes.

- [ ] **Step 2: Add `fmtDateTime`** — in `lib/format.dart`, right after `fmtDate`:

```dart
/// dd-MM-yyyy HH:mm
String fmtDateTime(DateTime t) => '${fmtDate(t)} ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
```

- [ ] **Step 3: Create `lib/screens/drive_section.dart`**

```dart
// "Google Drive" card of the Backup screen, and the Drive backup picker (also used on first run).

import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../auto_backup.dart';
import '../drive.dart';
import '../drive_backup.dart';
import '../format.dart';
import '../l10n/l10n.dart';
import '../state.dart';
import '../theme.dart';
import '../vault.dart';
import '../widgets.dart';
import 'data_screens.dart';

/// Text for a failed Drive call.
String driveErrorText(AppLocalizations l, Object e) =>
    l.driveError(e is DriveError && e.kind == DriveErrorKind.offline ? l.driveNoConnection : '$e');

String frequencyLabel(AppLocalizations l, BackupFrequency f) => switch (f) {
      BackupFrequency.everyChange => l.freqEveryChange,
      BackupFrequency.daily => l.freqDaily,
      BackupFrequency.weekly => l.freqWeekly,
      BackupFrequency.monthly => l.freqMonthly,
    };

/// Shows the backups found on Drive; returns the chosen one (null if cancelled).
Future<DriveFile?> pickDriveBackup(BuildContext context, List<DriveFile> files) => showDialog<DriveFile>(
      context: context,
      builder: (c) {
        final l = c.l10n;
        return AlertDialog(
          title: Text(l.chooseDriveBackup),
          content: files.isEmpty
              ? Text(l.noDriveBackups)
              : SizedBox(
                  width: double.maxFinite,
                  child: ListView(shrinkWrap: true, children: [
                    for (final f in files)
                      ListTile(
                        leading: const Icon(Icons.description_outlined),
                        title: Text(fmtDateTime(f.created)),
                        subtitle: Text(l.sizeKb('${(f.size + 1023) ~/ 1024}')),
                        onTap: () => Navigator.pop(c, f),
                      ),
                  ]),
                ),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(l.cancel))],
        );
      },
    );

class DriveBackupCard extends StatelessWidget {
  final AppState state;
  const DriveBackupCard({super.key, required this.state});

  DriveBackupService get drive => state.drive;

  /// Runs a Drive action (Google screens may appear) and reports the outcome.
  Future<bool> _run(Future<void> Function() action, {String? done}) async {
    try {
      await state.outside(action);
      if (done != null) state.notify(done);
      return true;
    } on DriveCancelled {
      return false;
    } catch (e) {
      state.notify(driveErrorText(appText, e), error: true);
      return false;
    }
  }

  Future<void> _toggleAuto(BuildContext context, bool on) async {
    if (!on) {
      await _run(drive.disableAuto);
      return;
    }
    final pw = await askBackupPassword(context, create: true);
    if (pw != null) await _run(() => drive.setPassword(pw));
  }

  Future<void> _changePassword(BuildContext context) async {
    final pw = await askBackupPassword(context, create: true);
    if (pw != null) await _run(() => drive.setPassword(pw), done: appText.backupPasswordChanged);
  }

  Future<void> _backupNow(BuildContext context) async {
    String? pw;
    if (drive.config.key == null) {
      pw = await askBackupPassword(context, create: true);
      if (pw == null) return;
    }
    await _run(() => drive.backupNow(state.data, password: pw), done: appText.driveBackupDone);
  }

  Future<void> _disconnect(BuildContext context) async {
    final l = context.l10n;
    if (await confirmDialog(context, l.disconnectDriveQuestion, l.disconnectDriveText, ok: l.disconnectDrive)) await _run(drive.disconnect);
  }

  Future<void> _restore(BuildContext context) async {
    var files = <DriveFile>[];
    if (!await _run(() async => files = await drive.listBackups()) || !context.mounted) return;
    final f = await pickDriveBackup(context, files);
    if (f == null || !context.mounted) return;
    final pw = await askBackupPassword(context, create: false);
    if (pw == null || !context.mounted) return;
    final l = context.l10n;
    if (!await confirmDialog(context, l.restoreBackupQuestion, l.restoreBackupReplaces, ok: l.restore)) return;
    var bytes = Uint8List(0);
    if (!await _run(() async => bytes = await drive.download(f.id))) return;
    try {
      await state.restore(bytes, pw);
      state.notify(appText.backupRestored);
    } on WrongPassword {
      state.notify(appText.wrongPasswordOrDamaged, error: true);
    } on CorruptFile catch (e) {
      state.notify(appText.invalidFile('$e'), error: true);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: drive,
        builder: (context, _) {
          final l = context.l10n;
          final cs = Theme.of(context).colorScheme;
          final c = drive.config;
          final off = state.demo || drive.running;
          const errorStyle = TextStyle(color: expenseColor);
          final status = c.needsReconnect
              ? Text(l.driveReconnect, style: errorStyle)
              : c.lastError != null
                  ? Text(l.driveLastAttemptFailed(c.lastError == offlineError ? l.driveNoConnection : c.lastError!), style: errorStyle)
                  : Text(c.lastSuccess == null ? l.noDriveBackupYet : l.lastBackupAt(fmtDateTime(c.lastSuccess!)), style: TextStyle(color: cs.onSurfaceVariant));
          return SectionCard(
            title: l.googleDrive,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text(l.driveBackupText, style: TextStyle(color: cs.onSurfaceVariant)),
              const SizedBox(height: 12),
              if (!c.connected)
                FilledButton.icon(onPressed: off ? null : () => _run(drive.connect), icon: const Icon(Icons.add_to_drive), label: Text(l.connectDrive))
              else ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.account_circle_outlined),
                  title: Text(l.driveConnectedAs(c.accountEmail!)),
                  trailing: TextButton(onPressed: off ? null : () => _disconnect(context), child: Text(l.disconnectDrive)),
                ),
                if (c.needsReconnect)
                  OutlinedButton.icon(onPressed: off ? null : () => _run(drive.connect), icon: const Icon(Icons.refresh), label: Text(l.reconnectDrive)),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.automaticBackup),
                  subtitle: Text(l.automaticBackupHint),
                  value: c.enabled,
                  onChanged: off ? null : (v) => _toggleAuto(context, v),
                ),
                if (c.enabled) ...[
                  DropdownButtonFormField<BackupFrequency>(
                    initialValue: c.frequency,
                    decoration: InputDecoration(labelText: l.backupFrequency),
                    items: [for (final f in BackupFrequency.values) DropdownMenuItem(value: f, child: Text(frequencyLabel(l, f)))],
                    onChanged: off ? null : (f) => f == null ? null : drive.setFrequency(f),
                  ),
                  Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: off ? null : () => _changePassword(context), child: Text(l.changeBackupPassword))),
                ],
                const SizedBox(height: 4),
                status,
                if (drive.running) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
                const SizedBox(height: 12),
                FilledButton.icon(onPressed: off ? null : () => _backupNow(context), icon: const Icon(Icons.cloud_upload_outlined), label: Text(l.backUpNow)),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: drive.running ? null : () => _restore(context),
                  icon: const Icon(Icons.cloud_download_outlined),
                  label: Text(l.restoreFromDrive),
                ),
              ],
            ]),
          );
        },
      );
}
```

- [ ] **Step 4: Add the card to the Backup screen** — in `lib/screens/data_screens.dart` add `import 'drive_section.dart';` with the other screen imports, and in `BackupScreen.build`, right after the "restore backup" `SectionCard(...)` and before `if (state.demo) Padding(...)`:

```dart
        if (state.drive.available) ...[
          const SizedBox(height: 12),
          DriveBackupCard(state: state),
        ],
```

- [ ] **Step 5: Add the Settings entry** — in `_SettingsScreenState.build`, right before `header(l.security),`:

```dart
        if (s.drive.available) ...[
          header(l.backup),
          ListenableBuilder(
            listenable: s.drive,
            builder: (context, _) => ListTile(
              leading: const Icon(Icons.add_to_drive),
              title: Text(l.driveBackupSettings),
              subtitle: Text(!s.drive.config.connected
                  ? l.driveNotConnected
                  : s.drive.config.enabled
                      ? frequencyLabel(l, s.drive.config.frequency)
                      : l.driveAutoOff),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => BackupScreen(state: s))),
            ),
          ),
        ],
```

- [ ] **Step 6: Check it builds and the tests pass**

Temporarily set `const googleWebClientId = 'test';` in `lib/google_config.dart` so the card is visible, then:

Run: `flutter analyze && flutter test && flutter build apk --debug`
Expected: no issues, all tests pass, APK built. Start `Pixel_10a_API_37`, find its serial with `adb devices`, `adb -s emulator-XXXX install -r build/app/outputs/flutter-apk/app-debug.apk`, open Backup and Settings and take `adb -s emulator-XXXX exec-out screencap -p > shot.png` screenshots (in the scratchpad) in Italian and English: the card and the entry appear, texts are not cut. (Sign-in will fail with this fake id — expected.) **Set `googleWebClientId` back to `''`.**

- [ ] **Step 7: Commit** (ask the user first)

```bash
git add lib/l10n/app_en.arb lib/l10n/app_it.arb lib/l10n/app_localizations*.dart lib/format.dart lib/screens/drive_section.dart lib/screens/data_screens.dart
git commit -m "Add the Google Drive section to the Backup screen and Settings"
```

(The generated `app_localizations*.dart` files are tracked in git, so they are committed with the ARB files.)

---

### Task 8: Restore from Drive on first run

**Files:**
- Modify: `lib/screens/lock.dart` (`_OnboardingScreenState`)

**Interfaces:**
- Consumes: `pickDriveBackup`, `driveErrorText` (Task 7), `AppState.drive`, `finishOnboarding(driveBackupPassword:)` (Task 6), `confirmDialog(context, title, body, {ok, danger})`.

- [ ] **Step 1: Add state and the restore method** — in `lib/screens/lock.dart` add the imports `import '../drive.dart';`, `import '../widgets.dart';` (for `confirmDialog`) and `import 'drive_section.dart';`. In `_OnboardingScreenState` add next to `restored`:

```dart
  String? drivePassword; // backup password to keep backing up to Drive with, after a Drive restore
```

and, after `_restoreBackup()`:

```dart
  /// Connects Google Drive, lets the person pick a backup and reads it with the password.
  Future<void> _restoreFromDrive() async {
    final s = widget.state;
    setState(() {
      reading = true;
      error = null;
    });
    try {
      final files = await s.outside(() async {
        await s.drive.connect();
        return s.drive.listBackups();
      });
      if (!mounted) return;
      setState(() => reading = false);
      final f = await pickDriveBackup(context, files);
      if (f == null || !mounted) return;
      final pw = await askBackupPassword(context, create: false);
      if (pw == null || !mounted) return;
      setState(() => reading = true);
      final bytes = await s.outside(() => s.drive.download(f.id));
      final d = await readBackup(bytes, pw);
      if (!mounted) return;
      setState(() => reading = false);
      final auto = await confirmDialog(context, appText.enableDriveAfterRestoreQuestion, appText.enableDriveAfterRestoreText, ok: appText.turnOn, danger: false);
      if (!mounted) return;
      setState(() {
        restored = d;
        drivePassword = auto ? pw : null;
        step = 4;
      });
    } on DriveCancelled {
      // closed by the person
    } on WrongPassword {
      if (mounted) setState(() => error = appText.wrongPasswordOrDamaged);
    } on CorruptFile catch (e) {
      if (mounted) setState(() => error = appText.invalidFile('$e'));
    } catch (e) {
      if (mounted) setState(() => error = driveErrorText(appText, e));
    } finally {
      if (mounted) setState(() => reading = false);
    }
  }
```

- [ ] **Step 2: Pass the password when finishing** — replace `_finish` with:

```dart
  Future<void> _finish(bool bio) async {
    await widget.state.finishOnboarding(currency: currency, accountName: account.text, pin: firstPin!, useBiometric: bio, restored: restored, driveBackupPassword: drivePassword);
  }
```

and in `_restoreBackup()` (file restore) set `drivePassword = null;` inside the `setState` that sets `restored = d`.

- [ ] **Step 3: Add the button** — in `build`, right after the `OutlinedButton.icon(... label: Text(l.restoreABackup))`:

```dart
        if (widget.state.drive.available) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: reading ? null : _restoreFromDrive,
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46)),
            icon: const Icon(Icons.add_to_drive),
            label: Text(l.restoreFromDrive),
          ),
        ],
```

- [ ] **Step 4: Analyze and test**

Run: `flutter analyze && flutter test`
Expected: no issues, all pass.

- [ ] **Step 5: Commit** (ask the user first)

```bash
git add lib/screens/lock.dart
git commit -m "Allow restoring from Google Drive on first launch"
```

---

### Task 9: Docs, security texts, Google Cloud setup and check on the emulator

**Files:**
- Modify: `MECHANICS.md` ("Left out on purpose", "Security"), `CLAUDE.md`
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_it.arb` (`securityInfo`, `aboutText`)
- Create: `docs/google-drive-setup.md`
- Modify: `lib/google_config.dart` (real Web client id, from the user)

- [ ] **Step 1: Update `MECHANICS.md`**

In "Left out on purpose", make the first bullet say that the only network use is the optional backup to the person's own Google Drive, and replace the bullet `* Daily "no operations today" reminder notification and automatic backups: not built yet.` with `* Daily "no operations today" reminder notification: not built yet. Automatic backups exist only towards Google Drive (below), not to a local folder.`

In "Security", replace `FLAG_SECURE in release builds (no screenshots, hidden in recent apps); no INTERNET permission in release; allowBackup=false + data-extraction rules.` with `FLAG_SECURE in release builds (no screenshots, hidden in recent apps); allowBackup=false + data-extraction rules.` and append:

```markdown
* **Google Drive backup** (optional, Backup screen): Google sign-in (google_sign_in 7) with the
  `drive.file` scope only, files in a visible "Nummi" folder, newest 10 kept. Only `NMB1` files
  encrypted with the backup password leave the phone (Google sees name, date and size). The
  release build has the INTERNET permission for this; nothing goes online until Drive is connected.
  Automatic backups: the backup password is asked once; its Argon2id key and salt are kept in
  Keystore-backed storage (never inside the data or the backups), so each backup is just an
  XChaCha20-Poly1305 seal. They run when the app is left, and on unlock / return if one is due
  (data changed and every change / daily / weekly / monthly passed); no background work, since
  the data only changes while the app is used. Settings of this phone: `drive_backup_v1` in
  secure storage (`lib/auto_backup.dart`, `lib/drive_backup.dart`).
```

- [ ] **Step 2: Update the in-app security texts** — in `app_en.arb` replace in `securityInfo` the sentence `No internet connection, no ads, no automatic cloud backup.` with `No ads. The app goes online only if you connect Google Drive, and only to upload backups encrypted with your backup password.`; in `app_it.arb` replace `Nessuna connessione a internet, nessuna pubblicità, nessun backup automatico nel cloud.` with `Nessuna pubblicità. L'app va online solo se colleghi Google Drive, e solo per caricare backup cifrati con la tua password di backup.`. In `aboutText`, replace the last sentence: en `Everything stays on the phone, encrypted.` → `Everything stays on the phone, encrypted, with optional encrypted backups on your Google Drive.`; it `Tutto resta sul telefono, cifrato.` → `Tutto resta sul telefono, cifrato, con backup cifrati facoltativi sul tuo Google Drive.`

- [ ] **Step 3: Write `docs/google-drive-setup.md`**

```markdown
# Google Drive backup — Google Cloud setup

Nummi signs in with Google and calls the Drive API, so Google must know the app. One-time setup:

1. Open https://console.cloud.google.com/, create a project (e.g. "Nummi").
2. APIs & Services › Library › **Google Drive API** › Enable.
3. APIs & Services › OAuth consent screen (Google Auth Platform): app name "Nummi", user type
   External, your email as support and developer contact. Data access › Add scope
   `https://www.googleapis.com/auth/drive.file`. Audience › **Publish app** (to production):
   `drive.file` is not a sensitive scope, so no verification is needed, and authorizations in
   "testing" mode expire after 7 days.
4. Clients › Create client › **Android**: package name `it.nummi.app`, SHA-1 of the signing key.
   Release and debug builds are both signed with `~/.android/debug.keystore`:
   `keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android -keypass android`
   (today `3E:C7:B5:0D:F1:33:AE:0B:08:B6:65:8F:B2:78:CE:56:1F:57:1B:3B`). A new signing key
   needs a new Android client with its SHA-1.
5. Clients › Create client › **Web application** (no redirect URIs). Copy its client id
   (`….apps.googleusercontent.com`) into `googleWebClientId` in `lib/google_config.dart`.
   Android sign-in uses it as `serverClientId`; it is not a secret.

While `googleWebClientId` is empty the Google Drive features are hidden.
```

- [ ] **Step 4: Update `CLAUDE.md`** — in the bullet list at the top add:

```markdown
* Google Drive backup: `drive.dart` (REST), `google_auth.dart` (sign-in), `auto_backup.dart`
  (rules), `drive_backup.dart` (service); Google Cloud setup in `docs/google-drive-setup.md`.
```

- [ ] **Step 5: Analyze and test**

Run: `flutter analyze && flutter test`
Expected: no issues, all pass.

- [ ] **Step 6: Google Cloud setup with the user** — walk the user through `docs/google-drive-setup.md` and get the Web client id from them; put it in `lib/google_config.dart`.

- [ ] **Step 7: Check on the emulator** — `Pixel_3_API_29` (Play Store image; the user must add a Google account in the emulator's Android settings, or sign in from the Google picker). Build `flutter build apk --debug`, install with `adb -s emulator-XXXX install -r ...`, then check and screenshot:
  1. Backup › Connect Google Drive → account picker and consent → "Connected as …".
  2. Back up now → a `Nummi_Backup_….nummi` file in the "Nummi" folder of drive.google.com.
  3. Automatic backup on (password), frequency "At every change", add an operation, press Home → a new file appears; press Home again without changes → no new file.
  4. Turn wifi/data off in the emulator, change something, leave → the card shows "no internet connection"; turn it back on, reopen → the backup is made.
  5. Restore from Google Drive in the Backup screen → data replaced.
  6. Clear the app data (`adb -s emulator-XXXX shell pm clear it.nummi.app`), open → "Restore from Google Drive" on the welcome cards → pick, password, turn on automatic backup, create PIN → data back, Backup card shows automatic backup on.
  7. Kill the app (`adb -s emulator-XXXX shell am force-stop it.nummi.app`), reopen, change something and leave → the backup still works (silent token / session resume after a restart).
  8. Release build (`flutter build apk --release`) installs over it and Drive still works.

If step 7 fails because the silent token needs the account, record it and fix `GoogleDriveAuth` before going on.

- [ ] **Step 8: Commit** (ask the user first)

```bash
git add MECHANICS.md CLAUDE.md docs/google-drive-setup.md lib/l10n/app_en.arb lib/l10n/app_it.arb lib/google_config.dart
git commit -m "Document the Google Drive backup and its security model"
```
