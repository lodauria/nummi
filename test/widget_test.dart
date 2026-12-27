import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nummi/brand.dart';
import 'package:nummi/calculator.dart';
import 'package:nummi/format.dart';
import 'package:nummi/l10n/l10n.dart';
import 'package:nummi/model.dart';
import 'package:nummi/state.dart';
import 'package:nummi/stats.dart';
import 'package:nummi/vault.dart';

void main() {
  // These tests check the Italian texts and formats; English: l10n_test.dart.
  setUpAll(() => appText = lookupAppLocalizations(const Locale('it')));

  test('money parsing and formatting', () {
    expect(parseMoney('12'), 1200);
    expect(parseMoney('12,5'), 1250);
    expect(parseMoney('1.234,56'), 123456);
    expect(parseMoney('1234.56'), 123456);
    expect(parseMoney('-3'), null);
    expect(fmtMoney(123456, '€'), '1.234,56 €');
    expect(fmtMoney(-5, '€'), '-0,05 €');
  });

  test('calculator', () {
    expect(evalExpression('12,5+3*2'), 1850);
    expect(evalExpression('10/4'), 250);
    expect(evalExpression('5-'), 500);
    expect(evalExpression('1/0'), null);
  });

  test('frequencies keep the anchor day', () {
    final f = advance(DateTime(2026, 1, 31), Frequency.monthly, 31);
    expect(f, DateTime(2026, 2, 28));
    expect(advance(f, Frequency.monthly, 31), DateTime(2026, 3, 31));
    expect(advance(DateTime(2026, 1, 1), Frequency.threeWeeks, 1), DateTime(2026, 1, 22));
    expect(advance(DateTime(2026, 1, 15), Frequency.sixMonths, 15), DateTime(2026, 7, 15));
  });

  test('month period with first day of month', () {
    final p = monthPeriod(DateTime(2026, 11, 10), 15);
    expect(p.start, DateTime(2026, 10, 15));
    expect(p.end, DateTime(2026, 11, 14));
    expect(monthPeriod(DateTime(2026, 11, 13), 1).end, DateTime(2026, 11, 30));
  });

  test('balances, transfers, adjustment, included accounts', () {
    final d = Data.withDefaults();
    final a = d.accounts[0].id;
    d.accounts[0].openingDate = DateTime(2026, 1, 1);
    final b = d.newId();
    d.accounts.add(Account(id: b, name: 'B', openingCents: 1000, openingDate: DateTime(2026, 1, 1)));
    d.addTransfer(Transfer(id: d.newId(), from: b, to: a, amountCents: 300, date: DateTime(2026, 2, 1)));
    expect(d.accountBalance(a), 300);
    expect(d.accountBalance(b), 700);
    expect(d.currentBalance(), 1000);
    // transfers are excluded from statistics by default
    expect(d.totals(Period(DateTime(2026, 1, 1), DateTime(2026, 12, 31))), (0, 0));
    d.adjustBalance(a, 250, '');
    expect(d.accountBalance(a), 250);
    d.accounts[1].included = false;
    expect(d.currentBalance(), 250);
  });

  test('recurring: booked on the day, future ones only planned', () {
    final d = Data.withDefaults();
    final a = d.accounts[0].id;
    d.recurring.add(RecurringOrder(id: d.newId(), type: OpType.expense, amountCents: 100, account: a, frequency: Frequency.monthly, start: DateTime(2026, 1, 15), nextDate: DateTime(2026, 1, 15)));
    expect(d.materializeRecurring(DateTime(2026, 4, 20)), 4);
    expect(d.recurring.first.nextDate, DateTime(2026, 5, 15));
    final planned = d.plannedOps(DateTime(2026, 4, 20));
    expect(planned.length, 12); // May 2026 .. April 2027 within 12 months
    expect(planned.every((o) => o.id < 0), true);
  });

  test('previsto = net of planned operations to month end, null when none', () {
    final d = Data.withDefaults();
    final a = d.accounts[0].id;
    final now = DateTime(2026, 11, 13);
    expect(d.plannedNetToMonthEnd(now), null);
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 5000, date: DateTime(2026, 11, 20), account: a));
    d.operations.add(Operation(id: d.newId(), type: OpType.income, amountCents: 2000, date: DateTime(2026, 12, 2), account: a));
    d.recurring.add(RecurringOrder(id: d.newId(), type: OpType.income, amountCents: 1000, account: a, frequency: Frequency.weekly, start: DateTime(2026, 11, 16), nextDate: DateTime(2026, 11, 16)));
    // -50 + 10 (16th) + 10 (23rd) + 10 (30th); the December income is outside the month
    expect(d.plannedNetToMonthEnd(now), -2000);
  });

  test('future operations stay out of totals, categories, tags and lists', () {
    final d = Data.withDefaults();
    final a = d.accounts[0].id;
    final cat = d.children(null).first.id;
    final now = DateTime(2026, 11, 15);
    final month = monthPeriod(now, 1);
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 1000, category: cat, tags: ['x'], date: now, account: a));
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 500, category: cat, tags: ['x'], date: DateTime(2026, 11, 20), account: a));
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 800, date: DateTime(2026, 12, 17), account: a));
    expect(d.totals(month, now: now), (0, 1000));
    expect(d.totals(statYear(2026, 1), now: now), (0, 1000));
    expect(d.byCategory(month, OpType.expense, now: now), [(cat, 1000)]);
    expect(d.tagTotals(month, now: now), [('x', 0, 1000)]);
    expect(d.bookedOps(now: now).length, 1);
    expect(d.filtered(OpFilter(), until: now).length, 1);
    // without a limit (CSV export) every operation is kept
    expect(d.filtered(OpFilter()).length, 3);
    // the future ones are planned instead
    expect(d.plannedOps(now).map((o) => o.amountCents), [500, 800]);
  });

  test('Operazioni list: filter, month, today limit, transfers included', () {
    final d = Data.withDefaults();
    final a = d.accounts[0].id;
    final b = d.newId();
    d.accounts.add(Account(id: b, name: 'B', openingDate: DateTime(2026, 1, 1)));
    final cat = d.children(null).first.id;
    final now = DateTime(2026, 11, 15);
    final month = monthPeriod(now, 1);
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 1000, category: cat, date: DateTime(2026, 11, 3), account: a));
    d.operations.add(Operation(id: d.newId(), type: OpType.income, amountCents: 3000, date: DateTime(2026, 11, 5), account: a));
    d.operations.add(Operation(id: d.newId(), type: OpType.income, amountCents: 9000, date: DateTime(2026, 10, 5), account: a));
    d.operations.add(Operation(id: d.newId(), type: OpType.income, amountCents: 9000, date: DateTime(2026, 11, 20), account: a));
    d.addTransfer(Transfer(id: d.newId(), from: a, to: b, amountCents: 600, date: DateTime(2026, 11, 10)));
    int net(OpFilter f) => d.listedOps(f, month, now: now).fold<int>(0, (s, o) => s + o.signed);
    final f = OpFilter();
    // both legs of the transfer are listed and cancel out
    expect(d.listedOps(f, month, now: now).length, 4);
    expect(net(f), 2000);
    // only incomes: the transfer's income leg is listed, so it counts
    f.expenses = false;
    expect(net(f), 3600);
    f
      ..expenses = true
      ..incomes = false
      ..category = cat;
    expect(net(f), -1000);
  });

  test('periods can be moved forward only up to the one containing today', () {
    final now = DateTime(2026, 11, 15);
    expect(monthPeriod(DateTime(2026, 10, 3), 1).hasNextUpTo(now), true);
    expect(monthPeriod(now, 1).hasNextUpTo(now), false);
    // month starting on the 20th: 20 Oct - 19 Nov contains today
    expect(monthPeriod(now, 20).hasNextUpTo(now), false);
    expect(monthPeriod(DateTime(2026, 10, 19), 20).hasNextUpTo(now), true);
    expect(Period(DateTime(2026, 11, 9), now).hasNextUpTo(now), false);
  });

  test('periods go back only to the one containing the first operation', () {
    final d = Data.withDefaults();
    final a = d.accounts[0].id;
    final now = DateTime(2026, 11, 15);
    expect(d.firstOperationDate(now: now), null);
    expect(monthPeriod(now, 1).hasPreviousFrom(null), false);
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 100, date: DateTime(2025, 3, 10), account: a));
    // a future operation does not move the start
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 100, date: DateTime(2027, 1, 1), account: a));
    final first = d.firstOperationDate(now: now);
    expect(first, DateTime(2025, 3, 10));
    expect(monthPeriod(DateTime(2025, 4, 2), 1).hasPreviousFrom(first), true);
    expect(monthPeriod(DateTime(2025, 3, 1), 1).hasPreviousFrom(first), false);
    // months starting on the 15th: 15 Feb - 14 Mar holds the first operation
    expect(monthPeriod(DateTime(2025, 3, 14), 15).hasPreviousFrom(first), false);
    expect(monthPeriod(DateTime(2025, 3, 15), 15).hasPreviousFrom(first), true);
  });

  test('planned operations leave out ended recurring orders', () {
    final d = Data.withDefaults();
    final a = d.accounts[0].id;
    final now = DateTime(2026, 11, 15);
    final ended = RecurringOrder(
        id: d.newId(), type: OpType.expense, amountCents: 499, account: a, frequency: Frequency.monthly,
        start: now, end: DateTime(2026, 11, 30), nextDate: now);
    final running = RecurringOrder(
        id: d.newId(), type: OpType.expense, amountCents: 999, account: a, frequency: Frequency.monthly,
        start: now, end: DateTime(2027, 1, 31), nextDate: now);
    d.recurring.addAll([ended, running]);
    d.materializeRecurring(now);
    final planned = d.plannedOps(now);
    expect(planned.map((o) => (o.recurring, o.date)), [(running.id, DateTime(2026, 12, 15)), (running.id, DateTime(2027, 1, 15))]);
  });

  test('default categories follow the seed', () {
    final d = Data.withDefaults();
    final parents = d.children(null).map((c) => c.name).toList();
    expect(parents.first, 'Cibo');
    expect(parents.last, 'Lavoro');
    expect(d.categories.firstWhere((c) => c.name == 'Lavoro').defaultType, OpType.income);
    expect(d.categories.firstWhere((c) => c.name == 'Cibo').color, 0xFFE91E63);
    final incomes = d.categories.where((c) => c.parent != null && c.defaultType == OpType.income).map((c) => c.name);
    expect(incomes, ['Interessi', 'Dividendi e rendite', 'Stipendio', 'Bonus', 'Rimborsi']);
  });

  test('demo operations are in the matching default categories', () {
    final d = demoData(DateTime(2026, 11, 13));
    String path(String title) => d.categoryPath(d.operations.firstWhere((o) => o.title == title).category);
    String expected(String main, String sub) {
      final p = d.children(null).firstWhere((c) => c.name == main);
      return d.categoryPath(d.children(p.id).firstWhere((c) => c.name == sub).id);
    }

    expect(path('Bolletta luce'), expected('Casa', 'Elettricità'));
    expect(path('Affitto'), expected('Casa', 'Affitto'));
    expect(path('Fibra'), expected('Casa', 'Internet e telefono fisso'));
    expect(path('Benzina'), expected('Trasporti', 'Carburante'));
    expect(path('Farmacia'), expected('Salute', 'Farmaci'));
    expect(path('Scarpe da corsa'), expected('Abbigliamento', 'Scarpe'));
    expect(path('Cinema'), expected('Tempo libero', 'Cinema e concerti'));
    expect(path('Stipendio'), expected('Lavoro', 'Stipendio'));
  });

  test('csv round trip in the export format', () {
    final s = AppState();
    s.data = demoData(DateTime(2026, 11, 13));
    final ops = s.data.operations.where((o) => o.transfer == null).toList();
    final csv = s.exportCsv(ops);
    expect(csv.split('\n').first, AppState.csvHeader);
    // re-import into empty data: every non-special row comes back
    final t = AppState();
    t.data = Data.withDefaults();
    final r = t.parseCsv(csv);
    expect(r.bad, 0);
    expect(r.rows.length, ops.length);
    // importing the same file again into data that has it: all duplicates
    final again = s.parseCsv(csv);
    expect(again.rows.length, 0);
    expect(again.duplicates, ops.length);
  });

  test('csv in the export layout with an unquoted ; and a broken row', () {
    // No quotes, dot decimals, empty fields.
    const csv = 'Data di operazione;Tipo;Titolo;Importo;Nota;Nome di categoria;Nome di categoria;Nome di conto;Tags\n'
        '01-11-2026;0;Stipendio;2100.00;;Stipendio;Lavoro;Conto personale.;\n'
        '03-11-2026;1;Spesa;45.30;settimanale;Supermercato;Cibo;Conto personale.;casa famiglia\n'
        '04-11-2026;1;Varie;12.00;;;;Carta;\n'
        '05-11-2026;1;Pizza; birra;23.50;;Ristorante;Cibo;Carta;\n'
        'riga rotta\n';
    final s = AppState();
    s.data = Data.withDefaults();
    final r = s.parseCsv(csv);
    expect(r.rows.length, 4);
    expect(r.bad, 1);
    expect(r.rows[0].op.type, OpType.income);
    expect(r.rows[0].op.amountCents, 210000);
    expect(r.rows[1].op.tags, ['casa', 'famiglia']);
    expect(r.rows[1].parent, 'Cibo');
    expect(r.rows[2].category, '');
    expect(r.rows[3].op.title, 'Pizza; birra');
    s.importRows(r.rows);
    final cibo = s.data.categories.firstWhere((c) => c.name == 'Cibo' && c.parent == null);
    final sup = s.data.operations.firstWhere((o) => o.title == 'Spesa');
    expect(s.data.category(sup.category)!.parent, cibo.id);
    expect(s.data.operations.firstWhere((o) => o.title == 'Varie').category, null);
    expect(s.data.accounts.any((a) => a.name == 'Carta'), true);
  });

  test('json round trip', () {
    final d = demoData(DateTime(2026, 11, 13));
    final back = Data.fromJson(d.toJson());
    expect(back.operations.length, d.operations.length);
    expect(back.currentBalance(), d.currentBalance());
  });

  test('backups: new header, and backups made before the rename still restore', () async {
    final d = demoData(DateTime(2026, 11, 13));
    final bytes = await makeBackup(d, 'password-di-prova');
    expect(String.fromCharCodes(bytes.sublist(0, 4)), 'NMB1');
    expect((await readBackup(bytes, 'password-di-prova')).operations.length, d.operations.length);

    // A backup in the pre-rename format, built exactly like the old makeBackup did:
    // "MFB1" + salt + nonce + XChaCha20-Poly1305(json) + mac, with the header as associated data.
    final salt = randomBytes(saltLen);
    final key = await deriveKey('password-di-prova', salt);
    final nonce = randomBytes(nonceLen);
    final box = await Xchacha20.poly1305Aead().encrypt(utf8.encode(jsonEncode(d.toJson())), secretKey: SecretKey(key), nonce: nonce, aad: 'MFB1'.codeUnits);
    final legacy = Uint8List.fromList(['MFB1'.codeUnits, salt, nonce, box.cipherText, box.mac.bytes].expand((e) => e).toList());
    final restored = await readBackup(legacy, 'password-di-prova');
    expect(restored.operations.length, d.operations.length);
    expect(restored.currentBalance(), d.currentBalance());
    await expectLater(readBackup(legacy, 'password-sbagliata'), throwsA(isA<WrongPassword>()));

    expect(() => readBackup(Uint8List.fromList('XXXX'.codeUnits + bytes.sublist(4)), 'x'), throwsA(isA<CorruptFile>()));
  });

  test('version in Informazioni matches pubspec.yaml', () {
    final m = RegExp(r'^version:\s*([0-9.]+)', multiLine: true).firstMatch(File('pubspec.yaml').readAsStringSync());
    expect(appVersion, m!.group(1));
  });
}
