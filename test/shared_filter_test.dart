import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nummi/l10n/l10n.dart';
import 'package:nummi/model.dart';
import 'package:nummi/screens/home.dart';
import 'package:nummi/screens/manage.dart';
import 'package:nummi/screens/stats_detail.dart';
import 'package:nummi/state.dart';
import 'package:nummi/stats.dart';

/// The operations filter shared by Operazioni, Riepilogo, Report and the detail page.
void main() {
  setUpAll(() => appText = lookupAppLocalizations(const Locale('it')));

  final y = today().year - 1;
  late AppState s;
  late Data d;
  late int food, fun;

  void add(OpType t, int cents, int? cat, DateTime date, {String title = '', List<String> tags = const []}) => d.operations.add(
      Operation(id: d.newId(), type: t, amountCents: cents, category: cat, title: title, tags: [...tags], date: date, account: d.accounts[0].id));

  setUp(() {
    s = AppState()..data = Data.withDefaults();
    d = s.data;
    d.settings.firstDayOfMonth = 1;
    food = d.children(null)[0].id;
    fun = d.children(null)[1].id;
    add(OpType.expense, 600, food, DateTime(y, 1, 5), title: 'Gennaio');
    add(OpType.expense, 1000, food, DateTime(y, 3, 5), title: 'Pane', tags: ['casa']);
    add(OpType.income, 300, food, DateTime(y, 3, 6), title: 'Rimborso');
    add(OpType.expense, 2500, fun, DateTime(y, 3, 7), title: 'Cinema', tags: ['svago']);
    s.showMonth(DateTime(y, 3, 10));
  });

  group('filtered statistics', () {
    final now = DateTime(y, 12, 31);
    final march = monthPeriod(DateTime(y, 3, 10), 1);

    test('only count the operations matching the filter', () {
      final v = d.filteredBy(OpFilter()..category = food);
      expect(v.byCategory(march, OpType.expense, now: now), [(food, 700)]);
      expect(v.totals(march, now: now), (0, 700));
      expect(v.tagTotals(march, now: now), [('casa', 0, 1000)]);
      expect(d.totals(march, now: now), (0, 3200)); // the original is not filtered
    });

    test('with only expenses there is nothing to net', () {
      final v = d.filteredBy(OpFilter()..incomes = false);
      expect(v.byCategory(march, OpType.expense, now: now), [(fun, 2500), (food, 1000)]);
    });

    test('keep excluding transfers', () {
      final other = Account(id: d.newId(), name: 'B', openingDate: DateTime(y));
      d.accounts.add(other);
      d.addTransfer(Transfer(id: d.newId(), amountCents: 900, date: DateTime(y, 3, 8), from: d.accounts[0].id, to: other.id));
      expect(d.filteredBy(OpFilter()..incomes = false).totals(march, now: now), (0, 3500));
    });

    test('averages still start at the first operation of all', () {
      final v = d.filteredBy(OpFilter()..text = 'pane');
      final months = yearMonths(y, 1, DateTime(y, 4, 30));
      final amounts = v.monthlyAmounts(StatSubject.category(food, OpType.expense), OpType.expense, months, now: now);
      expect(amounts, [0, 0, 1000, 0]);
      expect(v.monthlyAverage(amounts, months, now: now), 250);
    });

    test('averages leave out the months outside the filter dates', () {
      final v = d.filteredBy(OpFilter()
        ..from = DateTime(y, 2, 10)
        ..to = DateTime(y, 3, 31));
      final months = yearMonths(y, 1, DateTime(y, 4, 30));
      expect(v.monthlyAverage([0, 0, 1000, 0], months, now: now), 500);
      expect(v.firstStatDate(now: now), DateTime(y, 2, 10));
      expect(d.firstStatDate(now: now), DateTime(y, 1, 5));
    });
  });

  group('screens', () {
    Future<void> pump(WidgetTester tester, Widget Function() page) async {
      tester.view.physicalSize = const Size(800, 2800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('it'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ListenableBuilder(listenable: s, builder: (_, _) => page()),
      ));
    }

    for (final tab in ['Operazioni', 'Riepilogo', 'Report']) {
      testWidgets('$tab opens the filter', (tester) async {
        await pump(tester, () => HomeShell(state: s));
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Filtro'));
        await tester.pumpAndSettle();
        expect(find.byType(FilterScreen), findsOneWidget);
      });

      testWidgets('$tab shows that the filter is active and clears it', (tester) async {
        s.homeFilter.text = 'nothing like this';
        await pump(tester, () => HomeShell(state: s));
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
        expect(find.text('Filtro attivo'), findsOneWidget);
        await tester.tap(find.text('Pulisci'));
        await tester.pumpAndSettle();
        expect(s.homeFilter.active, isFalse);
        expect(find.text('Filtro attivo'), findsNothing);
      });
    }

    for (final tab in ['Riepilogo', 'Report']) {
      testWidgets('$tab follows the filter', (tester) async {
        s.homeFilter.category = food;
        await pump(tester, () => HomeShell(state: s));
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
        expect(find.textContaining('7,00 €'), findsWidgets);
        expect(find.textContaining('32,00 €'), findsNothing);
        expect(find.text(d.categoryName(fun)), findsNothing);
      });
    }

    testWidgets('Report has no deviations in the first month of the filter dates', (tester) async {
      await pump(tester, () => HomeShell(state: s));
      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();
      expect(find.text('Scostamento dalla media'), findsOneWidget);
      s.homeFilter.from = DateTime(y, 3, 1);
      await s.save();
      await tester.pumpAndSettle();
      expect(find.text('Scostamento dalla media'), findsNothing);
    });

    testWidgets('Cronologia lists the operations without a summary', (tester) async {
      final date = today().subtract(const Duration(days: 1));
      add(OpType.expense, 1234, food, date, title: 'Ieri');
      await pump(tester, () => HistoryScreen(state: s));
      expect(find.text('Ieri'), findsOneWidget);
      expect(find.byType(Card), findsNothing);
    });

    testWidgets('Senza categoria only lists the operations', (tester) async {
      add(OpType.expense, 1234, null, DateTime(y, 3, 8), title: 'Mistero');
      await pump(tester, () => SimpleOpsScreen(state: s, kind: OpsList.uncategorized));
      expect(find.text('Mistero'), findsOneWidget);
      expect(find.textContaining('senza categoria'), findsNothing);
    });

    testWidgets('Operazioni programmate shows the totals in a card', (tester) async {
      final date = today().add(const Duration(days: 1));
      add(OpType.income, 5000, food, date);
      add(OpType.expense, 1200, food, date);
      await pump(tester, () => SimpleOpsScreen(state: s, kind: OpsList.planned));
      final card = find.byType(Card);
      for (final text in ['Prossimi 12 mesi', '50,00 €', '12,00 €', '+38,00 €']) {
        expect(find.descendant(of: card, matching: find.text(text)), findsOneWidget);
      }
    });

    testWidgets('the detail page follows the filter', (tester) async {
      s.homeFilter.incomes = false;
      await pump(tester, () => StatsDetailScreen(state: s, subject: StatSubject.category(food, OpType.expense)));
      expect(find.text('Filtro attivo'), findsOneWidget);
      expect(find.text('Pane'), findsOneWidget);
      expect(find.text('Rimborso'), findsNothing);
      await tester.tap(find.text('Pulisci'));
      await tester.pumpAndSettle();
      expect(find.text('Rimborso'), findsOneWidget);
    });
  });
}
