import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nummi/l10n/l10n.dart';
import 'package:nummi/model.dart';
import 'package:nummi/state.dart';
import 'package:nummi/stats.dart';

void main() {
  setUpAll(() => appText = lookupAppLocalizations(const Locale('it')));

  group('periods', () {
    test('statYear is the calendar year with first day 1', () {
      final p = statYear(2026, 1);
      expect(p.start, DateTime(2026, 1, 1));
      expect(p.end, DateTime(2026, 12, 31));
    });

    test('statYear covers the twelve month periods with another first day', () {
      final p = statYear(2026, 15);
      expect(p.start, DateTime(2026, 1, 15));
      expect(p.end, DateTime(2027, 1, 14));
    });

    test('yearMonths stops at the month containing now', () {
      final m = yearMonths(2026, 1, DateTime(2026, 4, 10));
      expect(m.length, 4);
      expect(m.first.start, DateTime(2026, 1, 1));
      expect(m.last.start, DateTime(2026, 4, 1));
      expect(yearMonths(2025, 1, DateTime(2026, 4, 10)).length, 12);
    });

    test('last12Months crosses the year boundary, oldest first', () {
      final m = last12Months(monthPeriod(DateTime(2026, 2, 10), 1), 1);
      expect(m.length, 12);
      expect(m.first.start, DateTime(2025, 3, 1));
      expect(m.last.start, DateTime(2026, 2, 1));
    });
  });

  group('subject statistics', () {
    late Data d;
    late int main, sub, other;
    final now = DateTime(2026, 6, 15);
    final year = statYear(2026, 1);

    setUp(() {
      d = Data.withDefaults();
      d.settings.firstDayOfMonth = 1;
      final acc = d.accounts[0].id;
      main = d.children(null).first.id;
      sub = d.children(main).first.id;
      other = d.children(null)[1].id;
      void add(OpType t, int cents, int? cat, DateTime date, [List<String> tags = const []]) =>
          d.operations.add(Operation(id: d.newId(), type: t, amountCents: cents, category: cat, tags: [...tags], date: date, account: acc));
      add(OpType.expense, 1000, main, DateTime(2026, 3, 5), ['trip']);
      add(OpType.expense, 500, sub, DateTime(2026, 3, 20));
      add(OpType.expense, 200, sub, DateTime(2026, 5, 2), ['trip']);
      add(OpType.expense, 400, other, DateTime(2026, 5, 3), ['trip']);
      add(OpType.income, 3000, other, DateTime(2026, 4, 1), ['trip']);
      add(OpType.expense, 50, null, DateTime(2026, 4, 9));
      add(OpType.expense, 900, main, DateTime(2026, 7, 1)); // after now: never counted
    });

    test('a main category includes its subcategories, a subcategory only itself', () {
      expect(d.subjectTotals(StatSubject.category(main, OpType.expense), year, now: now), (0, 1700));
      expect(d.subjectTotals(StatSubject.category(sub, OpType.expense), year, now: now), (0, 700));
      expect(d.subjectTotals(StatSubject.category(other, OpType.income), year, now: now), (3000, 0));
      expect(d.subjectTotals(StatSubject.category(null, OpType.expense), year, now: now), (0, 50));
    });

    test('a tag counts both types', () {
      expect(d.subjectTotals(const StatSubject.tag('trip'), year, now: now), (3000, 1600));
    });

    test('operations of a subject, newest first', () {
      final ops = d.subjectOps(StatSubject.category(main, OpType.expense), year, now: now);
      expect([for (final o in ops) o.date], [DateTime(2026, 5, 2), DateTime(2026, 3, 20), DateTime(2026, 3, 5)]);
    });

    test('monthly amounts and the average from the first operation on', () {
      final months = yearMonths(2026, 1, now);
      final amounts = d.monthlyAmounts(StatSubject.category(main, OpType.expense), OpType.expense, months, now: now);
      expect(amounts, [0, 0, 1500, 0, 200, 0]);
      // January and February are before the first operation (5 March): 1700 / 4
      expect(d.monthlyAverage(amounts, months, now: now), 425);
    });

    test('accumulated net month after month', () {
      expect(d.accumulatedNet(yearMonths(2026, 1, now), now: now), [0, 0, -1500, 1450, 850, 850]);
    });

    test('breakdown of a main category by exact category', () {
      expect(d.subjectBreakdown(StatSubject.category(main, OpType.expense), OpType.expense, year, now: now), [(main, 1000), (sub, 700)]);
    });

    test('breakdown of a tag by main category, per type', () {
      const trip = StatSubject.tag('trip');
      expect(d.subjectBreakdown(trip, OpType.expense, year, now: now), [(main, 1200), (other, 400)]);
      expect(d.subjectBreakdown(trip, OpType.income, year, now: now), [(other, 3000)]);
    });

    test('tag totals, largest first', () {
      expect(d.tagTotals(year, now: now), [('trip', 3000, 1600)]);
    });
  });

  group('transfers in statistics', () {
    final now = DateTime(2026, 6, 15);
    final year = statYear(2026, 1);
    Data build() {
      final d = Data.withDefaults();
      d.settings.firstDayOfMonth = 1;
      final cat = d.children(null).first.id;
      d.accounts.add(Account(id: d.newId(), name: 'Savings', openingDate: DateTime(2026, 1, 1)));
      d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 100, category: cat, date: DateTime(2026, 3, 5), account: d.accounts[0].id));
      d.addTransfer(Transfer(id: d.newId(), from: d.accounts[0].id, to: d.accounts[1].id, amountCents: 700, date: DateTime(2026, 3, 6)));
      return d;
    }

    test('left out when the setting is on', () {
      final d = build();
      final tr = d.special(SpecialCat.transfer)!.id;
      expect(d.settings.excludeTransfersFromStats, isTrue);
      expect(d.subjectTotals(StatSubject.category(tr, OpType.expense), year, now: now), (0, 0));
      expect(d.totals(year, now: now), (0, 100));
      expect(d.accumulatedNet(yearMonths(2026, 1, now), now: now), [0, 0, -100, -100, -100, -100]);
    });

    test('counted when the setting is off', () {
      final d = build()..settings.excludeTransfersFromStats = false;
      final tr = d.special(SpecialCat.transfer)!.id;
      expect(d.subjectTotals(StatSubject.category(tr, OpType.expense), year, now: now), (0, 700));
      expect(d.totals(year, now: now), (700, 800));
    });
  });

  group('Riepilogo year navigation', () {
    test('with first day 15 the year is twelve month periods', () {
      final s = AppState()..data = Data.withDefaults();
      s.data.settings.firstDayOfMonth = 15;
      final t = today();
      s.data.operations.add(Operation(id: s.data.newId(), type: OpType.expense, amountCents: 100, date: DateTime(t.year - 2, 1, 20), account: s.data.accounts[0].id));
      s.showInSummary(DateTime(t.year - 1, 6, 20), byYear: true);
      expect(s.shownYear, t.year - 1);
      expect(s.year.start, DateTime(t.year - 1, 1, 15));
      expect(s.year.end, DateTime(t.year, 1, 14));
      expect(yearMonths(t.year - 1, 15, t).length, 12);
      expect(yearMonths(t.year - 1, 15, t).last.end, DateTime(t.year, 1, 14));
      // a day in the year's last period (before the 15th of January) still belongs to it
      s.showInSummary(statYear(t.year - 1, 15).end, byYear: true);
      expect(s.shownYear, t.year - 1);
      s.shiftYear(-1);
      expect(s.shownYear, t.year - 2);
      s.shiftYear(1);
      expect(s.shownYear, t.year - 1);
    });

    test('shiftYear forward never lands after today', () {
      final s = AppState()..data = Data.withDefaults();
      s.data.settings.firstDayOfMonth = 15;
      final t = today();
      s.data.operations.add(Operation(id: s.data.newId(), type: OpType.expense, amountCents: 100, date: DateTime(t.year - 2, 1, 20), account: s.data.accounts[0].id));
      s.showInSummary(DateTime(t.year - 1, 12, 31), byYear: true);
      s.shiftYear(1);
      expect(s.cursor.isAfter(t), isFalse);
    });

    test('shiftYear keeps the month and stops at the first operation and at today', () {
      final s = AppState()..data = Data.withDefaults();
      final d = s.data;
      d.settings.firstDayOfMonth = 1;
      final t = today();
      d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 100, date: DateTime(t.year - 1, 2, 10), account: d.accounts[0].id));
      s.showMonth(DateTime(t.year, 1, 1));
      expect(s.shownYear, t.year);
      expect(s.year.start, DateTime(t.year, 1, 1));
      expect(s.canShiftYearForward, isFalse);
      expect(s.canShiftYearBack, isTrue);
      s.shiftYear(-1);
      expect(s.shownYear, t.year - 1);
      expect(s.month.start, DateTime(t.year - 1, 1, 1));
      expect(s.canShiftYearBack, isFalse);
      s.shiftYear(-1);
      expect(s.shownYear, t.year - 1);
      s.shiftYear(1);
      expect(s.shownYear, t.year);
    });

    test('showInSummary picks month or year and never goes past today', () {
      final s = AppState()..data = Data.withDefaults();
      s.data.settings.firstDayOfMonth = 1;
      s.showInSummary(DateTime(2020, 3, 1), byYear: false);
      expect(s.summaryByYear, isFalse);
      expect(s.month.start, DateTime(2020, 3, 1));
      s.showInSummary(today().add(const Duration(days: 40)), byYear: true);
      expect(s.summaryByYear, isTrue);
      expect(s.cursor, today());
      s.setSummaryByYear(false);
      expect(s.summaryByYear, isFalse);
    });
  });
}
