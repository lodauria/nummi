import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nummi/l10n/l10n.dart';
import 'package:nummi/model.dart';
import 'package:nummi/widgets.dart';

void main() {
  setUpAll(() => appText = lookupAppLocalizations(const Locale('it')));

  /// Opens the picker on [shown] and returns a holder for its result.
  Future<List<DateTime?>> open(WidgetTester tester, {required DateTime shown, required DateTime? first}) async {
    final result = <DateTime?>[];
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('it'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => result.add(await pickMonth(context, shown: shown, first: first, firstDayOfMonth: 1)),
          child: const Text('open'),
        ),
      ),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return result;
  }

  bool enabled(WidgetTester tester, String month) {
    final b = tester.widget<ButtonStyleButton>(find.ancestor(of: find.text(month), matching: find.bySubtype<ButtonStyleButton>()));
    return b.onPressed != null;
  }

  testWidgets('months before the first operation and after today are disabled', (tester) async {
    final now = today();
    final first = DateTime(now.year - 1, 3, 10);
    final result = await open(tester, shown: DateTime(now.year - 1, 6, 1), first: first);
    expect(find.text('${now.year - 1}'), findsOneWidget);
    expect(enabled(tester, 'Feb'), false);
    expect(enabled(tester, 'Mar'), true);
    expect(enabled(tester, 'Dic'), true);
    await tester.tap(find.text('Ago'));
    await tester.pumpAndSettle();
    expect(result.single, DateTime(now.year - 1, 8, 1));
  });

  testWidgets('the current month button goes back to today', (tester) async {
    final now = today();
    final result = await open(tester, shown: DateTime(now.year - 1, 6, 1), first: DateTime(now.year - 2, 1, 1));
    await tester.tap(find.text('Mese corrente'));
    await tester.pumpAndSettle();
    expect(result.single, DateTime(now.year, now.month, 1));
  });

  testWidgets('without operations only the current month can be picked', (tester) async {
    final now = today();
    await open(tester, shown: now, first: null);
    expect(find.text('${now.year}'), findsOneWidget);
    final names = 'Gen|Feb|Mar|Apr|Mag|Giu|Lug|Ago|Set|Ott|Nov|Dic'.split('|');
    for (var m = 1; m <= 12; m++) {
      expect(enabled(tester, names[m - 1]), m == now.month, reason: names[m - 1]);
    }
  });
}
