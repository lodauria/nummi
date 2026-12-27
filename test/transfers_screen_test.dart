import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nummi/format.dart';
import 'package:nummi/l10n/l10n.dart';
import 'package:nummi/model.dart';
import 'package:nummi/screens/manage.dart';
import 'package:nummi/state.dart';
import 'package:nummi/widgets.dart';

void main() {
  testWidgets('transfers are listed once each, under one header per day, newest first', (tester) async {
    appText = lookupAppLocalizations(const Locale('it'));
    final d = Data.withDefaults(accountName: 'Conto');
    final a = d.accounts.first.id, b = d.newId();
    d.accounts.add(Account(id: b, name: 'Risparmi', openingDate: DateTime(2026, 1, 1)));
    void add(int day, String title) =>
        d.addTransfer(Transfer(id: d.newId(), from: a, to: b, amountCents: 1000, title: title, date: DateTime(2026, 2, day)));
    add(3, 'Vecchio');
    add(9, 'Primo');
    add(9, '');
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('it'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: TransfersScreen(state: AppState()..data = d),
    ));

    expect(tester.widgetList<DayHeader>(find.byType(DayHeader)).map((h) => h.date.day), [9, 3]);
    expect(find.text(longDate(DateTime(2026, 2, 9))), findsOneWidget);
    expect(tester.widgetList<TransferTile>(find.byType(TransferTile)).map((t) => t.transfer.title), ['', 'Primo', 'Vecchio']);
    expect(find.text('Trasferimento'), findsOneWidget); // the one without a title
    expect(find.text('Conto → Risparmi'), findsNWidgets(3));
  });
}
