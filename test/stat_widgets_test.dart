import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nummi/l10n/l10n.dart';
import 'package:nummi/model.dart';
import 'package:nummi/widgets.dart';

void main() {
  setUpAll(() => appText = lookupAppLocalizations(const Locale('it')));

  testWidgets('StatRow bars have the same width whatever the amount or chevron', (tester) async {
    Widget row(String name, int amount, VoidCallback? onTap) =>
        StatRow(leading: const SizedBox(width: 40, height: 40), name: name, color: Colors.red, amount: amount, side: OpType.expense, total: 1000000, currency: '€', onTap: onTap);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: Column(children: [row('A', 5, () {}), row('B', 123456789, null), row('C', 99, () {})])),
    ));
    final widths = [for (final e in tester.widgetList(find.byType(LinearProgressIndicator))) tester.getSize(find.byWidget(e)).width];
    expect(widths.length, 3);
    expect(widths.toSet().length, 1);
  });

  testWidgets('LineChart with negative values paints without error', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SizedBox(width: 300, child: LineChart(series: [(Colors.red, [-250000, -1000, 5000])], xLabels: const ['a', 'b', 'c'], currency: '€', highlight: 1))),
    ));
    expect(tester.takeException(), isNull);
  });
}
