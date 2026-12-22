import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../brand.dart';
import '../format.dart';
import '../l10n/l10n.dart';
import '../model.dart';
import '../state.dart';
import '../theme.dart';
import '../vault.dart';
import '../widgets.dart';
import 'drive_section.dart';
import 'lock.dart';

String _stamp() {
  final n = DateTime.now();
  String d2(int v) => v.toString().padLeft(2, '0');
  return '${n.year}${d2(n.month)}${d2(n.day)}_${d2(n.hour)}${d2(n.minute)}';
}

/// Saves bytes where the person chooses (system file dialog), or shares them.
Future<void> _deliver(BuildContext context, AppState s, String name, Uint8List bytes, String mime, {required bool share}) async {
  try {
    if (share) {
      final dir = await getTemporaryDirectory();
      final f = File('${dir.path}${Platform.pathSeparator}$name');
      await f.writeAsBytes(bytes, flush: true);
      await s.outside(() => SharePlus.instance.share(ShareParams(files: [XFile(f.path, mimeType: mime)], subject: name)));
    } else {
      final uri = await s.outside(() => FilePicker.saveFile(fileName: name, bytes: bytes, mimeType: mime, dialogTitle: appText.saveFileTitle(name)));
      if (uri != null) s.notify(appText.savedFile(name));
    }
  } catch (e) {
    s.notify(appText.operationFailed('$e'), error: true);
  }
}

/// Lets the person pick a file and returns its bytes (null if cancelled).
Future<Uint8List?> pickFileBytes(AppState s) async {
  final files = await s.outside(() => FilePicker.pickFiles());
  if (files.isEmpty) return null;
  return files.first.readAsBytes();
}

/// Asks the backup password; [create] also asks to repeat it and shows its strength.
Future<String?> askBackupPassword(BuildContext context, {required bool create}) => showDialog<String>(
      context: context,
      builder: (c) => _PasswordDialog(create: create),
    );

class _PasswordDialog extends StatefulWidget {
  final bool create;
  const _PasswordDialog({required this.create});
  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final a = TextEditingController();
  final b = TextEditingController();
  String? error;
  bool obscure = true;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return AlertDialog(
        title: Text(l.backupPassword),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (widget.create)
            Text(l.backupPasswordHint, style: const TextStyle(fontSize: 13)),
          const SizedBox(height: 10),
          TextField(
            controller: a,
            obscureText: obscure,
            autofocus: true,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: l.password,
              suffixIcon: IconButton(icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined), onPressed: () => setState(() => obscure = !obscure)),
            ),
          ),
          if (widget.create) ...[
            const SizedBox(height: 6),
            LinearProgressIndicator(value: passwordStrength(a.text) / 4, color: passwordStrength(a.text) < 2 ? expenseColor : incomeColor),
            const SizedBox(height: 10),
            TextField(controller: b, obscureText: obscure, decoration: InputDecoration(labelText: l.repeatPassword)),
          ],
          if (error != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(error!, style: const TextStyle(color: expenseColor))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
            onPressed: () {
              if (widget.create && a.text.length < minBackupPasswordLength) return setState(() => error = l.passwordMinLength('$minBackupPasswordLength'));
              if (widget.create && a.text != b.text) return setState(() => error = l.passwordsDontMatch);
              if (a.text.isEmpty) return;
              Navigator.pop(context, a.text);
            },
            child: Text(l.ok),
          ),
        ],
      );
  }
}

class BackupScreen extends StatelessWidget {
  final AppState state;
  const BackupScreen({super.key, required this.state});

  Future<void> _create(BuildContext context, {required bool share}) async {
    final pw = await askBackupPassword(context, create: true);
    if (pw == null) return;
    final bytes = await state.backupBytes(pw);
    if (!context.mounted) return;
    await _deliver(context, state, 'Nummi_Backup_${_stamp()}.nummi', bytes, 'application/octet-stream', share: share);
  }

  Future<void> _restore(BuildContext context) async {
    final bytes = await pickFileBytes(state);
    if (bytes == null || !context.mounted) return;
    final pw = await askBackupPassword(context, create: false);
    if (pw == null || !context.mounted) return;
    final l = context.l10n;
    if (!await confirmDialog(context, l.restoreBackupQuestion, l.restoreBackupReplaces, ok: l.restore)) return;
    try {
      await state.restore(bytes, pw);
      state.notify(l.backupRestored);
    } on WrongPassword {
      state.notify(l.wrongPasswordOrDamaged, error: true);
    } on CorruptFile catch (e) {
      state.notify(l.invalidFile('$e'), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(l.backup)),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SectionCard(
          title: l.createBackup,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(l.createBackupText, style: TextStyle(color: cs.onSurfaceVariant)),
            const SizedBox(height: 12),
            FilledButton.icon(onPressed: state.demo ? null : () => _create(context, share: false), icon: const Icon(Icons.save_alt), label: Text(l.saveToFolder)),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
              onPressed: state.demo ? null : () => _create(context, share: true),
              icon: const Icon(Icons.share_outlined),
              label: Text(l.createAndSend),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: l.restoreBackup,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(l.restoreBackupText, style: TextStyle(color: cs.onSurfaceVariant)),
            const SizedBox(height: 12),
            FilledButton.icon(onPressed: () => _restore(context), icon: const Icon(Icons.restore), label: Text(l.chooseFile)),
          ]),
        ),
        if (state.drive.available) ...[
          const SizedBox(height: 12),
          DriveBackupCard(state: state),
        ],
        if (state.demo) Padding(padding: const EdgeInsets.all(12), child: Text(l.backupNotInDemo, style: TextStyle(color: cs.onSurfaceVariant))),
      ]),
    );
  }
}

class ImportExportScreen extends StatefulWidget {
  final AppState state;
  const ImportExportScreen({super.key, required this.state});
  @override
  State<ImportExportScreen> createState() => _ImportExportScreenState();
}

class _ImportExportScreenState extends State<ImportExportScreen> {
  bool expenses = true, incomes = true;
  int? account;
  DateTime? from, to;
  List<CsvRow>? preview;
  int bad = 0, dup = 0;

  List<Operation> get selection {
    final f = OpFilter()
      ..expenses = expenses
      ..incomes = incomes
      ..account = account
      ..from = from
      ..to = to;
    return widget.state.data.filtered(f, sort: SortBy.dateAsc);
  }

  Future<void> _export({required bool share}) async {
    final l = context.l10n;
    final ok = await confirmDialog(context, l.exportCsvQuestion, l.exportCsvWarning, ok: l.export, danger: false);
    if (!ok || !mounted) return;
    final csv = widget.state.exportCsv(selection);
    await _deliver(context, widget.state, 'Nummi_${_stamp()}.csv', Uint8List.fromList(utf8.encode('﻿$csv')), 'text/csv', share: share);
  }

  Future<void> _pickImport() async {
    final bytes = await pickFileBytes(widget.state);
    if (bytes == null) return;
    final text = utf8.decode(bytes, allowMalformed: true);
    final r = widget.state.parseCsv(text);
    setState(() {
      preview = r.rows;
      bad = r.bad;
      dup = r.duplicates;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = widget.state;
    final d = s.data;
    final cs = Theme.of(context).colorScheme;
    Widget date(String label, DateTime? v, ValueChanged<DateTime?> set) => Expanded(
          child: InkWell(
            onTap: () async {
              final r = await showDatePicker(context: context, initialDate: v ?? today(), firstDate: DateTime(2000), lastDate: DateTime(2100));
              if (r != null) setState(() => set(dateOnly(r)));
            },
            child: InputDecorator(decoration: InputDecoration(labelText: label), child: Text(v == null ? '—' : fmtDate(v))),
          ),
        );
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.importExport),
          bottom: TabBar(labelColor: Colors.white, unselectedLabelColor: Colors.white70, indicatorColor: brandGold, tabs: [Tab(text: l.export), Tab(text: l.import)]),
        ),
        body: TabBarView(children: [
          ListView(padding: const EdgeInsets.all(16), children: [
            Row(children: [
              Expanded(child: CheckboxListTile(contentPadding: EdgeInsets.zero, value: expenses, title: Text(l.expenses), onChanged: (v) => setState(() => expenses = v ?? true))),
              Expanded(child: CheckboxListTile(contentPadding: EdgeInsets.zero, value: incomes, title: Text(l.incomes), onChanged: (v) => setState(() => incomes = v ?? true))),
            ]),
            DropdownButtonFormField<int?>(
              initialValue: account,
              decoration: InputDecoration(labelText: l.account),
              items: [DropdownMenuItem<int?>(value: null, child: Text(l.allIncludedAccounts)), for (final a in d.accounts) DropdownMenuItem<int?>(value: a.id, child: Text(a.name))],
              onChanged: (v) => setState(() => account = v),
            ),
            const SizedBox(height: 12),
            Row(children: [date(l.dateFrom, from, (v) => from = v), const SizedBox(width: 10), date(l.dateTo, to, (v) => to = v)]),
            const SizedBox(height: 12),
            Text(l.exportInfo(l.operationsCount(selection.length), l.csvColumns), style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5)),
            const SizedBox(height: 16),
            FilledButton.icon(onPressed: () => _export(share: false), icon: const Icon(Icons.save_alt), label: Text(l.exportToFolder)),
            const SizedBox(height: 8),
            OutlinedButton.icon(style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)), onPressed: () => _export(share: true), icon: const Icon(Icons.share_outlined), label: Text(l.exportAndSend)),
          ]),
          ListView(padding: const EdgeInsets.all(16), children: [
            Text(l.importInfo(l.csvColumns), style: TextStyle(color: cs.onSurfaceVariant)),
            const SizedBox(height: 16),
            FilledButton.icon(onPressed: _pickImport, icon: const Icon(Icons.file_open_outlined), label: Text(l.chooseCsvFile)),
            if (preview != null) ...[
              const SizedBox(height: 16),
              SectionCard(
                title: l.preview,
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(l.validRows('${preview!.length}'), style: const TextStyle(color: incomeColor, fontWeight: FontWeight.w600)),
                  Text(l.invalidRows('$bad'), style: TextStyle(color: bad > 0 ? expenseColor : cs.onSurfaceVariant)),
                  Text(l.duplicateRows('$dup'), style: TextStyle(color: cs.onSurfaceVariant)),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: preview!.isEmpty
                        ? null
                        : () async {
                            final n = s.importRows(preview!);
                            await s.save();
                            s.notify(l.importedOperations(n));
                            setState(() => preview = null);
                          },
                    child: Text(l.import),
                  ),
                ]),
              ),
            ],
          ]),
        ]),
      ),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  final AppState state;
  const SettingsScreen({super.key, required this.state});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  void initState() {
    super.initState();
    widget.state.refreshBiometric();
  }

  /// Asks one PIN per step: 'old' (checked), 'new' (not too easy), 'repeat' (must match 'new').
  Future<List<String>?> _askPins(List<String> steps) async {
    final values = <String>[];
    String? error;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) {
          final step = steps[values.length];
          return Dialog(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: PinPad(
                key: ValueKey('${values.length}$error'),
                title: switch (step) {
                  'old' => appText.currentPin,
                  'new' => appText.newPin('$pinLength'),
                  _ => appText.repeatNewPin,
                },
                error: error,
                onComplete: (p) async {
                  if (step == 'old' && !await SecureKeys.verifyPin(p)) {
                    final w = await SecureKeys.waitSeconds();
                    set(() => error = w > 0 ? appText.tooManyAttempts('$w') : appText.wrongPin);
                    return;
                  }
                  if (step == 'new' && isWeakPin(p)) {
                    set(() => error = appText.pinTooEasy);
                    return;
                  }
                  if (step == 'repeat' && p != values.last) {
                    set(() {
                      values.removeLast();
                      error = appText.pinsDontMatch;
                    });
                    return;
                  }
                  values.add(p);
                  error = null;
                  if (values.length == steps.length) {
                    if (c.mounted) Navigator.pop(c, true);
                  } else {
                    set(() {});
                  }
                },
              ),
            ),
          );
        },
      ),
    );
    return ok == true ? values : null;
  }

  Future<void> _changePin() async {
    final v = await _askPins(['old', 'new', 'repeat']);
    if (v == null) return;
    final e = await widget.state.changePin(v[0], v[1]);
    widget.state.notify(e ?? appText.pinUpdated, error: e != null);
  }

  Future<void> _disablePin() async {
    final ok = await confirmDialog(
      context,
      context.l10n.disablePinQuestion,
      context.l10n.disablePinWarning,
      ok: context.l10n.turnOff,
    );
    if (!ok) return;
    final v = await _askPins(['old']);
    if (v == null) return;
    final e = await widget.state.disablePin(v[0]);
    widget.state.notify(e ?? appText.pinTurnedOff, error: e != null);
    if (mounted) setState(() {});
  }

  Future<void> _enablePin() async {
    final v = await _askPins(['new', 'repeat']);
    if (v == null) return;
    await widget.state.enablePin(v[0]);
    widget.state.notify(appText.pinTurnedOn);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = widget.state;
    final st = s.data.settings;
    final cs = Theme.of(context).colorScheme;
    void save() {
      s.save();
      setState(() {});
    }

    Widget header(String t) => Padding(padding: const EdgeInsets.fromLTRB(16, 20, 16, 6), child: Text(t, style: TextStyle(color: accentOf(context), fontWeight: FontWeight.w700)));
    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: ListView(children: [
        header(l.general),
        ListTile(
          leading: const Icon(Icons.translate),
          title: Text(l.language),
          trailing: DropdownButton<String>(
            value: s.language,
            items: [
              DropdownMenuItem(value: systemLanguage, child: Text(l.languageSystem)),
              for (final code in appLanguages) DropdownMenuItem(value: code, child: Text(languageNames[code]!)),
            ],
            onChanged: (v) => s.setLanguage(v ?? systemLanguage),
          ),
        ),
        ListTile(
          leading: const Icon(Icons.currency_exchange),
          title: Text(l.currency),
          trailing: DropdownButton<String>(
            value: currencies.contains(st.currency) ? st.currency : currencies.first,
            items: [for (final c in currencies) DropdownMenuItem(value: c, child: Text(c))],
            onChanged: (v) {
              st.currency = v ?? st.currency;
              save();
            },
          ),
        ),
        ListTile(
          leading: const Icon(Icons.event_note),
          title: Text(l.firstDayOfMonth),
          subtitle: Text(l.firstDayOfMonthHint),
          trailing: DropdownButton<int>(
            value: st.firstDayOfMonth,
            items: [for (var i = 1; i <= 28; i++) DropdownMenuItem(value: i, child: Text('$i'))],
            onChanged: (v) {
              st.firstDayOfMonth = v ?? 1;
              s.cursor = today();
              save();
            },
          ),
        ),
        ListTile(
          leading: const Icon(Icons.brightness_6_outlined),
          title: Text(l.theme),
          trailing: SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.brightness_auto)),
              ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode_outlined)),
              ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode_outlined)),
            ],
            selected: {st.themeMode},
            onSelectionChanged: (v) {
              st.themeMode = v.first;
              save();
            },
          ),
        ),
        header(l.mainScreen),
        SwitchListTile(secondary: const Icon(Icons.swap_vert), title: Text(l.categoryFirstLine), value: st.categoryFirstLine, onChanged: (v) {
          st.categoryFirstLine = v;
          save();
        }),
        SwitchListTile(secondary: const Icon(Icons.local_offer_outlined), title: Text(l.hideTags), value: st.hideTags, onChanged: (v) {
          st.hideTags = v;
          save();
        }),
        SwitchListTile(secondary: const Icon(Icons.swap_horiz), title: Text(l.excludeTransfers), value: st.excludeTransfersFromStats, onChanged: (v) {
          st.excludeTransfersFromStats = v;
          save();
        }),
        SwitchListTile(secondary: const Icon(Icons.merge_type), title: Text(l.netByCategory), subtitle: Text(l.netByCategoryHint), value: st.netByCategory, onChanged: (v) {
          st.netByCategory = v;
          save();
        }),
        header(l.newOperation),
        SwitchListTile(secondary: const Icon(Icons.title), title: Text(l.titleFromCategory), value: st.titleFromCategory, onChanged: (v) {
          st.titleFromCategory = v;
          save();
        }),
        SwitchListTile(secondary: const Icon(Icons.rule), title: Text(l.titleRequired), value: st.titleRequired, onChanged: (v) {
          st.titleRequired = v;
          save();
        }),
        header(l.plannedOperations),
        ListTile(
          leading: const Icon(Icons.event_repeat),
          title: Text(l.monthsAhead),
          trailing: DropdownButton<int>(
            value: st.plannedMonthsAhead,
            items: [for (final m in [1, 2, 3, 6, 12, 24]) DropdownMenuItem(value: m, child: Text('$m'))],
            onChanged: (v) {
              st.plannedMonthsAhead = v ?? 12;
              save();
            },
          ),
        ),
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
        header(l.security),
        SwitchListTile(
          secondary: const Icon(Icons.lock_outline),
          title: Text(l.requirePin),
          subtitle: Text(s.pinOn ? l.pinOnText : l.pinOffText),
          value: s.pinOn,
          onChanged: s.demo ? null : (v) => v ? _enablePin() : _disablePin(),
        ),
        ListTile(leading: const Icon(Icons.pin_outlined), title: Text(l.changePin), enabled: !s.demo && s.pinOn, onTap: _changePin),
        SwitchListTile(
          secondary: const Icon(Icons.fingerprint),
          title: Text(l.fingerprintUnlock),
          subtitle: Text(!s.pinOn
              ? l.turnOnPinFirst
              : s.biometricAvailable
                  ? l.pinStillValid
                  : l.noFingerprintSettingsHint),
          value: s.biometricOn,
          onChanged: s.demo || !s.pinOn
              ? null
              : (v) async {
                  final e = await s.setBiometric(v);
                  if (e != null) s.notify(e, error: true);
                  if (mounted) setState(() {});
                },
        ),
        ListTile(
          leading: const Icon(Icons.timer_outlined),
          title: Text(l.askPinAgain),
          subtitle: Text(l.askPinAgainHint),
          enabled: s.pinOn,
          trailing: DropdownButton<int>(
            value: [0, 1, 5, 15].contains(st.autoLockMinutes) ? st.autoLockMinutes : 0,
            items: [for (final m in [0, 1, 5, 15]) DropdownMenuItem(value: m, child: Text(m == 0 ? l.immediately : l.afterMinutes('$m')))],
            onChanged: !s.pinOn
                ? null
                : (v) {
                    st.autoLockMinutes = v ?? 0;
                    save();
                  },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            l.securityInfo,
            style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5),
          ),
        ),
      ]),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(context.l10n.about)),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          const Center(child: NummiAppIcon(size: 88)),
          const SizedBox(height: 14),
          const Center(child: NummiWordmark(fontSize: 36)),
          const SizedBox(height: 4),
          Center(child: Text(context.l10n.version(appVersion))),
          const SizedBox(height: 24),
          Text(context.l10n.aboutText),
        ]),
      );
}
