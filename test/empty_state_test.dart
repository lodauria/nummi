import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nummi/l10n/l10n.dart';
import 'package:nummi/widgets.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget body) => tester.pumpWidget(MaterialApp(
        locale: const Locale('it'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: body),
      ));

  void expectCentred(WidgetTester tester) {
    final width = tester.getSize(find.byType(Scaffold)).width;
    expect(tester.getCenter(find.text('Vuoto')).dx, moreOrLessEquals(width / 2, epsilon: 1));
    expect(tester.getCenter(find.byIcon(Icons.query_stats)).dx, moreOrLessEquals(width / 2, epsilon: 1));
  }

  testWidgets('empty message is centred as a page body', (tester) async {
    await pump(tester, const EmptyState(text: 'Vuoto'));
    expectCentred(tester);
    // still near the top, as in the lists
    expect(tester.getTopLeft(find.byIcon(Icons.query_stats)).dy, lessThan(100));
  });

  testWidgets('empty message is centred inside a list', (tester) async {
    await pump(tester, ListView(children: const [EmptyState(text: 'Vuoto')]));
    expectCentred(tester);
  });
}
