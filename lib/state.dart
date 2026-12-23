// App state: first run, PIN / fingerprint lock, encrypted saving, auto-lock, backup and CSV.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:path_provider/path_provider.dart';

import 'drive_backup.dart';
import 'format.dart';
import 'l10n/l10n.dart';
import 'model.dart';
import 'stats.dart';
import 'vault.dart';

enum Gate { loading, onboarding, locked, open }

class AppState extends ChangeNotifier {
  AppState({DriveBackupService? drive}) : drive = drive ?? DriveBackupService.google();

  /// Google Drive backups (settings kept on this phone, outside the encrypted data).
  final DriveBackupService drive;

  Gate gate = Gate.loading;
  Data data = Data();
  DataStore? _store;
  bool demo = false;
  bool busy = false;
  bool biometricAvailable = false;
  bool biometricOn = false;
  bool pinOn = false;
  static const _fp = MethodChannel('nummi/fingerprint');
  int _outside = 0;
  File? dataFile;
  DateTime lastActivity = DateTime.now();
  DateTime? _pausedAt;
  Timer? _timer;
  final messages = StreamController<(String, bool)>.broadcast();

  /// Language choice ('system', 'en', 'it'). Kept on the device, outside the encrypted data, so
  /// the lock screen and the first-run screens use it too.
  String language = systemLanguage;
  Locale locale = const Locale('en');

  /// Applies [language] (and the phone language when following it) to [locale] and [appText].
  void applyLocale() {
    locale = resolveLocale(language, WidgetsBinding.instance.platformDispatcher.locale);
    appText = lookupAppLocalizations(locale);
  }

  Future<void> setLanguage(String choice) async {
    language = choice;
    applyLocale();
    notifyListeners();
    await SecureKeys.setLanguage(choice);
  }

  /// The phone language changed (only matters when following it).
  void phoneLocaleChanged() {
    applyLocale();
    notifyListeners();
  }

  /// The month shown by every tab; Riepilogo and Report can show the year around it instead.
  DateTime cursor = today();

  /// The filter shared by the three tabs and the detail page.
  final OpFilter homeFilter = OpFilter();

  /// What Riepilogo, Report and the detail page show: [data] seen through [homeFilter].
  Data get statData => data.filteredBy(homeFilter);

  Period get month => monthPeriod(cursor, data.settings.firstDayOfMonth);

  /// The tabs go from the month of the first operation to the current month.
  bool get canShiftForward => month.hasNextUpTo(today());
  bool get canShiftBack => month.hasPreviousFrom(data.firstOperationDate());

  void shiftMonth(int delta) {
    if (delta > 0 && !canShiftForward) return;
    if (delta < 0 && !canShiftBack) return;
    final p = month;
    // Calendar days, not 24 hours: a day lasts 23 or 25 hours when the clocks change.
    cursor = delta > 0
        ? DateTime(p.end.year, p.end.month, p.end.day + 1)
        : DateTime(p.start.year, p.start.month, p.start.day - 1);
    notifyListeners();
  }

  /// Shows the month containing [day] (chosen in the month picker).
  void showMonth(DateTime day) {
    cursor = dateOnly(day);
    notifyListeners();
  }

  /// Riepilogo and Report show the year of [month] instead of the month.
  bool summaryByYear = false;

  int get shownYear => month.start.year;
  Period get year => statYear(shownYear, data.settings.firstDayOfMonth);
  bool get canShiftYearForward => year.hasNextUpTo(today());
  bool get canShiftYearBack => year.hasPreviousFrom(data.firstOperationDate());

  /// Moves [cursor] by [delta] years, keeping the month (never past today).
  void shiftYear(int delta) {
    if (delta > 0 && !canShiftYearForward) return;
    if (delta < 0 && !canShiftYearBack) return;
    // day capped at 28 so the date stays in the same month period
    final c = DateTime(cursor.year + delta, cursor.month, cursor.day > 28 ? 28 : cursor.day);
    final now = today();
    cursor = c.isAfter(now) ? now : c;
    notifyListeners();
  }

  void setSummaryByYear(bool byYear) {
    summaryByYear = byYear;
    notifyListeners();
  }

  Future<void> init({bool screenshotDemo = false}) async {
    if (screenshotDemo) {
      applyLocale();
      startDemo();
      return;
    }
    language = await SecureKeys.language() ?? systemLanguage;
    applyLocale();
    await drive.load();
    final dir = await getApplicationSupportDirectory();
    dataFile = File('${dir.path}${Platform.pathSeparator}nummi.vault');
    await refreshBiometric();
    pinOn = await SecureKeys.hasPin();
    biometricOn = pinOn && biometricAvailable && await SecureKeys.biometricEnabled();
    final hasFile = await dataFile!.exists();
    if (hasFile && pinOn) {
      gate = Gate.locked;
    } else if (hasFile && await SecureKeys.pinDisabled()) {
      // PIN turned off by the person: open directly (the file stays encrypted on disk).
      final e = await _loadAndOpen();
      if (e != null) {
        gate = Gate.onboarding;
        notify(e, error: true);
      }
    } else {
      gate = Gate.onboarding;
    }
    notifyListeners();
  }

  /// Fingerprint usable = sensor present and at least one fingerprint enrolled in Android.
  Future<void> refreshBiometric() async {
    try {
      var ok = false;
      if (Platform.isAndroid) {
        // Android's own fingerprint API (MainActivity, channel nummi/fingerprint): the
        // support library used by plugins says "no hardware" on some Android 7/8 phones.
        final st = await _fp.invokeMapMethod<String, bool>('status');
        ok = (st?['hardware'] ?? false) && (st?['enrolled'] ?? false);
      } else {
        ok = (await LocalAuthentication().getAvailableBiometrics()).isNotEmpty;
      }
      biometricAvailable = ok;
    } catch (e) {
      debugPrint('biometric check failed: $e');
      biometricAvailable = false;
    }
    debugPrint('biometric available: $biometricAvailable');
    if (!biometricAvailable) biometricOn = false;
    notifyListeners();
  }

  void notify(String msg, {bool error = false}) => messages.add((msg, error));

  /// Runs something that opens another app or system screen (file picker, share sheet,
  /// fingerprint prompt) without the app locking itself meanwhile.
  Future<T> outside<T>(Future<T> Function() action) async {
    _outside++;
    try {
      return await action();
    } finally {
      // the resume event arrives just after the action completes
      Future.delayed(const Duration(milliseconds: 800), () => _outside--);
    }
  }

  /// First run: creates the data with the chosen currency and account name, protected by [pin].
  /// With [restored] (a backup read during the first run) that data is used as it is instead:
  /// accounts, categories, operations, templates, recurring orders and settings.
  Future<void> finishOnboarding({required String currency, required String accountName, required String pin, required bool useBiometric, Data? restored, String? driveBackupPassword}) async {
    busy = true;
    notifyListeners();
    try {
      await SecureKeys.setPin(pin);
      await SecureKeys.setBiometric(useBiometric);
      pinOn = true;
      biometricOn = useBiometric;
      final Data d;
      if (restored != null) {
        d = restored;
        // book the recurring operations that fell due since the backup was made
        d.materializeRecurring(today());
      } else {
        d = Data.withDefaults(accountName: accountName.trim().isEmpty ? null : accountName.trim());
        d.settings.currency = currency;
      }
      d.settings.onboarded = true;
      _store = DataStore(dataFile!, await SecureKeys.dataKey());
      data = d;
      await _store!.save(data);
      _opened();
      // automatic Drive backup turned on while restoring from Drive on the welcome cards; the
      // data is already saved, so a failure here must not undo the first run
      if (driveBackupPassword != null) {
        try {
          await drive.setPassword(driveBackupPassword);
        } catch (e) {
          debugPrint('automatic Drive backup not turned on: ${e.runtimeType}');
          notify(appText.driveAutoNotEnabled, error: true);
        }
      }
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Returns null on success, or an error message.
  Future<String?> unlockWithPin(String pin) async {
    final wait = await SecureKeys.waitSeconds();
    if (wait > 0) return appText.tooManyAttempts('$wait');
    busy = true;
    notifyListeners();
    try {
      if (!await SecureKeys.verifyPin(pin)) {
        final w = await SecureKeys.waitSeconds();
        if (w > 0) return appText.tooManyAttempts('$w');
        final f = await SecureKeys.failures();
        return appText.wrongPinAttemptsLeft(maxFailedAttempts - f % maxFailedAttempts);
      }
      return await _loadAndOpen();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  /// Asks for the fingerprint. Returns null when it succeeded.
  Future<String?> checkBiometric(String reason) async {
    try {
      final ok = await outside(() async => Platform.isAndroid
          ? (await _fp.invokeMethod<bool>('authenticate', {
                'title': reason,
                'subtitle': appText.fingerprintTouchSensor,
                'cancel': appText.fingerprintUsePin,
                'retry': appText.fingerprintRetry,
              }) ??
              false)
          : await LocalAuthentication().authenticate(localizedReason: reason, biometricOnly: true, persistAcrossBackgrounding: true));
      return ok ? null : appText.fingerprintNotRecognized;
    } catch (e) {
      debugPrint('biometric error: $e');
      return appText.fingerprintUnavailable('$e');
    }
  }

  Future<String?> unlockWithBiometric() async {
    final e = await checkBiometric(appText.unlockNummi);
    if (e != null) return e;
    busy = true;
    notifyListeners();
    try {
      return await _loadAndOpen();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<String?> _loadAndOpen() async {
    try {
      _store = DataStore(dataFile!, await SecureKeys.dataKey());
      data = await _store!.load() ?? Data.withDefaults();
    } on WrongPassword {
      return appText.dataKeyMismatch;
    } on CorruptFile catch (e) {
      return appText.invalidDataFile('$e');
    }
    _opened();
    final n = data.materializeRecurring(today());
    if (n > 0) {
      await save();
      notify(appText.recurringBooked(n));
    }
    unawaited(drive.backupIfDue(data, foreground: true));
    return null;
  }

  void startDemo() {
    data = demoData(today());
    demo = true;
    _opened();
    notifyListeners();
  }

  void _opened() {
    gate = Gate.open;
    cursor = today();
    lastActivity = DateTime.now();
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _tick());
  }

  void touch() => lastActivity = DateTime.now();

  bool get _canLock => gate == Gate.open && !demo && pinOn;

  void _tick() {
    if (!_canLock || _outside > 0) return;
    final m = data.settings.autoLockMinutes;
    if (m > 0 && DateTime.now().difference(lastActivity) >= Duration(minutes: m)) {
      lock();
      notify(appText.lockedForInactivity);
    }
  }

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

  void resumed() {
    final p = _pausedAt;
    _pausedAt = null;
    if (gate == Gate.locked) {
      refreshBiometric();
      return;
    }
    if (gate != Gate.open || demo) return;
    if (_canLock && p != null && DateTime.now().difference(p) >= Duration(minutes: data.settings.autoLockMinutes)) {
      lock();
    } else if (data.materializeRecurring(today()) > 0) {
      save();
    }
    if (gate == Gate.open) unawaited(drive.backupIfDue(data, foreground: true));
  }

  void lock() {
    if (!demo && !pinOn) return; // nothing to lock without a PIN
    _timer?.cancel();
    if (_store != null) _store!.key.fillRange(0, _store!.key.length, 0);
    _store = null;
    data = Data();
    final wasDemo = demo;
    demo = false;
    gate = wasDemo ? Gate.onboarding : Gate.locked;
    notifyListeners();
  }

  /// Saves (encrypted) after every change. Demo data is never saved.
  Future<void> save() async {
    data.sort();
    notifyListeners();
    final s = _store;
    if (s == null) return;
    try {
      await s.save(data);
    } catch (e) {
      notify(appText.saveFailed('$e'), error: true);
    }
  }

  Future<String?> changePin(String oldPin, String newPin) async {
    if (demo) return appText.notAvailableInDemo;
    if (!await SecureKeys.verifyPin(oldPin)) return appText.currentPinWrong;
    await SecureKeys.setPin(newPin);
    return null;
  }

  /// Turns the PIN back on with a new PIN.
  Future<void> enablePin(String pin) async {
    await SecureKeys.setPin(pin);
    pinOn = true;
    notifyListeners();
  }

  /// Turns the PIN off after checking the current one.
  Future<String?> disablePin(String currentPin) async {
    if (!await SecureKeys.verifyPin(currentPin)) return appText.currentPinWrong;
    await SecureKeys.disablePin();
    pinOn = false;
    biometricOn = false;
    notifyListeners();
    return null;
  }

  /// Turning the fingerprint on asks for it once, to be sure it works.
  Future<String?> setBiometric(bool on) async {
    if (on) {
      await refreshBiometric();
      if (!biometricAvailable) return appText.noFingerprintEnrolled;
      final e = await checkBiometric(appText.confirmFingerprintToUse);
      if (e != null) return e;
    }
    biometricOn = on;
    await SecureKeys.setBiometric(on);
    notifyListeners();
    return null;
  }

  // ------------------------------------------------------------- backup & CSV

  Future<Uint8List> backupBytes(String password) => makeBackup(data, password);

  Future<void> restore(Uint8List bytes, String password) async {
    final d = await readBackup(bytes, password);
    data = d;
    data.materializeRecurring(today());
    await save();
  }

  /// Header in the app language (the category name is repeated on purpose for the parent column).
  /// The importer skips any header, whatever its language.
  static String get csvHeader => appText.csvHeader;

  /// `;`-separated, no quotes, date dd-MM-yyyy, type 0 income / 1 expense, amount with a dot
  /// (12.50), category empty when uncategorized, parent category empty for main categories, tags
  /// separated by spaces. Operations of special categories (transfers, opening balance,
  /// adjustments) are left out.
  String exportCsv(List<Operation> ops) {
    String clean(String s) {
      s = s.replaceAll(';', ',').replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
      if (s.isNotEmpty && '=+@'.contains(s[0])) s = "'$s"; // spreadsheet formula guard
      return s;
    }

    String d2(int v) => v.toString().padLeft(2, '0');
    final b = StringBuffer('$csvHeader\n');
    final sorted = [...ops]..sort((a, b) => a.date.compareTo(b.date) != 0 ? a.date.compareTo(b.date) : a.id.compareTo(b.id));
    for (final o in sorted) {
      final c = data.category(o.category);
      if (c != null && c.special != SpecialCat.none) continue;
      final parent = c?.parent == null ? '' : data.categoryName(c!.parent);
      b.write([
        '${d2(o.date.day)}-${d2(o.date.month)}-${o.date.year}',
        o.type == OpType.income ? '0' : '1',
        clean(o.title),
        '${o.amountCents ~/ 100}.${d2(o.amountCents % 100)}',
        clean(o.note),
        clean(c?.name ?? ''),
        clean(parent),
        clean(data.accountName(o.account)),
        o.tags.map(clean).join(' '),
      ].join(';'));
      b.write('\n');
    }
    return b.toString();
  }

  /// Reads a CSV in the export layout (see [exportCsv]).
  CsvImport parseCsv(String text) {
    if (text.startsWith('﻿')) text = text.substring(1);
    final rows = <CsvRow>[];
    var bad = 0, dup = 0;
    final seen = <String>{
      for (final o in data.operations) _dupKey(o.date, o.type, o.amountCents, o.title, data.accountName(o.account)),
    };
    final lines = const LineSplitter().convert(text);
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.trim().isEmpty) continue;
      var f = line.split(';');
      // Fields are never quoted: a ';' inside a title makes extra columns.
      if (f.length > 9) f = [f[0], f[1], f.sublist(2, f.length - 6).join(';'), ...f.sublist(f.length - 6)];
      final type = f.length > 1 ? f[1].trim() : '';
      if (rows.isEmpty && bad == 0 && dup == 0 && type != '0' && type != '1') continue; // header line
      if (f.length < 8) {
        bad++;
        continue;
      }
      final date = _parseCsvDate(f[0]);
      final cents = parseMoney(f[3].trim().replaceFirst('-', ''));
      if (date == null || (type != '0' && type != '1') || cents == null || cents <= 0) {
        bad++;
        continue;
      }
      final op = Operation(
        id: 0,
        type: type == '0' ? OpType.income : OpType.expense,
        amountCents: cents,
        title: f[2].trim(),
        note: f[4].trim(),
        date: date,
        account: 0,
        tags: f.length > 8 ? f[8].split(RegExp(r'[\s,]+')).map((t) => t.replaceAll('#', '').trim()).where((t) => t.isNotEmpty).toList() : [],
      );
      final account = f[7].trim();
      final key = _dupKey(op.date, op.type, op.amountCents, op.title, account.isEmpty ? data.accountName(data.settings.defaultAccount) : account);
      if (!seen.add(key)) {
        dup++;
        continue;
      }
      rows.add(CsvRow(op, f[5].trim(), f[6].trim(), account));
    }
    return CsvImport(rows, bad, dup);
  }

  static String _dupKey(DateTime d, OpType t, int cents, String title, String account) =>
      '${isoDate(d)}|${t.name}|$cents|${title.trim().toLowerCase()}|${account.trim().toLowerCase()}';

  /// Adds parsed rows, matching categories (with their main category) and accounts by name and
  /// creating the missing ones.
  int importRows(List<CsvRow> rows) {
    final d = data;
    for (final r in rows) {
      final o = r.op;
      o.id = d.newId();
      var acc = d.accounts.where((a) => a.name.toLowerCase() == r.account.toLowerCase()).firstOrNull;
      if (acc == null && r.account.isNotEmpty) {
        acc = Account(id: d.newId(), name: r.account, openingDate: o.date, color: palette[(d.accounts.length + 8) % palette.length]);
        d.accounts.add(acc);
      }
      o.account = (acc ?? d.account(d.settings.defaultAccount) ?? d.accounts.first).id;
      if (r.category.isNotEmpty) {
        Category? parent;
        if (r.parent.isNotEmpty) {
          parent = d.categories.where((c) => c.parent == null && c.special == SpecialCat.none && c.name.toLowerCase() == r.parent.toLowerCase()).firstOrNull;
          if (parent == null) {
            parent = Category(id: d.newId(), name: r.parent, color: palette[d.categories.length % palette.length], defaultType: o.type, order: d.categories.length);
            d.categories.add(parent);
          }
        }
        var cat = d.categories.where((c) => c.parent == parent?.id && c.special == SpecialCat.none && c.name.toLowerCase() == r.category.toLowerCase()).firstOrNull;
        if (cat == null) {
          cat = Category(
            id: d.newId(),
            name: r.category,
            parent: parent?.id,
            color: parent?.color ?? palette[d.categories.length % palette.length],
            defaultType: o.type,
            order: d.categories.length,
          );
          d.categories.add(cat);
        }
        o.category = cat.id;
      }
      d.operations.add(o);
      if (acc != null && o.date.isBefore(acc.openingDate)) acc.openingDate = o.date;
    }
    d.sort();
    return rows.length;
  }

  /// Accepted date formats: dd-MM-yyyy, dd.MM.yyyy, yyyy.MM.dd, yyyy-MM-dd, dd/MM/yyyy.
  static DateTime? _parseCsvDate(String s) {
    final m = RegExp(r'^(\d{1,2})[-./](\d{1,2})[-./](\d{4})$').firstMatch(s.trim());
    if (m != null) return _safeDate(int.parse(m[3]!), int.parse(m[2]!), int.parse(m[1]!));
    final n = RegExp(r'^(\d{4})[-./](\d{1,2})[-./](\d{1,2})$').firstMatch(s.trim());
    if (n != null) return _safeDate(int.parse(n[1]!), int.parse(n[2]!), int.parse(n[3]!));
    return null;
  }

  static DateTime? _safeDate(int y, int m, int d) {
    if (m < 1 || m > 12 || d < 1 || d > daysInMonth(y, m)) return null;
    return DateTime(y, m, d);
  }
}

class CsvRow {
  final Operation op;
  final String category;
  final String parent;
  final String account;
  CsvRow(this.op, this.category, this.parent, this.account);
}

class CsvImport {
  final List<CsvRow> rows;
  final int bad;
  final int duplicates;
  CsvImport(this.rows, this.bad, this.duplicates);
}
