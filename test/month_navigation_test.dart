import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nummi/l10n/l10n.dart';
import 'package:nummi/model.dart';
import 'package:nummi/state.dart';

/// Days are 23 or 25 hours long when the clocks change, e.g. on 31/10/2021 in Italy.
/// Dart uses the time zone of the machine: where clocks never change (UTC) these tests
/// pass even with calculations based on 24-hour days.
void main() {
  setUpAll(() => appText = lookupAppLocalizations(const Locale('it')));

  // With first day 26 the period ends on the 25th, when the clocks changed in October 2020.
  for (final firstDay in [1, 26]) {
    test('arrows visit every month, first day $firstDay', () {
      final s = AppState()..data = Data.withDefaults();
      s.data.settings.firstDayOfMonth = firstDay;
      s.data.operations.add(Operation(
          id: s.data.newId(), type: OpType.expense, amountCents: 100, date: DateTime(2020, 1, 28), account: s.data.accounts[0].id));

      s.showMonth(DateTime(2020, 1, 28));
      for (var i = 1; i <= 36; i++) {
        s.shiftMonth(1);
        expect(s.month.start, DateTime(2020, 1 + i, firstDay));
      }
      for (var i = 35; i >= 0; i--) {
        s.shiftMonth(-1);
        expect(s.month.start, DateTime(2020, 1 + i, firstDay));
      }
    });
  }

  test('a period counts all its days', () {
    for (var m = 1; m <= 12; m++) {
      expect(monthPeriod(DateTime(2021, m, 1), 1).days, daysInMonth(2021, m), reason: 'month $m');
    }
  });
}
