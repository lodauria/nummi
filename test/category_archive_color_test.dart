import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nummi/l10n/l10n.dart';
import 'package:nummi/model.dart';
import 'package:nummi/screens/forms.dart';
import 'package:nummi/screens/manage.dart';
import 'package:nummi/state.dart';
import 'package:nummi/vault.dart';
import 'package:nummi/widgets.dart';

void main() {
  setUpAll(() => appText = lookupAppLocalizations(const Locale('it')));

  Widget app(Widget home) => MaterialApp(
        locale: const Locale('it'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: home),
      );

  group('colours', () {
    test('shades keep the hue and go lighter or darker', () {
      const base = 0xFFE91E63;
      expect(shadeColor(base, 0), base);
      final h = HSLColor.fromColor(const Color(base));
      final light = HSLColor.fromColor(Color(shadeColor(base, 2)));
      final dark = HSLColor.fromColor(Color(shadeColor(base, -2)));
      expect(light.lightness, greaterThan(h.lightness));
      expect(dark.lightness, lessThan(h.lightness));
      expect(light.hue, closeTo(h.hue, 1));
      expect(dark.hue, closeTo(h.hue, 1));
      expect(shadeColor(base, 99), shadeColor(base, maxShade));
    });

    test('loading old data gives mains a palette colour and subcategories their parent\'s', () {
      final d = Data.withDefaults();
      final main = d.children(null).first;
      final sub = d.children(main.id).first;
      main.color = 0xFFE91E64; // almost the palette pink
      sub.color = 0xFF123456;
      final back = Data.fromJson(d.toJson());
      expect(back.category(main.id)!.color, 0xFFE91E63);
      expect(back.category(sub.id)!.color, 0xFFE91E63);
      expect(back.categoryColor(sub.id), 0xFFE91E63);
    });

    test('a subcategory follows its parent colour with its shade', () {
      final d = Data.withDefaults();
      final main = d.children(null).first;
      final sub = d.children(main.id).first..shade = -3;
      main.color = palette[2];
      expect(d.categoryColor(sub.id), shadeColor(palette[2], -3));
      final back = Data.fromJson(d.toJson());
      expect(back.category(sub.id)!.shade, -3);
    });

    test('backups keep palette colours, shades and archived flags', () async {
      final d = Data.withDefaults();
      final main = d.children(null).first
        ..color = palette[5]
        ..archived = true;
      final sub = d.children(main.id).first..shade = 2;
      final back = await readBackup(await makeBackup(d, 'backup password'), 'backup password');
      expect(back.category(main.id)!.color, palette[5]);
      expect(back.category(main.id)!.archived, isTrue);
      expect(back.category(sub.id)!.shade, 2);
      expect(back.categoryColor(sub.id), shadeColor(palette[5], 2));
    });

    test('deleting a main category gives its lifted children its palette colour', () {
      final d = Data.withDefaults();
      final main = d.children(null).first;
      final sub = d.children(main.id).first..shade = 2;
      d.deleteCategory(main.id);
      expect(sub.parent, isNull);
      expect(sub.shade, 0);
      expect(d.categoryColor(sub.id), main.color);
    });
  });

  group('archive', () {
    test('archived flag is saved and inherited by subcategories', () {
      final d = Data.withDefaults();
      final main = d.children(null).first..archived = true;
      final sub = d.children(main.id).first;
      expect(d.isArchived(sub), isTrue);
      expect(Data.fromJson(d.toJson()).category(main.id)!.archived, isTrue);
    });

    testWidgets('picker hides archived categories; filters and the categories screen show them', (tester) async {
      final s = AppState()..data = Data.withDefaults();
      final d = s.data;
      final food = d.children(null).first..archived = true;
      final car = d.children(null)[2];
      final carSub = d.children(car.id).first..archived = true;

      await tester.pumpWidget(app(CategoryList(state: s, onPick: (_) {})));
      expect(find.text(food.name), findsNothing);
      await tester.tap(find.text(car.name));
      await tester.pump();
      expect(find.text(carSub.name), findsNothing);
      // search and A-Z leave them out too
      await tester.enterText(find.byType(TextField), d.children(food.id).first.name);
      await tester.pump();
      expect(find.widgetWithText(ListTile, d.children(food.id).first.name), findsNothing);

      await tester.pumpWidget(app(CategoryList(key: UniqueKey(), state: s, includeArchived: true, onPick: (_) {})));
      expect(find.text(food.name), findsOneWidget);

      await tester.pumpWidget(app(CategoryList(key: UniqueKey(), state: s, manage: true, onPick: (_) {})));
      expect(find.text(food.name), findsOneWidget);
      await tester.scrollUntilVisible(find.text(carSub.name), 200, scrollable: find.byType(Scrollable).last);
      expect(find.text(carSub.name), findsOneWidget);
    });
  });

  group('category form', () {
    Future<void> open(WidgetTester tester, AppState s, Category c) async {
      await tester.pumpWidget(const SizedBox()); // drops a sheet left open by a previous call
      await tester.pumpWidget(app(Builder(
        builder: (context) => TextButton(onPressed: () => openCategoryForm(context, s, existing: c), child: const Text('open')),
      )));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('main categories pick a palette colour, subcategories only a shade', (tester) async {
      final s = AppState()..data = Data.withDefaults();
      final main = s.data.children(null).first;
      await open(tester, s, main);
      expect(find.byType(ColorChooser), findsOneWidget);
      expect(find.byType(ShadeSlider), findsNothing);

      final sub = s.data.children(main.id).first;
      await open(tester, s, sub);
      expect(find.byType(ColorChooser), findsNothing);
      expect(find.byType(ShadeSlider), findsOneWidget);
    });

    testWidgets('a subcategory can be archived and given a shade from the form', (tester) async {
      final s = AppState()..data = Data.withDefaults();
      final main = s.data.children(null).first;
      final sub = s.data.children(main.id).first;
      await open(tester, s, sub);
      await tester.drag(find.byType(Slider), const Offset(400, 0));
      await tester.tap(find.byType(Switch));
      await tester.pump();
      await tester.ensureVisible(find.text('OK'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(sub.archived, isTrue);
      expect(sub.shade, maxShade);
      expect(sub.color, main.color);
    });
  });
}
