import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nummi/l10n/l10n.dart';
import 'package:nummi/model.dart';
import 'package:nummi/screens/forms.dart';
import 'package:nummi/state.dart';

void main() {
  setUpAll(() => appText = lookupAppLocalizations(const Locale('it')));

  /// Opens a new operation form (the calculator shows first: closed with ✕).
  Future<AppState> openForm(WidgetTester tester, {bool titleFromCategory = false, bool newRecurring = false, String amount = ''}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final s = AppState()..data = Data.withDefaults();
    s.data.settings.titleFromCategory = titleFromCategory;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('it'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: OperationForm(state: s, newRecurring: newRecurring),
    ));
    await tester.pumpAndSettle();
    for (final k in amount.split('')) {
      await tester.tap(find.text(k).last);
    }
    // the calculator dialog is on top: its ✕ / ✓ are the last ones (✓ also marks Spesa)
    await tester.tap(find.byIcon(amount.isEmpty ? Icons.close : Icons.check).last);
    await tester.pumpAndSettle();
    return s;
  }

  /// Opens the category picker (the first ▾ of the form) and picks [sub] under [main].
  Future<void> pick(WidgetTester tester, String main, String sub) async {
    await tester.tap(find.byIcon(Icons.arrow_drop_down).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(main));
    await tester.pumpAndSettle();
    await tester.tap(find.text(sub));
    await tester.pumpAndSettle();
  }

  TextEditingController titleController(WidgetTester tester) =>
      tester.widgetList<TextField>(find.byType(TextField)).firstWhere((f) => f.decoration?.hintText == appText.enterTitle).controller!;

  testWidgets('picking a category fills the title when the setting is on', (tester) async {
    final s = await openForm(tester, titleFromCategory: true);
    final food = s.data.children(null).first;
    final subs = s.data.children(food.id);
    await pick(tester, food.name, subs[0].name);
    expect(titleController(tester).text, subs[0].name);
    // another category replaces the automatic title
    await pick(tester, food.name, subs[1].name);
    expect(titleController(tester).text, subs[1].name);
    // a title typed by hand is kept
    titleController(tester).text = 'Cena da Mario';
    await pick(tester, food.name, subs[0].name);
    expect(titleController(tester).text, 'Cena da Mario');
  });

  testWidgets('the title stays empty when the setting is off', (tester) async {
    final s = await openForm(tester, titleFromCategory: false);
    final food = s.data.children(null).first;
    await pick(tester, food.name, s.data.children(food.id).first.name);
    expect(titleController(tester).text, '');
  });

  testWidgets('"+" in recurring orders creates a recurring order', (tester) async {
    final s = await openForm(tester, newRecurring: true, amount: '12');
    expect(find.text('Nuovo ordine ricorrente'), findsOneWidget);
    // the recurrence is always on: no checkbox, frequency and end date shown
    expect(find.widgetWithText(CheckboxListTile, 'Ordine ricorrente'), findsNothing);
    expect(find.text('Frequenza'), findsOneWidget);
    expect(find.text('Data di inizio'), findsOneWidget);
    final food = s.data.children(null).first;
    await pick(tester, food.name, s.data.children(food.id).first.name);
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'OK'));
    await tester.tap(find.widgetWithText(FilledButton, 'OK'));
    await tester.pumpAndSettle();
    expect(s.data.recurring, hasLength(1));
    final r = s.data.recurring.single;
    expect((r.amountCents, r.frequency, r.start), (1200, Frequency.monthly, today()));
    // starting today: today's occurrence is booked right away
    expect(s.data.operations.where((o) => o.recurring == r.id), hasLength(1));
  });

  testWidgets('a new operation still has the recurring checkbox off', (tester) async {
    await openForm(tester);
    expect(find.text('Nuova operazione'), findsOneWidget);
    expect(find.widgetWithText(CheckboxListTile, 'Ordine ricorrente'), findsOneWidget);
    expect(find.text('Frequenza'), findsNothing);
  });

  testWidgets('fields order: title, date, account, tags, note', (tester) async {
    await openForm(tester, titleFromCategory: false);
    double y(Finder f) => tester.getTopLeft(f.first).dy;
    final title = y(find.text(appText.enterTitle));
    final date = y(find.text(appText.date));
    final account = y(find.text(appText.account));
    final tags = y(find.text(appText.addTags));
    final note = y(find.text(appText.enterNote));
    expect(title < date && date < account && account < tags && tags < note, true);
  });
}
