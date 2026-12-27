import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nummi/calculator.dart';
import 'package:nummi/format.dart';
import 'package:nummi/l10n/l10n.dart';
import 'package:nummi/model.dart';
import 'package:nummi/state.dart';

Map<String, dynamic> _arb(String lang) => jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync());

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  final it = lookupAppLocalizations(const Locale('it'));

  test('every language has the same texts', () {
    Set<String> keys(String lang) => _arb(lang).keys.where((k) => !k.startsWith('@')).toSet();
    for (final lang in appLanguages) {
      expect(keys(lang), keys('en'), reason: 'app_$lang.arb');
    }
  });

  test('lists in the texts have the right length', () {
    for (final l in [en, it]) {
      expect(splitList(l.monthsShort).length, 12);
      expect(splitList(l.monthsInDate).length, 12);
      expect(splitList(l.weekdays).length, 7);
      expect(l.csvHeader.split(';').length, 9);
    }
  });

  test('default categories match between the tree and both languages', () {
    addTearDown(() => appText = it);
    List<int> subCounts(AppLocalizations l) {
      appText = l;
      return [for (final (_, subs) in defaultCategoryNames()) subs.length];
    }

    final counts = subCounts(en);
    expect(subCounts(it), counts);
    expect(counts.length, defaultCategoryTree.length);
    for (final (i, (_, color, incomeSubs)) in defaultCategoryTree.indexed) {
      expect(palette, contains(color));
      expect(incomeSubs.every((j) => j < counts[i]), isTrue);
    }
    expect({for (final (_, color, _) in defaultCategoryTree) color}.length, defaultCategoryTree.length, reason: 'distinct colours');
  });

  test('language choice: phone language, fallback to English, explicit choice', () {
    expect(resolveLocale(systemLanguage, const Locale('it', 'IT')), const Locale('it'));
    expect(resolveLocale(systemLanguage, const Locale('fr', 'FR')), const Locale('en'));
    expect(resolveLocale('it', const Locale('en', 'US')), const Locale('it'));
    expect(resolveLocale('en', const Locale('it', 'IT')), const Locale('en'));
  });

  group('English', () {
    setUp(() => appText = en);

    test('money formats and parsing', () {
      expect(fmtMoney(123456, '€'), '€1,234.56');
      expect(fmtMoney(-5, '€'), '-€0.05');
      expect(fmtMoney(123456, 'CHF'), 'CHF 1,234.56');
      expect(moneyInput(123456), '1234.56');
      expect(parseMoney('1,234.56'), 123456);
      expect(parseMoney('1,234'), 123400);
      expect(parseMoney('12.5'), 1250);
      expect(parseMoney('12,5'), 1250);
      expect(evalExpression('12.5+3*2'), 1850);
      expect(fmtPercent(12.34, digits: 1), '12.3%');
      expect(fmtChange(25), '+25%');
      expect(fmtChange(0), '0%');
      expect(fmtChange(-100), '-100%');
      expect(fmtChange(900), '+900%');
      expect(fmtChange(901), '>10×');
      expect(fmtChange(458864), '>10×');
      expect(longDate(DateTime(2026, 11, 13)), 'Friday, November 13, 2026');
    });

    test('default data and demo data in English', () {
      final d = Data.withDefaults();
      expect(d.accounts.first.name, 'Personal account');
      expect(d.children(null).first.name, 'Food');
      expect(d.children(d.children(null).first.id).first.name, 'Groceries');
      expect(d.categoryName(null), 'Uncategorized');
      final demo = demoData(DateTime(2026, 11, 13));
      expect(demo.operations.any((o) => o.title == 'Salary' && d.categoryName(o.category) != 'Uncategorized'), true);
      expect(demo.accounts.map((a) => a.name), contains('Credit card'));
    });

    test('special categories follow the language they are shown in', () {
      appText = it;
      final d = Data.withDefaults();
      final a = d.accounts.first.id;
      final b = d.newId();
      d.accounts.add(Account(id: b, name: 'B', openingDate: DateTime(2026, 1, 1)));
      d.addTransfer(Transfer(id: d.newId(), from: a, to: b, amountCents: 100, date: DateTime(2026, 2, 1)));
      final op = d.operations.firstWhere((o) => o.transfer != null);
      expect(op.title, 'Da: Conto personale a: B');
      expect(d.categoryName(op.category), 'Trasferimento');
      appText = en;
      expect(d.categoryName(op.category), 'Transfer');
      // user categories keep the name they were given
      expect(d.children(null).first.name, 'Cibo');
    });

    test('csv round trip with the English header', () {
      final s = AppState();
      s.data = demoData(DateTime(2026, 11, 13));
      final ops = s.data.operations.where((o) => o.transfer == null).toList();
      final csv = s.exportCsv(ops);
      expect(csv.split('\n').first, en.csvHeader);
      final t = AppState();
      t.data = Data.withDefaults();
      final r = t.parseCsv(csv);
      expect(r.bad, 0);
      expect(r.rows.length, ops.length);
    });
  });
}
