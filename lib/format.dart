// Money and date formatting in the language the app is showing (appText).

import 'package:intl/intl.dart';

import 'l10n/l10n.dart';

List<String> get monthsShort => splitList(appText.monthsShort);

/// Decimal separator of the current language: "," in Italian, "." in English.
String get decimalSeparator => NumberFormat.decimalPattern(appText.localeName).symbols.DECIMAL_SEP;
String get _groupSeparator => NumberFormat.decimalPattern(appText.localeName).symbols.GROUP_SEP;

/// Languages that write the currency before the amount (€1,234.56 instead of 1.234,56 €).
const _currencyFirst = {'en'};

/// Puts [cur] next to an already formatted [amount] (without sign), as the language does.
String _withCurrency(String sign, String amount, String cur) {
  if (!_currencyFirst.contains(appText.localeName)) return '$sign$amount $cur';
  // symbols like € $ £ stick to the number, codes like CHF or kr keep a space
  final space = RegExp(r'[A-Za-z]$').hasMatch(cur) ? ' ' : '';
  return '$sign$cur$space$amount';
}

/// 1.234,56 € in Italian, €1,234.56 in English.
String fmtMoney(int cents, String cur) {
  final abs = cents.abs();
  final units = (abs ~/ 100).toString();
  final dec = (abs % 100).toString().padLeft(2, '0');
  final g = _groupSeparator;
  final b = StringBuffer();
  for (var i = 0; i < units.length; i++) {
    if (i > 0 && (units.length - i) % 3 == 0) b.write(g);
    b.write(units[i]);
  }
  return _withCurrency(cents < 0 ? '-' : '', '$b$decimalSeparator$dec', cur);
}

/// Short amount for chart axes: 1,2k € / €1.2k.
String fmtMoneyShort(int cents, String cur) {
  final v = cents / 100;
  final sign = v < 0 ? '-' : '';
  final a = v.abs();
  final s = a >= 1000 ? '${(a / 1000).toStringAsFixed(a >= 10000 ? 0 : 1).replaceAll('.', decimalSeparator)}k' : a.toStringAsFixed(0);
  return _withCurrency(sign, s, cur);
}

/// Percentage with [digits] decimals: 12,5% / 12.5%.
String fmtPercent(double v, {int digits = 0}) => '${v.toStringAsFixed(digits).replaceAll('.', decimalSeparator)}%';

/// Percent change with its sign: +25%, -40%. Above ten times the reference it is ">10×": against
/// a tiny reference the percentage would be huge and say nothing.
String fmtChange(double percent) => percent > 900 ? '>10×' : '${percent > 0 ? '+' : ''}${fmtPercent(percent)}';

/// Value for an edit field: 1234,56 / 1234.56
String moneyInput(int cents) => '${cents ~/ 100}$decimalSeparator${(cents % 100).abs().toString().padLeft(2, '0')}';

/// Parses "12", "12,5", "1.234,56", "1,234.56", "1234.56" into cents. Rejects negatives and junk.
/// With both separators the last one is the decimal one; with only one, it is a thousands
/// separator when it is not the language's decimal separator and exactly 3 digits follow it.
int? parseMoney(String input) {
  final s = input.replaceAll(RegExp(r'[\s€$£¥₹]'), '');
  if (s.isEmpty || s.startsWith('-')) return null;
  final comma = s.lastIndexOf(',');
  final dot = s.lastIndexOf('.');
  String intPart = s, frac = '';
  if (comma >= 0 || dot >= 0) {
    final last = comma > dot ? comma : dot;
    final sep = s[last];
    final other = sep == ',' ? '.' : ',';
    final grouping = !s.contains(other) && sep != decimalSeparator && s.length - last - 1 == 3;
    if (grouping) {
      intPart = s.replaceAll(sep, '');
    } else {
      intPart = s.substring(0, last).replaceAll(other, '');
      frac = s.substring(last + 1);
      if (intPart.contains(sep)) return null;
    }
  }
  final digits = RegExp(r'^\d*$');
  if (!digits.hasMatch(intPart) || !digits.hasMatch(frac) || frac.length > 2) return null;
  if (intPart.length > 12) return null;
  final units = intPart.isEmpty ? 0 : int.parse(intPart);
  final f = frac.isEmpty ? 0 : (frac.length == 1 ? int.parse(frac) * 10 : int.parse(frac));
  return units * 100 + f;
}

/// dd-MM-yyyy, the app's date format.
String fmtDate(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';

/// dd-MM-yyyy HH:mm
String fmtDateTime(DateTime t) => '${fmtDate(t)} ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

/// Month period title: "11/2026", or "15-10 → 14-11" when months start on another day.
String monthTitle(DateTime start, DateTime end) {
  String d2(int v) => v.toString().padLeft(2, '0');
  if (start.day == 1) return '${d2(start.month)}/${start.year}';
  return '${d2(start.day)}-${d2(start.month)} → ${d2(end.day)}-${d2(end.month)}';
}

/// "Giovedì 13 novembre 2026" / "Thursday, November 13, 2026".
String longDate(DateTime d) => appText.longDate(
      splitList(appText.weekdays)[d.weekday - 1],
      '${d.day}',
      splitList(appText.monthsInDate)[d.month - 1],
      '${d.year}',
    );
