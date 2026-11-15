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
String driveErrorText(AppLocalizations l, Object e) => switch (e) {
      DriveError(kind: DriveErrorKind.offline) => l.driveError(l.driveNoConnection),
      DriveError(kind: DriveErrorKind.unauthorized) => l.driveReconnect,
      _ => l.driveError('$e'),
    };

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
    } on DriveBusy {
      state.notify(appText.driveBusy);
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
    if (!await confirmDialog(context, l.disconnectDriveQuestion, l.disconnectDriveText, ok: l.disconnectDrive)) return;
    var revoked = true;
    await _run(() async => revoked = await drive.disconnect());
    if (!revoked) state.notify(appText.driveRevokeFailed, error: true);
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
                  // A long address goes on the second line and is cut with "…".
                  title: Text(l.driveConnectedAs(c.accountEmail!), maxLines: 2, overflow: TextOverflow.ellipsis),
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
