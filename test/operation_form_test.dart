import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nummi/l10n/l10n.dart';
import 'package:nummi/model.dart';
import 'package:nummi/screens/forms.dart';
import 'package:nummi/state.dart';

void main() {
  setUpAll(() => appText = lookupAppLocalizations(const Locale('it')));

  /// Opens a new operation form (the calculator shows first: closed with ✕).
  Future<AppState> openForm(WidgetTester tester, {required bool titleFromCategory}) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    final s = AppState()..data = Data.withDefaults();
    s.data.settings.titleFromCategory = titleFromCategory;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('it'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: OperationForm(state: s),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.close));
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
