import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nummi/l10n/l10n.dart';
import 'package:nummi/model.dart';
import 'package:nummi/screens/forms.dart';
import 'package:nummi/state.dart';

void main() {
  setUpAll(() => appText = lookupAppLocalizations(const Locale('it')));

  Future<(AppState, List<Category>)> pump(WidgetTester tester, {bool manage = false}) async {
    final s = AppState()..data = Data.withDefaults();
    final picked = <Category>[];
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('it'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Scaffold(body: CategoryList(state: s, manage: manage, onPick: picked.add)),
    ));
    return (s, picked);
  }

  testWidgets('picker starts with main categories only and opens one at a time', (tester) async {
    final (s, picked) = await pump(tester);
    final d = s.data;
    final food = d.children(null).first;
    final car = d.children(null)[2];
    final foodSub = d.children(food.id).first;
    final carSub = d.children(car.id).first;

    expect(find.text(food.name), findsOneWidget);
    expect(find.text(foodSub.name), findsNothing);

    // tapping a main category with subcategories opens them instead of picking it
    await tester.tap(find.text(food.name));
    await tester.pump();
    expect(picked, isEmpty);
    expect(find.text(foodSub.name), findsOneWidget);
    expect(find.text('${food.name} (generica)'), findsOneWidget);

    // opening another one closes the first
    await tester.tap(find.text(car.name));
    await tester.pump();
    expect(find.text(foodSub.name), findsNothing);
    expect(find.text(carSub.name), findsOneWidget);

    await tester.tap(find.text(carSub.name));
    expect(picked.single.id, carSub.id);

    // the "(generica)" row picks the main category itself
    await tester.tap(find.text('${car.name} (generica)'));
    expect(picked.last.id, car.id);
  });

  testWidgets('search shows matching subcategories without opening anything', (tester) async {
    final (s, _) = await pump(tester);
    final d = s.data;
    final food = d.children(null).first;
    final foodSub = d.children(food.id).first;
    await tester.enterText(find.byType(TextField), foodSub.name);
    await tester.pump();
    expect(find.text(foodSub.name), findsWidgets);
  });

  testWidgets('categories screen keeps the whole tree open', (tester) async {
    final (s, _) = await pump(tester, manage: true);
    final d = s.data;
    final food = d.children(null).first;
    expect(find.text(d.children(food.id).first.name), findsOneWidget);
  });
}
