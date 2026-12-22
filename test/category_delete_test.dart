import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nummi/l10n/l10n.dart';
import 'package:nummi/model.dart';
import 'package:nummi/screens/forms.dart';
import 'package:nummi/screens/manage.dart';
import 'package:nummi/state.dart';

void main() {
  setUpAll(() => appText = lookupAppLocalizations(const Locale('it')));

  Operation addOp(Data d, int? category) {
    final o = Operation(id: d.newId(), type: OpType.expense, amountCents: 1000, category: category, date: DateTime(2026, 1, 5), account: 1);
    d.operations.add(o);
    return o;
  }

  RecurringOrder addRecurring(Data d, int category) {
    final date = DateTime(2026, 1, 5);
    final r = RecurringOrder(
      id: d.newId(), type: OpType.expense, amountCents: 1000, category: category, account: 1, //
      frequency: Frequency.values.first, start: date, nextDate: date,
    );
    d.recurring.add(r);
    return r;
  }

  Template addTemplate(Data d, int category) {
    final t = Template(id: d.newId(), type: OpType.expense, amountCents: 1000, category: category);
    d.templates.add(t);
    return t;
  }

  group('Data.deleteCategory', () {
    test('without a destination leaves everything uncategorized', () {
      final d = Data.withDefaults();
      final food = d.children(null).first;
      final o = addOp(d, food.id), r = addRecurring(d, food.id), t = addTemplate(d, food.id);
      d.deleteCategory(food.id);
      expect([o.category, r.category, t.category], [null, null, null]);
    });

    test('moves operations, recurring orders and templates to the destination', () {
      final d = Data.withDefaults();
      final food = d.children(null).first, car = d.children(null)[2];
      final o = addOp(d, food.id), r = addRecurring(d, food.id), t = addTemplate(d, food.id);
      d.deleteCategory(food.id, moveTo: car.id);
      expect(d.category(food.id), isNull);
      expect([o.category, r.category, t.category], [car.id, car.id, car.id]);
    });

    test('operations of subcategories and of other categories stay where they are', () {
      final d = Data.withDefaults();
      final food = d.children(null).first, car = d.children(null)[2], home = d.children(null)[3];
      final sub = d.children(food.id).first;
      final inSub = addOp(d, sub.id), inHome = addOp(d, home.id), none = addOp(d, null);
      d.deleteCategory(food.id, moveTo: car.id);
      expect([inSub.category, inHome.category, none.category], [sub.id, home.id, null]);
      expect(sub.parent, isNull);
    });

    test('can move to a subcategory of the deleted category', () {
      final d = Data.withDefaults();
      final food = d.children(null).first;
      final sub = d.children(food.id).first;
      final o = addOp(d, food.id);
      d.deleteCategory(food.id, moveTo: sub.id);
      expect(o.category, sub.id);
      expect(d.category(sub.id), isNotNull);
    });

    test('an invalid destination counts as uncategorized', () {
      for (final target in <int Function(Data, Category)>[
        (d, c) => c.id,
        (d, c) => 999999,
        (d, c) => d.special(SpecialCat.transfer)!.id,
      ]) {
        final d = Data.withDefaults();
        final food = d.children(null).first;
        final o = addOp(d, food.id);
        d.deleteCategory(food.id, moveTo: target(d, food));
        expect(o.category, isNull);
      }
    });
  });

  Widget app(Widget home) => MaterialApp(
        locale: const Locale('it'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: home),
      );

  group('picker with an excluded category', () {
    testWidgets('its subcategories can be picked, the category itself cannot', (tester) async {
      final s = AppState()..data = Data.withDefaults();
      final food = s.data.children(null).first;
      final sub = s.data.children(food.id).first;
      final picked = <Category>[];
      await tester.pumpWidget(app(CategoryList(state: s, exclude: food.id, onPick: picked.add)));
      await tester.tap(find.text(food.name));
      await tester.pump();
      expect(find.text('${food.name} (generica)'), findsNothing);
      await tester.tap(find.text(sub.name));
      expect(picked.single.id, sub.id);

      await tester.enterText(find.byType(TextField), food.name);
      await tester.pump();
      expect(find.widgetWithText(ListTile, food.name), findsNothing);
    });

    testWidgets('a category without subcategories is not listed', (tester) async {
      final s = AppState()..data = Data.withDefaults();
      final d = s.data;
      final food = d.children(null).first;
      d.categories.removeWhere((c) => c.parent == food.id);
      await tester.pumpWidget(app(CategoryList(state: s, exclude: food.id, onPick: (_) {})));
      expect(find.text(food.name), findsNothing);
    });
  });

  group('delete dialog', () {
    Future<void> openDialog(WidgetTester tester, AppState s, Category c) async {
      await tester.pumpWidget(app(Builder(
        builder: (context) => TextButton(onPressed: () => openCategoryForm(context, s, existing: c), child: const Text('open')),
      )));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byIcon(Icons.delete_outline));
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
    }

    final deleteButton = find.widgetWithText(FilledButton, 'Elimina');

    testWidgets('uncategorized is the default', (tester) async {
      final s = AppState()..data = Data.withDefaults();
      final food = s.data.children(null).first;
      final o = addOp(s.data, food.id);
      await openDialog(tester, s, food);
      expect(find.text('1 operazione'), findsOneWidget);
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
      expect(s.data.category(food.id), isNull);
      expect(o.category, isNull);
    });

    testWidgets('moving needs a destination, then reassigns the operations', (tester) async {
      final s = AppState()..data = Data.withDefaults();
      final food = s.data.children(null).first, car = s.data.children(null)[2];
      final o = addOp(s.data, food.id);
      await openDialog(tester, s, food);

      // closing the picker without a choice leaves no destination
      await tester.tap(find.text('Sposta in un\'altra categoria'));
      await tester.pumpAndSettle();
      Navigator.pop(tester.element(find.byType(CategoryList)));
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(deleteButton).onPressed, isNull);

      await tester.tap(find.text('Seleziona categoria'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(car.name));
      await tester.pumpAndSettle();
      await tester.tap(find.text('${car.name} (generica)'));
      await tester.pumpAndSettle();
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
      expect(s.data.category(food.id), isNull);
      expect(o.category, car.id);
    });

    testWidgets('cancel deletes nothing', (tester) async {
      final s = AppState()..data = Data.withDefaults();
      final food = s.data.children(null).first;
      final o = addOp(s.data, food.id);
      await openDialog(tester, s, food);
      await tester.tap(find.text('Annulla'));
      await tester.pumpAndSettle();
      expect(s.data.category(food.id), isNotNull);
      expect(o.category, food.id);
    });

    testWidgets('an unused category only asks to confirm', (tester) async {
      final s = AppState()..data = Data.withDefaults();
      final food = s.data.children(null).first;
      await openDialog(tester, s, food);
      expect(find.text('Sposta in un\'altra categoria'), findsNothing);
      await tester.tap(deleteButton);
      await tester.pumpAndSettle();
      expect(s.data.category(food.id), isNull);
    });
  });
}
