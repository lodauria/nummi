import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nummi/format.dart';
import 'package:nummi/l10n/l10n.dart';
import 'package:nummi/model.dart';
import 'package:nummi/report_charts.dart';
import 'package:nummi/screens/home.dart';
import 'package:nummi/screens/report.dart';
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

  testWidgets("a main category's own row opens the detail of what has no subcategory", (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final s = AppState()..data = Data.withDefaults();
    final d = s.data;
    d.settings.firstDayOfMonth = 1;
    final y = today().year - 1;
    final main = d.children(null).first;
    void add(int cents, int cat, String title) => d.operations.add(Operation(
        id: d.newId(), type: OpType.expense, amountCents: cents, category: cat, title: title, date: DateTime(y, 3, 5), account: d.accounts[0].id));
    add(1500, d.children(main.id).first.id, 'Uno');
    add(300, main.id, 'Due');
    s.showMonth(DateTime(y, 3, 10));

    await tester.pumpWidget(app(StatsDetailScreen(state: s, subject: StatSubject.category(main.id, OpType.expense))));
    await tester.tap(find.descendant(of: find.byType(StatRow), matching: find.text(main.name)));
    await tester.pumpAndSettle();
    expect(find.text('${main.name} · senza sottocategoria'), findsOneWidget);
    expect(find.text('Sottocategorie'), findsNothing);
    expect(find.text('17%'), findsOneWidget); // 3 of 18
    expect(find.text('Due'), findsOneWidget);
    expect(find.text('Uno'), findsNothing);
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

  void narrowView(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  group('flow chart', () {
    FlowItem item(String name, int value, {FlowTap tap = FlowTap.none, List<int> parts = const [], VoidCallback? onTap}) =>
        FlowItem(name: name, amount: '$value €', value: value, color: Colors.teal, parts: parts, tap: tap, onTap: onTap);
    Widget chart(List<FlowItem> left, List<FlowItem> right) =>
        app(Scaffold(body: SingleChildScrollView(child: SizedBox(width: 304, child: FlowChart(left: left, right: right)))));

    testWidgets('names, amounts, icons and taps', (tester) async {
      narrowView(tester);
      final taps = <String>[];
      await tester.pumpWidget(chart([
        item('Stipendio', 90),
        item('Rimborsi', 10),
      ], [
        item('Casa', 61, tap: FlowTap.drill, parts: [3, 2, 1], onTap: () => taps.add('Casa')),
        item('Regali', 22, tap: FlowTap.detail, onTap: () => taps.add('Regali')),
        item('Cibo', 14),
        item('Risparmio', 3, onTap: () => taps.add('Risparmio')),
      ]));
      expect(tester.takeException(), isNull);
      for (final name in ['Stipendio', 'Rimborsi', 'Casa', 'Regali', 'Cibo', 'Risparmio', '90 €', '10 €', '61 €', '22 €', '14 €', '3 €']) {
        expect(find.text(name), findsOneWidget, reason: name);
      }
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
      expect(find.byIcon(Icons.north_east), findsOneWidget);
      for (final name in ['Casa', 'Regali', 'Risparmio']) {
        await tester.tap(find.text(name), warnIfMissed: false);
      }
      expect(taps, ['Casa', 'Regali']);
    });

    testWidgets('one item per side, or many with long names and large text', (tester) async {
      narrowView(tester);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(chart([item('Uno', 5)], [item('Due', 5)]));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(chart(
        [item('Una categoria con un nome molto lungo', 123456789, tap: FlowTap.drill)],
        [for (var i = 0; i < 9; i++) item('Una categoria con un nome molto lungo $i', 1, tap: FlowTap.drill), item('Resto', 123456780)],
      ));
      expect(tester.takeException(), isNull);
      // slots never overlap
      final tops = [for (var i = 0; i < 9; i++) tester.getRect(find.text('Una categoria con un nome molto lungo $i'))];
      for (var i = 1; i < tops.length; i++) {
        expect(tops[i].top, greaterThan(tops[i - 1].bottom));
      }
    });
  });

  testWidgets('stacked columns: taps, except on empty columns', (tester) async {
    narrowView(tester);
    final taps = <int>[];
    await tester.pumpWidget(app(Scaffold(
      body: StackedColumns(
        values: [for (var i = 0; i < 12; i++) i < 2 ? [0, 0, 0] : [i * 10, 5, 0]],
        colors: const [Colors.red, Colors.blue, Colors.grey],
        labels: [for (var i = 0; i < 12; i++) '$i'],
        selected: 11,
        dimmedExcept: 1,
        onTap: taps.add,
      ),
    )));
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('4'));
    await tester.tap(find.text('1'));
    expect(taps, [4]);
  });

  group('Report', () {
    final y = today().year - 1;
    late AppState s;
    late List<Category> mains;

    setUp(() {
      s = stateWithDefaults();
      mains = s.data.children(null);
    });
    void add(OpType t, int cents, int? cat, DateTime date) =>
        s.data.operations.add(Operation(id: s.data.newId(), type: t, amountCents: cents, category: cat, date: date, account: s.data.accounts[0].id));
    Widget report({ThemeData? theme}) => Theme(
          data: theme ?? buildTheme(Brightness.light),
          child: Scaffold(body: ListenableBuilder(listenable: s, builder: (_, _) => ReportTab(state: s))),
        );
    Finder inFlow(String text) => find.descendant(of: find.byType(FlowChart), matching: find.text(text));
    List<Category> subsOf(Category c) => s.data.children(c.id);

    /// March: income 3000; first category 1200 in two subcategories, second one 800.
    void march() {
      add(OpType.income, 300000, mains[8].id, DateTime(y, 3, 1));
      add(OpType.expense, 70000, subsOf(mains[0])[0].id, DateTime(y, 3, 5));
      add(OpType.expense, 50000, subsOf(mains[0])[1].id, DateTime(y, 3, 6));
      add(OpType.expense, 80000, mains[1].id, DateTime(y, 3, 7));
      s.showMonth(DateTime(y, 3, 10));
    }

    testWidgets('month with savings', (tester) async {
      tallView(tester);
      march();
      await tester.pumpWidget(app(report()));
      expect(find.text('Bilancio'), findsOneWidget);
      expect(find.text('Flusso di cassa'), findsOneWidget);
      expect(find.text('Spese per categoria'), findsOneWidget);
      expect(find.text('Ultimi 12 mesi'), findsOneWidget);
      expect(find.text('Scostamento dalla media'), findsNothing); // the first month
      expect(inFlow('Risparmio'), findsOneWidget);
      expect(find.text('Risparmio 1.000,00 € · 33% delle entrate'), findsOneWidget);
    });

    testWidgets('month with a deficit, compared with the average', (tester) async {
      tallView(tester);
      march();
      add(OpType.income, 10000, mains[8].id, DateTime(y, 4, 1));
      add(OpType.expense, 15000, mains[1].id, DateTime(y, 4, 2));
      s.showMonth(DateTime(y, 4, 10));
      await tester.pumpWidget(app(report()));
      expect(inFlow('Dai risparmi'), findsOneWidget);
      expect(find.text('Disavanzo 50,00 € · 50% oltre le entrate'), findsOneWidget);
      expect(find.text('Scostamento dalla media'), findsOneWidget);
      expect(find.text('-68%'), findsOneWidget); // 150 against (800 + 150) / 2
    });

    testWidgets('a category with subcategories opens in the card and back', (tester) async {
      tallView(tester);
      march();
      await tester.pumpWidget(app(report()));
      final subs = subsOf(mains[0]);
      expect(inFlow(subs[0].name), findsNothing);
      await tester.tap(inFlow(mains[0].name));
      await tester.pumpAndSettle();
      expect(inFlow(subs[0].name), findsOneWidget);
      expect(inFlow(subs[1].name), findsOneWidget);
      expect(inFlow(mains[1].name), findsNothing);
      expect(find.text('Spese › ${mains[0].name}'), findsOneWidget);
      await tester.tap(find.text('Tutte le categorie'));
      await tester.pumpAndSettle();
      expect(inFlow(mains[1].name), findsOneWidget);

      await tester.tap(inFlow(mains[0].name));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dettaglio di ${mains[0].name}'));
      await tester.pumpAndSettle();
      expect(find.byType(StatsDetailScreen), findsOneWidget);
    });

    testWidgets("an open category's own amount opens its detail, the total does not", (tester) async {
      tallView(tester);
      march();
      add(OpType.expense, 10000, mains[0].id, DateTime(y, 3, 8));
      await tester.pumpWidget(app(report()));
      await tester.tap(inFlow(mains[0].name));
      await tester.pumpAndSettle();
      final nodes = inFlow(mains[0].name);
      expect(nodes, findsNWidgets(2));
      final totalFirst = tester.getCenter(nodes.first).dx < tester.getCenter(nodes.last).dx;
      await tester.tap(totalFirst ? nodes.first : nodes.last, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(find.byType(StatsDetailScreen), findsNothing);
      await tester.tap(totalFirst ? nodes.last : nodes.first);
      await tester.pumpAndSettle();
      expect(find.text('${mains[0].name} · senza sottocategoria'), findsOneWidget);
    });

    testWidgets('the open category follows the period until it has no amount', (tester) async {
      tallView(tester);
      march();
      add(OpType.expense, 100, mains[0].id, DateTime(y, 4, 2)); // no subcategories in April
      add(OpType.expense, 100, mains[1].id, DateTime(y, 5, 2));
      await tester.pumpWidget(app(report()));
      await tester.tap(inFlow(mains[0].name));
      await tester.pumpAndSettle();
      s.shiftMonth(1);
      await tester.pumpAndSettle();
      expect(find.text('Tutte le categorie'), findsOneWidget);
      s.shiftMonth(1);
      await tester.pumpAndSettle();
      expect(find.text('Tutte le categorie'), findsNothing);
      s.showMonth(DateTime(y, 3, 10));
      await tester.pumpAndSettle();
      expect(find.text('Tutte le categorie'), findsNothing);
    });

    testWidgets('a category without subcategories opens the detail page', (tester) async {
      tallView(tester);
      march();
      await tester.pumpWidget(app(report()));
      await tester.tap(inFlow(mains[1].name));
      await tester.pumpAndSettle();
      expect(find.byType(StatsDetailScreen), findsOneWidget);
    });

    testWidgets('incomes can be opened too', (tester) async {
      tallView(tester);
      march();
      add(OpType.income, 5000, subsOf(mains[8])[0].id, DateTime(y, 3, 2));
      await tester.pumpWidget(app(report()));
      await tester.tap(inFlow(mains[8].name));
      await tester.pumpAndSettle();
      expect(find.text('Entrate › ${mains[8].name}'), findsOneWidget);
      expect(inFlow(subsOf(mains[8])[0].name), findsOneWidget);
    });

    testWidgets('the merged categories open in the card', (tester) async {
      tallView(tester);
      while (mains.length < 12) {
        s.data.categories.add(Category(id: s.data.newId(), name: 'Extra ${mains.length}', color: palette[3], order: 1000));
        mains = s.data.children(null);
      }
      for (var i = 0; i < 12; i++) {
        add(OpType.expense, 10000 - i * 500, mains[i].id, DateTime(y, 3, 5));
      }
      s.showMonth(DateTime(y, 3, 10));
      await tester.pumpWidget(app(report()));
      expect(inFlow(mains[11].name), findsNothing);
      await tester.tap(inFlow('Altre categorie'));
      await tester.pumpAndSettle();
      expect(inFlow(mains[11].name), findsOneWidget);
      expect(find.text('Spese › Altre categorie'), findsOneWidget);
      expect(find.textContaining('Dettaglio di'), findsNothing);
    });

    testWidgets('year mode: one column per year, change from the year before', (tester) async {
      tallView(tester);
      march();
      add(OpType.expense, 40000, mains[1].id, DateTime(y - 1, 5, 5));
      await tester.pumpWidget(app(report()));
      await tester.tap(find.text('Anno'));
      await tester.pumpAndSettle();
      expect(s.summaryByYear, isTrue);
      expect(find.text('Bilancio'), findsOneWidget);
      expect(find.text('Flusso di cassa'), findsOneWidget);
      expect(find.text('Anno per anno'), findsOneWidget);
      expect(find.text('Variazione sul ${y - 1}'), findsOneWidget);
      expect(find.text('+100%'), findsOneWidget);

      await tester.tap(find.text('${y - 1}'));
      await tester.pumpAndSettle();
      expect(s.shownYear, y - 1);
      expect(find.textContaining('Variazione sul'), findsNothing);
    });

    testWidgets('a change of more than ten times has no percentage, here and in the detail', (tester) async {
      narrowView(tester);
      add(OpType.expense, 100, mains[0].id, DateTime(y - 1, 3, 5));
      add(OpType.expense, 100000, mains[0].id, DateTime(y, 3, 5));
      s.showMonth(DateTime(y, 3, 10));
      s.setSummaryByYear(true);
      await tester.pumpWidget(app(report()));
      expect(find.text('Variazione sul ${y - 1}'), findsOneWidget);
      expect(find.text('>10×'), findsOneWidget);

      await tester.pumpWidget(app(StatsDetailScreen(state: s, subject: StatSubject.category(mains[0].id, OpType.expense))));
      expect(find.text("Rispetto all'anno scorso"), findsOneWidget);
      expect(find.text('>10×'), findsOneWidget);
    });

    testWidgets('Report and Riepilogo share the period and Mese | Anno', (tester) async {
      tallView(tester);
      march();
      await tester.pumpWidget(app(ListenableBuilder(listenable: s, builder: (_, _) => HomeShell(state: s))));
      await tester.tap(find.text('Report'));
      await tester.pumpAndSettle();
      expect(find.text('03/$y'), findsOneWidget);
      await tester.tap(find.text('Anno'));
      await tester.pumpAndSettle();
      expect(find.descendant(of: find.byType(AppBar), matching: find.text('$y')), findsOneWidget);
      await tester.tap(find.text('Riepilogo'));
      await tester.pumpAndSettle();
      expect(find.byType(OverviewTab), findsOneWidget);
      expect(find.descendant(of: find.byType(AppBar), matching: find.text('$y')), findsOneWidget);
    });

    testWidgets('a month without operations', (tester) async {
      tallView(tester);
      march();
      s.showMonth(DateTime(y, 4, 10));
      await tester.pumpWidget(app(report()));
      expect(find.text('Senza dati'), findsOneWidget);
      expect(find.text('Flusso di cassa'), findsNothing);
      expect(find.text('Scostamento dalla media'), findsNothing);
      expect(find.text('Spese per categoria'), findsOneWidget);
    });

    for (final brightness in Brightness.values) {
      testWidgets('demo data on a narrow phone, ${brightness.name}', (tester) async {
        narrowView(tester);
        s.data = demoData(today());
        await tester.pumpWidget(app(report(theme: buildTheme(brightness))));
        expect(tester.takeException(), isNull);
        s.shiftMonth(-1); // a complete month
        await tester.pumpAndSettle();
        final home = s.data.children(null)[3].name;
        await tester.tap(inFlow(home));
        await tester.pumpAndSettle();
        expect(find.text('Spese › $home'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Anno'));
        await tester.pumpAndSettle();
        expect(find.text('Flusso di cassa'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
