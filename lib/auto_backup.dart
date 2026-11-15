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

/// The chosen interval has passed since the last upload (also when the clock was set back
/// before it). Cheap: checked before hashing the data.
bool intervalElapsed(DriveBackupConfig c, DateTime now) {
  final last = c.lastSuccess;
  if (last == null || last.isAfter(now)) return true;
  final next = switch (c.frequency) {
    BackupFrequency.everyChange => last,
    BackupFrequency.daily => last.add(const Duration(days: 1)),
    BackupFrequency.weekly => last.add(const Duration(days: 7)),
    BackupFrequency.monthly => _oneMonthAfter(last),
  };
  return !now.isBefore(next);
}

/// An automatic backup is due when it is possible, the data changed since the last upload
/// and the chosen interval has passed.
bool isDue(DriveBackupConfig c, DateTime now, String hash) => c.canAutoBackup && hash != c.lastHash && intervalElapsed(c, now);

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
