import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:nummi/auto_backup.dart';
import 'package:nummi/drive.dart';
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
    test('clock set back: due when the data changed', () {
      final c = cfg(last: DateTime(2027, 1, 1), hash: 'old');
      expect(isDue(c, now, 'h'), isTrue);
      expect(isDue(c, now, 'old'), isFalse);
    });
    test('interval check without the data hash', () {
      expect(intervalElapsed(cfg(), now), isTrue, reason: 'no backup yet');
      expect(intervalElapsed(cfg(last: DateTime(2026, 11, 15, 10, 0)), now), isFalse);
      expect(intervalElapsed(cfg(last: DateTime(2026, 11, 14, 21, 30)), now), isTrue);
      expect(intervalElapsed(cfg(f: BackupFrequency.everyChange, last: now), now), isTrue);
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
}
