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
      d.settings.netByCategory = false;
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

  group('previous year amount', () {
    late Data d;
    late int cat;
    late StatSubject subject;
    void add(OpType t, int cents, DateTime date) =>
        d.operations.add(Operation(id: d.newId(), type: t, amountCents: cents, category: cat, date: date, account: d.accounts[0].id));

    setUp(() {
      d = Data.withDefaults();
      d.settings.firstDayOfMonth = 1;
      d.settings.netByCategory = false;
      cat = d.children(null).first.id;
      subject = StatSubject.category(cat, OpType.expense);
    });

    test('the current year is compared up to the same day', () {
      add(OpType.expense, 100, DateTime(2025, 6, 15));
      add(OpType.expense, 1000, DateTime(2025, 6, 16));
      expect(d.previousYearAmount(subject, OpType.expense, 2026, now: DateTime(2026, 6, 15)), 100);
    });

    test('a finished year is compared with the whole year before', () {
      add(OpType.expense, 10, DateTime(2023, 12, 31));
      add(OpType.expense, 100, DateTime(2024, 1, 1));
      add(OpType.expense, 1000, DateTime(2024, 12, 31));
      expect(d.previousYearAmount(subject, OpType.expense, 2025, now: DateTime(2026, 6, 15)), 1100);
    });

    test('29 February is compared up to 28 February', () {
      add(OpType.expense, 100, DateTime(2027, 2, 28));
      add(OpType.expense, 1000, DateTime(2027, 3, 1));
      expect(d.previousYearAmount(subject, OpType.expense, 2028, now: DateTime(2028, 2, 29)), 100);
    });

    test('with another first day the year ends in the next January', () {
      d.settings.firstDayOfMonth = 15;
      add(OpType.expense, 10, DateTime(2025, 1, 14));
      add(OpType.expense, 100, DateTime(2025, 1, 15));
      add(OpType.expense, 1000, DateTime(2026, 1, 5));
      add(OpType.expense, 10000, DateTime(2026, 1, 6));
      expect(d.previousYearAmount(subject, OpType.expense, 2026, now: DateTime(2027, 1, 5)), 1100);
    });

    test('a netted category on the other side is negative', () {
      d.settings.netByCategory = true;
      add(OpType.expense, 100, DateTime(2025, 3, 1));
      add(OpType.income, 300, DateTime(2025, 3, 2));
      expect(d.previousYearAmount(subject, OpType.expense, 2026, now: DateTime(2026, 6, 15)), -200);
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
      final d = build()
        ..settings.excludeTransfersFromStats = false
        ..settings.netByCategory = false;
      final tr = d.special(SpecialCat.transfer)!.id;
      expect(d.subjectTotals(StatSubject.category(tr, OpType.expense), year, now: now), (0, 700));
      expect(d.totals(year, now: now), (700, 800));
    });

    test('the two legs cancel out when categories are netted', () {
      final d = build()..settings.excludeTransfersFromStats = false;
      expect(d.totals(year, now: now), (0, 100));
    });
  });

  group('expenses and incomes netted by category', () {
    late Data d;
    late int sport, gym, work;
    final now = DateTime(2026, 6, 15);
    final year = statYear(2026, 1);
    Period month(int m) => monthPeriod(DateTime(2026, m, 1), 1);

    setUp(() {
      d = Data.withDefaults();
      d.settings.firstDayOfMonth = 1;
      sport = d.children(null).first.id;
      gym = d.children(sport).first.id;
      work = d.children(null)[1].id;
      void add(OpType t, int cents, int? cat, DateTime date) =>
          d.operations.add(Operation(id: d.newId(), type: t, amountCents: cents, category: cat, tags: ['x'], date: date, account: d.accounts[0].id));
      add(OpType.expense, 5000, sport, DateTime(2026, 3, 5));
      add(OpType.income, 1000, gym, DateTime(2026, 3, 6));
      add(OpType.income, 9000, work, DateTime(2026, 3, 7));
      add(OpType.income, 700, sport, DateTime(2026, 4, 1));
      add(OpType.expense, 300, null, DateTime(2026, 5, 1));
      add(OpType.income, 300, null, DateTime(2026, 5, 2));
    });

    test('on by default, also for data saved without the setting, and saved', () {
      expect(Settings().netByCategory, isTrue);
      expect(Settings.fromJson({}).netByCategory, isTrue);
      expect(Settings.fromJson((Settings()..netByCategory = false).toJson()).netByCategory, isFalse);
    });

    test('a category is listed once, on the side of its balance', () {
      expect(d.byCategory(month(3), OpType.expense, now: now), [(sport, 4000)]);
      expect(d.byCategory(month(3), OpType.income, now: now), [(work, 9000)]);
      expect(d.totals(month(3), now: now), (9000, 4000));
    });

    test('each period is netted on its own', () {
      expect(d.byCategory(month(4), OpType.income, now: now), [(sport, 700)]);
      expect(d.byCategory(year, OpType.expense, now: now), [(sport, 3300)]);
      expect(d.totals(year, now: now), (9000, 3300));
    });

    test('a zero balance is not listed', () {
      expect(d.byCategory(month(5), OpType.expense, now: now), isEmpty);
      expect(d.byCategory(month(5), OpType.income, now: now), isEmpty);
      expect(d.totals(month(5), now: now), (0, 0));
    });

    test('off: both sides are listed and the net is the same', () {
      final (i, e) = d.totals(year, now: now);
      final acc = d.accumulatedNet(yearMonths(2026, 1, now), now: now);
      d.settings.netByCategory = false;
      final (i2, e2) = d.totals(year, now: now);
      expect((i2, e2), (11000, 5300));
      expect(i2 - e2, i - e);
      expect(d.accumulatedNet(yearMonths(2026, 1, now), now: now), acc);
      expect(d.byCategory(month(3), OpType.income, now: now), [(work, 9000), (sport, 1000)]);
    });

    test('detail: side, operations of both types, signed months and breakdown', () {
      const e = OpType.expense;
      final s = StatSubject.category(sport, e);
      expect(d.subjectSide(s, month(3), now: now), e);
      expect(d.subjectSide(s, month(4), now: now), OpType.income);
      expect(d.subjectSide(s, month(5), now: now), e);
      expect(d.subjectOps(s, month(3), now: now).length, 2);
      expect(d.monthlyAmounts(s, e, yearMonths(2026, 1, now), now: now), [0, 0, 4000, -700, 0, 0]);
      expect(d.subjectBreakdown(s, e, month(3), now: now), [(sport, 5000), (gym, -1000)]);
    });

    test('tags keep both amounts', () {
      expect(d.tagTotals(month(3), now: now), [('x', 10000, 5000)]);
      expect(d.subjectBreakdown(const StatSubject.tag('x'), OpType.income, month(3), now: now), [(work, 9000), (sport, 1000)]);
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
