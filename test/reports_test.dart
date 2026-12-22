import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nummi/format.dart';
import 'package:nummi/l10n/l10n.dart';
import 'package:nummi/model.dart';
import 'package:nummi/screens/stats_detail.dart';
import 'package:nummi/screens/tabs.dart';
import 'package:nummi/state.dart';
import 'package:nummi/stats.dart';
import 'package:nummi/theme.dart';
import 'package:nummi/widgets.dart';

void main() {
  setUpAll(() => appText = lookupAppLocalizations(const Locale('it')));

  Widget app(Widget home) => MaterialApp(
        locale: const Locale('it'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: home,
      );

  testWidgets('line chart with slots, highlight and a reference below zero', (tester) async {
    await tester.pumpWidget(app(const Scaffold(
      body: LineChart(
        series: [(Colors.green, [100, -300, 250])],
        xLabels: ['G', 'F', 'M', 'A', 'M', 'G', 'L', 'A', 'S', 'O', 'N', 'D'],
        slots: 12,
        highlight: 2,
        reference: 0,
        currency: '€',
      ),
    )));
    expect(tester.takeException(), isNull);
    expect(find.byType(LineChart), findsOneWidget);
  });

  testWidgets('detail page of a main category: total, subcategories, operations', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final s = AppState()..data = Data.withDefaults();
    final d = s.data;
    d.settings.firstDayOfMonth = 1;
    final y = today().year - 1;
    final main = d.children(null).first;
    final sub = d.children(main.id).first;
    final acc = d.accounts[0].id;
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 1000, category: sub.id, title: 'Uno', date: DateTime(y, 3, 5), account: acc));
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 500, category: sub.id, title: 'Due', date: DateTime(y, 3, 6), account: acc));
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 300, category: main.id, title: 'Tre', date: DateTime(y, 3, 7), account: acc));
    s.showMonth(DateTime(y, 3, 10));

    await tester.pumpWidget(app(StatsDetailScreen(state: s, subject: StatSubject.category(main.id, OpType.expense))));
    expect(find.text('18,00 €'), findsWidgets); // the month's total
    expect(find.text('Sottocategorie'), findsOneWidget);
    expect(find.text(sub.name), findsWidgets);
    expect(find.text('15,00 €'), findsOneWidget); // the subcategory's row
    expect(find.text('Uno'), findsOneWidget);
    expect(find.text('Tre'), findsOneWidget);
  });

  AppState stateWithDefaults() {
    final s = AppState()..data = Data.withDefaults();
    s.data.settings.firstDayOfMonth = 1;
    return s;
  }

  void tallView(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  testWidgets('detail page of a tag with both types: two breakdowns and the net', (tester) async {
    tallView(tester);
    final s = stateWithDefaults();
    final d = s.data;
    final y = today().year - 1;
    final cat = d.children(null).first;
    final acc = d.accounts[0].id;
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 500, category: cat.id, title: 'Spesa', date: DateTime(y, 3, 5), account: acc, tags: ['viaggio']));
    d.operations.add(Operation(id: d.newId(), type: OpType.income, amountCents: 2000, category: cat.id, title: 'Rimborso', date: DateTime(y, 3, 6), account: acc, tags: ['viaggio']));
    s.showMonth(DateTime(y, 3, 10));

    await tester.pumpWidget(app(StatsDetailScreen(state: s, subject: StatSubject.tag('viaggio'))));
    expect(find.text('Per categoria · Spese'), findsOneWidget);
    expect(find.text('Per categoria · Entrate'), findsOneWidget);
    expect(find.text('+15,00 €'), findsOneWidget);
  });

  testWidgets('detail page of a subcategory in year mode: no subcategories, total and average', (tester) async {
    tallView(tester);
    final s = stateWithDefaults();
    final d = s.data;
    final y = today().year - 1;
    final sub = d.children(d.children(null).first.id).first;
    final acc = d.accounts[0].id;
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 1000, category: sub.id, title: 'Uno', date: DateTime(y, 3, 5), account: acc));
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 2000, category: sub.id, title: 'Due', date: DateTime(y, 5, 6), account: acc));
    s.showMonth(DateTime(y, 6, 10));
    s.setSummaryByYear(true);

    await tester.pumpWidget(app(StatsDetailScreen(state: s, subject: StatSubject.category(sub.id, OpType.expense))));
    expect(find.text('Sottocategorie'), findsNothing);
    expect(find.text(fmtMoney(3000, '€')), findsWidgets); // year total
    expect(find.text('Media al mese'), findsOneWidget);
    expect(find.text(fmtMoney(3000 ~/ 10, '€')), findsOneWidget); // March..December
  });

  testWidgets('detail page of a category compares a year with the one before', (tester) async {
    tallView(tester);
    final s = stateWithDefaults();
    final d = s.data;
    final y = today().year - 1;
    final cat = d.children(null).first.id;
    final acc = d.accounts[0].id;
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 2000, category: cat, date: DateTime(y - 1, 3, 5), account: acc));
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 2500, category: cat, date: DateTime(y, 5, 6), account: acc));
    s.showMonth(DateTime(y, 5, 10));
    s.setSummaryByYear(true);

    await tester.pumpWidget(app(ListenableBuilder(
      listenable: s,
      builder: (_, _) => StatsDetailScreen(state: s, subject: StatSubject.category(cat, OpType.expense)),
    )));
    expect(find.text("Rispetto all'anno scorso"), findsOneWidget);
    expect(tester.widget<Text>(find.text('+25%')).style!.color, expenseColor);

    // nothing to compare the first year with
    s.shiftYear(-1);
    await tester.pump();
    expect(find.text('Media al mese'), findsOneWidget);
    expect(find.text("Rispetto all'anno scorso"), findsNothing);

    s.shiftYear(1);
    s.setSummaryByYear(false);
    await tester.pump();
    expect(find.text('Rispetto alla media'), findsOneWidget);
    expect(find.text("Rispetto all'anno scorso"), findsNothing);
  });

  testWidgets('detail page of an empty month shows the empty state', (tester) async {
    tallView(tester);
    final s = stateWithDefaults();
    final d = s.data;
    final y = today().year - 1;
    final sub = d.children(d.children(null).first.id).first;
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 1000, category: sub.id, title: 'Uno', date: DateTime(y, 3, 5), account: d.accounts[0].id));
    s.showMonth(DateTime(y, 4, 10));

    await tester.pumpWidget(app(StatsDetailScreen(state: s, subject: StatSubject.category(sub.id, OpType.expense))));
    expect(find.text('Senza dati'), findsOneWidget);
    expect(find.text('Uno'), findsNothing);
  });

  testWidgets('netted category: listed once, detail with both types and the opposite subcategory', (tester) async {
    tallView(tester);
    final s = stateWithDefaults();
    final d = s.data;
    final y = today().year - 1;
    final main = d.children(null).first;
    final sub = d.children(main.id).first;
    final acc = d.accounts[0].id;
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 5000, category: main.id, title: 'Uno', date: DateTime(y, 3, 5), account: acc));
    d.operations.add(Operation(id: d.newId(), type: OpType.income, amountCents: 1000, category: sub.id, title: 'Due', date: DateTime(y, 3, 6), account: acc));
    s.showMonth(DateTime(y, 3, 10));

    await tester.pumpWidget(app(Scaffold(body: ListenableBuilder(listenable: s, builder: (_, _) => OverviewTab(state: s)))));
    expect(find.text(main.name), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);

    await tester.tap(find.text(main.name));
    await tester.pumpAndSettle();
    expect(find.text('40,00 €'), findsWidgets);
    expect(find.text('Uno'), findsOneWidget);
    expect(find.text('Due'), findsOneWidget);
    // the subcategory's row, the operation and its day header
    expect(find.text('+10,00 €'), findsNWidgets(3));
  });

  testWidgets('Riepilogo: month or year, percentages, tags, tap opens the detail', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final s = AppState()..data = Data.withDefaults();
    final d = s.data;
    d.settings.firstDayOfMonth = 1;
    final y = today().year - 1;
    final food = d.children(null).first;
    final home = d.children(null)[1];
    final acc = d.accounts[0].id;
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 1000, category: food.id, tags: ['vacanze'], date: DateTime(y, 3, 5), account: acc));
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 3000, category: home.id, date: DateTime(y, 6, 5), account: acc));
    s.showMonth(DateTime(y, 3, 10));

    await tester.pumpWidget(app(Scaffold(body: ListenableBuilder(listenable: s, builder: (_, _) => OverviewTab(state: s)))));
    expect(find.text('100%'), findsOneWidget); // March: one category
    expect(find.text('#vacanze'), findsOneWidget);

    await tester.tap(find.text('Anno'));
    await tester.pump();
    expect(s.summaryByYear, isTrue);
    expect(find.text('40,00 €'), findsWidgets); // the year's expenses
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);

    await tester.tap(find.text(home.name));
    await tester.pumpAndSettle();
    expect(find.byType(StatsDetailScreen), findsOneWidget);
  });

  testWidgets('Report: a losing year, month cards open Riepilogo', (tester) async {
    final s = AppState()..data = Data.withDefaults();
    final d = s.data;
    d.settings.firstDayOfMonth = 1;
    final y = today().year - 1;
    final acc = d.accounts[0].id;
    final cat = d.children(null).first.id;
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 5000, category: cat, date: DateTime(y, 3, 5), account: acc));
    d.operations.add(Operation(id: d.newId(), type: OpType.income, amountCents: 1000, date: DateTime(y, 3, 6), account: acc));
    Period? opened;
    var yearTapped = false;

    await tester.pumpWidget(app(Scaffold(body: ReportTab(state: s, year: y, onYear: () => yearTapped = true, onMonth: (p) => opened = p))));
    expect(find.text('In perdita'), findsOneWidget);
    expect(find.text('-40,00 €'), findsWidgets); // the year card (and the March card once built)

    await tester.tap(find.text('Anno $y'));
    await tester.pump();
    expect(yearTapped, isTrue);

    final march = find.text(monthYear(DateTime(y, 3, 1)));
    await tester.scrollUntilVisible(march, 300);
    await tester.pumpAndSettle(); // finish the scroll animation
    await tester.tap(march);
    await tester.pump();
    expect(opened?.start, DateTime(y, 3, 1));
  });
}
