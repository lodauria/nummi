import 'model.dart';

// Statistics shared by Riepilogo, the detail page and Report. They all follow Data.statOps:
// nothing after today, transfers left out when the setting says so.

/// The year view: the twelve month periods of [year], January to December, with the "first
/// day of the month" setting. With first day 1 it is the calendar year.
Period statYear(int year, int firstDay) {
  final fd = firstDay.clamp(1, 28);
  return Period(monthPeriod(DateTime(year, 1, fd), fd).start, monthPeriod(DateTime(year, 12, fd), fd).end);
}

/// The month periods of [year], January first, up to the one containing [now].
List<Period> yearMonths(int year, int firstDay, DateTime now) {
  final fd = firstDay.clamp(1, 28);
  final out = <Period>[];
  for (var m = 1; m <= 12; m++) {
    final p = monthPeriod(DateTime(year, m, fd), fd);
    if (p.start.isAfter(now)) break;
    out.add(p);
  }
  return out;
}

/// The 12 month periods ending with [last], oldest first.
List<Period> last12Months(Period last, int firstDay) {
  final out = [last];
  while (out.length < 12) {
    out.insert(0, monthPeriod(out.first.start.subtract(const Duration(days: 1)), firstDay));
  }
  return out;
}

/// What a detail page is about: a category (null = uncategorized) for one type, or a tag
/// (both types).
class StatSubject {
  final int? category;
  final String? tag;
  final OpType? type;
  const StatSubject.category(this.category, OpType this.type) : tag = null;
  const StatSubject.tag(String this.tag)
      : category = null,
        type = null;
  bool get isTag => tag != null;
}

extension DataStats on Data {
  /// Whether [o] belongs to [s]. A main category includes its subcategories; uncategorized
  /// includes operations whose category was deleted, as [Data.byCategory] does.
  bool matches(StatSubject s, Operation o) {
    if (s.isTag) return o.tags.contains(s.tag);
    if (o.type != s.type) return false;
    if (s.category == null) return rootCategory(o.category) == null;
    final c = category(s.category);
    if (c != null && c.parent == null) return rootCategory(o.category) == s.category;
    return o.category == s.category;
  }

  Iterable<Operation> _subjectOps(StatSubject s, Period p, DateTime? now) =>
      statOps(now: now).where((o) => p.contains(o.date) && matches(s, o));

  /// The operations of [s] in [p], newest first.
  List<Operation> subjectOps(StatSubject s, Period p, {DateTime? now}) =>
      _subjectOps(s, p, now).toList()..sort((a, b) => b.date.compareTo(a.date));

  /// (income, expense) of [s] in [p].
  (int, int) subjectTotals(StatSubject s, Period p, {DateTime? now}) {
    var inc = 0, exp = 0;
    for (final o in _subjectOps(s, p, now)) {
      if (o.type == OpType.income) {
        inc += o.amountCents;
      } else {
        exp += o.amountCents;
      }
    }
    return (inc, exp);
  }

  /// The amount of [s] of one [type] in each of [months].
  List<int> monthlyAmounts(StatSubject s, OpType type, List<Period> months, {DateTime? now}) => [
        for (final p in months) _subjectOps(s, p, now).where((o) => o.type == type).fold(0, (a, o) => a + o.amountCents),
      ];

  /// Average of [amounts] (one per month of [months]) over the months that end on or after the
  /// first operation; 0 when there is none.
  int monthlyAverage(List<int> amounts, List<Period> months, {DateTime? now}) {
    final first = firstOperationDate(now: now);
    if (first == null) return 0;
    var sum = 0, n = 0;
    for (var i = 0; i < months.length; i++) {
      if (months[i].end.isBefore(first)) continue;
      sum += amounts[i];
      n++;
    }
    return n == 0 ? 0 : (sum / n).round();
  }

  /// Income − expense summed month after month over [months].
  List<int> accumulatedNet(List<Period> months, {DateTime? now}) {
    var acc = 0;
    final out = <int>[];
    for (final p in months) {
      final (inc, exp) = totals(p, now: now);
      acc += inc - exp;
      out.add(acc);
    }
    return out;
  }

  /// Amount per category of [s]'s operations of one [type] in [p], largest first: by exact
  /// category for a category (its subcategories and itself), by main category for a tag.
  List<(int?, int)> subjectBreakdown(StatSubject s, OpType type, Period p, {DateTime? now}) {
    final map = <int?, int>{};
    for (final o in _subjectOps(s, p, now)) {
      if (o.type != type) continue;
      final k = s.isTag ? rootCategory(o.category) : o.category;
      map[k] = (map[k] ?? 0) + o.amountCents;
    }
    return map.entries.map((e) => (e.key, e.value)).toList()..sort((a, b) => b.$2.compareTo(a.$2));
  }

  /// (tag, income, expense) for every tag used in [p], largest total first.
  List<(String, int, int)> tagTotals(Period p, {DateTime? now}) {
    final inc = <String, int>{}, exp = <String, int>{};
    for (final o in statOps(now: now)) {
      if (!p.contains(o.date)) continue;
      final m = o.type == OpType.income ? inc : exp;
      for (final t in o.tags) {
        m[t] = (m[t] ?? 0) + o.amountCents;
      }
    }
    final list = [for (final t in {...inc.keys, ...exp.keys}) (t, inc[t] ?? 0, exp[t] ?? 0)];
    list.sort((a, b) => (b.$2 + b.$3).compareTo(a.$2 + a.$3));
    return list;
  }
}
