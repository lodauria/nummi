import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:nummi/auto_backup.dart';
import 'package:nummi/drive.dart';
import 'package:nummi/drive_backup.dart';
import 'package:nummi/google_auth.dart';
import 'package:nummi/l10n/app_localizations.dart';
import 'package:nummi/model.dart';
import 'package:nummi/screens/drive_section.dart';
import 'package:nummi/state.dart';
import 'package:nummi/vault.dart';

class FakeAuth implements DriveAuth {
  String? tokenValue = 'tok';
  String? tokenAfterClear; // token handed out once the cached one is cleared
  Object? tokenError;
  Completer<void>? tokenGate; // when set, token requests wait for it
  Object? disconnectError;
  String email = 'me@example.com';
  final tokenCalls = <(String?, bool)>[]; // (email, interactive)
  final cleared = <String>[];
  final log = <String>[];
  @override
  Future<String> connect() async => email;
  @override
  Future<String?> token({required String? email, bool interactive = false}) async {
    tokenCalls.add((email, interactive));
    log.add('token');
    await tokenGate?.future;
    if (tokenError != null) throw tokenError!;
    return tokenValue;
  }

  @override
  Future<void> clearToken(String token) async {
    cleared.add(token);
    tokenValue = tokenAfterClear ?? tokenValue;
  }

  @override
  Future<void> disconnect() async {
    log.add('disconnect');
    if (disconnectError != null) throw disconnectError!;
  }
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
  int unauthorizedRequests = 0; // the next requests answered with 401
  String? uploadAnswer; // body of a 200 answer to uploads, instead of the new file id
  bool offline = false;
  Completer<void>? uploadGate; // when set, uploads wait for it
  final tokens = <String>[]; // Authorization header of each request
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
    tokens.add(r.headers['Authorization'] ?? '');
    if (offline) throw http.ClientException('offline');
    if (unauthorizedRequests > 0) {
      unauthorizedRequests--;
      return http.Response('{"error":{"message":"Invalid Credentials"}}', 401);
    }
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
      await uploadGate?.future;
      if (uploadAnswer != null) return http.Response(uploadAnswer!, 200);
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

class RecordingDrive extends DriveBackupService {
  final calls = <bool>[];
  RecordingDrive() : super(auth: FakeAuth(), store: MemoryStore(), clientFor: (t) => DriveClient(MockClient((_) async => http.Response('', 500)), t));
  @override
  Future<void> backupIfDue(Data data, {required bool foreground}) async => calls.add(foreground);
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
    expect(auth.cleared, ['tok'], reason: 'the token is renewed once before giving up');
    expect(service.config.needsReconnect, isTrue);
    drive.failWith = 0;
    await service.backupIfDue(Data.withDefaults(), foreground: true);
    expect(drive.files, isEmpty);
    await service.connect();
    expect(service.config.needsReconnect, isFalse);
  });

  test('no token while leaving the app: skipped quietly; in the foreground: reconnect, without prompting', () async {
    auth.tokenValue = null;
    await service.backupIfDue(Data.withDefaults(), foreground: false);
    expect(service.config.needsReconnect, isFalse);
    expect(service.config.lastError, isNull);
    await service.backupIfDue(Data.withDefaults(), foreground: true);
    expect(service.config.needsReconnect, isTrue);
    expect(auth.tokenCalls, [('me@example.com', false), ('me@example.com', false)]);
  });

  test('tokens are asked for the connected account; only buttons may prompt', () async {
    final d = Data.withDefaults();
    await service.backupIfDue(d, foreground: false);
    d.settings.currency = 'CHF';
    await service.backupIfDue(d, foreground: true);
    expect(auth.tokenCalls, [('me@example.com', false), ('me@example.com', false)]);
    d.settings.currency = 'USD';
    await service.backupNow(d);
    await service.listBackups();
    expect(auth.tokenCalls.skip(2), [('me@example.com', true), ('me@example.com', true)]);
  });

  test('a stale token is cleared and the request tried again once', () async {
    drive.unauthorizedRequests = 1;
    auth.tokenAfterClear = 'fresh';
    await service.backupIfDue(Data.withDefaults(), foreground: false);
    expect(drive.files, hasLength(1));
    expect(auth.cleared, ['tok']);
    expect(drive.tokens.first, 'Bearer tok');
    expect(drive.tokens.skip(1), everyElement('Bearer fresh'));
    expect(auth.tokenCalls, [('me@example.com', false), ('me@example.com', false)]);
    expect(service.config.needsReconnect, isFalse);
    expect(service.config.lastError, isNull);
  });

  test('a stalled Drive request ends as offline and frees the service', () async {
    final s = DriveBackupService(
      auth: auth,
      store: store,
      clientFor: (t) => DriveClient(MockClient((_) => Completer<http.Response>().future), t, timeout: const Duration(milliseconds: 20)),
      now: () => clock,
    )..config = service.config;
    await s.backupIfDue(Data.withDefaults(), foreground: true);
    expect(s.running, isFalse);
    expect(s.config.lastError, offlineError);
  });

  test('a stalled token request ends as offline and frees the service', () async {
    auth.tokenGate = Completer<void>();
    final s = DriveBackupService(auth: auth, store: store, clientFor: (t) => DriveClient(drive.client, t), now: () => clock, authTimeout: const Duration(milliseconds: 20))
      ..config = service.config;
    await s.backupIfDue(Data.withDefaults(), foreground: false);
    expect(s.running, isFalse);
    expect(s.config.lastError, offlineError);
  });

  test('an unexpected Drive answer is recorded', () async {
    drive.uploadAnswer = 'not json';
    await service.backupIfDue(Data.withDefaults(), foreground: false);
    expect(service.running, isFalse);
    expect(service.config.lastError, isNotNull);
    expect(service.config.lastError, isNot(offlineError));
    expect(store.saved!['lastError'], service.config.lastError);
  });

  test('any other failure is recorded too', () async {
    auth.tokenError = StateError('plugin');
    await service.backupIfDue(Data.withDefaults(), foreground: true);
    expect(service.running, isFalse);
    expect(service.config.lastError, 'StateError');
    expect(store.saved!['lastError'], 'StateError');
  });

  test('back up now while a backup runs: busy, nothing extra uploaded', () async {
    drive.uploadGate = Completer<void>();
    var notified = 0;
    service.addListener(() => notified++);
    final auto = service.backupIfDue(Data.withDefaults(), foreground: true);
    expect(service.running, isTrue);
    expect(notified, 1, reason: 'the card disables its buttons');
    await expectLater(service.backupNow(Data.withDefaults()), throwsA(isA<DriveBusy>()));
    drive.uploadGate!.complete();
    await auto;
    expect(drive.files, hasLength(1));
    expect(service.running, isFalse);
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
    expect(await service.disconnect(), isTrue);
    expect(service.config.connected, isFalse);
    expect(store.saved, isNull);
  });

  test('disconnecting asks a token for the account first, so its access can be revoked', () async {
    expect(await service.disconnect(), isTrue);
    expect(auth.log, ['token', 'disconnect']);
    expect(auth.tokenCalls, [('me@example.com', false)]);
  });

  test('revoking fails: disconnected on this phone, and reported', () async {
    await store.save(service.config);
    auth.disconnectError = Exception('no network');
    expect(await service.disconnect(), isFalse);
    expect(service.config.connected, isFalse);
    expect(service.config.key, isNull);
    expect(store.saved, isNull);
  });

  test('disconnecting during a backup leaves nothing behind', () async {
    drive.uploadGate = Completer<void>();
    final running = service.backupIfDue(Data.withDefaults(), foreground: true);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await service.disconnect();
    drive.uploadGate!.complete();
    await running;
    expect(store.saved, isNull);
    expect(service.config.connected, isFalse);
    expect(service.config.lastHash, isNull);
  });

  test('reconnecting as another account backs up again', () async {
    final d = Data.withDefaults();
    await service.backupIfDue(d, foreground: true);
    expect(drive.files, hasLength(1));
    await service.connect();
    expect(service.config.lastHash, isNotNull, reason: 'same account');
    auth.email = 'other@example.com';
    await service.connect();
    expect(service.config.lastHash, isNull);
    await service.backupIfDue(d, foreground: true);
    expect(drive.files, hasLength(2));
  });

  test('leaving the app and coming back check for a due Drive backup', () {
    final rec = RecordingDrive();
    final s = AppState(drive: rec)
      ..gate = Gate.open
      ..data = Data.withDefaults();
    s.paused();
    s.resumed();
    expect(rec.calls, [false, true]);
  });

  test('Drive errors are shown in the app language', () {
    final l = lookupAppLocalizations(const Locale('it'));
    expect(driveErrorText(l, DriveError(DriveErrorKind.unauthorized, 'not authorized')), l.driveReconnect);
    expect(driveErrorText(l, DriveError(DriveErrorKind.offline, 'timeout')), l.driveError(l.driveNoConnection));
    expect(driveErrorText(l, DriveError(DriveErrorKind.other, 'HTTP 500: boom')), l.driveError('HTTP 500: boom'));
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
}
