import 'model.dart';

// Statistics shared by Riepilogo, the detail page and Report. They all follow Data.statOps:
// nothing after today, transfers left out when the setting says so, and only what matches the
// filter on a view made by Data.filteredBy.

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
/// (both types). With [Settings.netByCategory] a category counts both types too, and [type] is
/// only the side it was opened from.
class StatSubject {
  final int? category;
  final String? tag;
  final OpType? type;
  /// Only the operations directly in [category], without those of its subcategories.
  final bool directOnly;
  const StatSubject.category(this.category, OpType this.type)
      : tag = null,
        directOnly = false;
  const StatSubject.direct(int this.category, OpType this.type)
      : tag = null,
        directOnly = true;
  const StatSubject.tag(String this.tag)
      : category = null,
        type = null,
        directOnly = false;
  bool get isTag => tag != null;
}

extension DataStats on Data {
  /// Whether the incomes and expenses of [s] are netted.
  bool isNetted(StatSubject s) => !s.isTag && settings.netByCategory;

  /// The side a category is on in [p]: when netted, the one of its balance there ([s]'s own
  /// type at zero).
  OpType subjectSide(StatSubject s, Period p, {DateTime? now}) {
    if (!isNetted(s)) return s.type!;
    final (inc, exp) = subjectTotals(s, p, now: now);
    return inc > exp ? OpType.income : (inc < exp ? OpType.expense : s.type!);
  }

  /// Whether [o] belongs to [s]. A main category includes its subcategories, unless
  /// [StatSubject.directOnly]; uncategorized includes operations whose category was deleted, as
  /// [Data.byCategory] does.
  bool matches(StatSubject s, Operation o) {
    if (s.isTag) return o.tags.contains(s.tag);
    if (!isNetted(s) && o.type != s.type) return false;
    if (s.category == null) return rootCategory(o.category) == null;
    if (s.directOnly) return o.category == s.category;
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

  /// The amount of [s] of one [type] in each of [months]. When netted, it is negative in the
  /// months whose balance is on the other side.
  List<int> monthlyAmounts(StatSubject s, OpType type, List<Period> months, {DateTime? now}) => [
        for (final p in months)
          _subjectOps(s, p, now).fold(0, (a, o) => o.type == type ? a + o.amountCents : (isNetted(s) ? a - o.amountCents : a)),
      ];

  /// The amount of [s] of one [type] in the year before [year], to compare [year] with: the
  /// whole year, or up to the same day when [year] is still running at [now]. When netted, it is
  /// negative if the balance was on the other side.
  int previousYearAmount(StatSubject s, OpType type, int year, {DateTime? now}) {
    final day = now ?? today();
    var p = statYear(year - 1, settings.firstDayOfMonth);
    if (!statYear(year, settings.firstDayOfMonth).end.isBefore(day)) {
      // 29 February becomes 28 February
      final last = daysInMonth(day.year - 1, day.month);
      p = Period(p.start, DateTime(day.year - 1, day.month, day.day > last ? last : day.day));
    }
    return monthlyAmounts(s, type, [p], now: now).single;
  }

  /// Average of [amounts] (one per month of [months]) over the months that end on or after the
  /// first operation and within the dates of [Data.statFilter]; 0 when there is none.
  int monthlyAverage(List<int> amounts, List<Period> months, {DateTime? now}) {
    final first = firstStatDate(now: now);
    if (first == null) return 0;
    final to = statFilter?.to;
    var sum = 0, n = 0;
    for (var i = 0; i < months.length; i++) {
      if (months[i].end.isBefore(first) || (to != null && months[i].start.isAfter(to))) continue;
      sum += amounts[i];
      n++;
    }
    return n == 0 ? 0 : (sum / n).round();
  }

  /// Amount per category of [s]'s operations of one [type] in [p], largest first: by exact
  /// category for a category (its subcategories and itself), by main category for a tag.
  /// When netted, a category on the other side has a negative amount and zeros are left out.
  List<(int?, int)> subjectBreakdown(StatSubject s, OpType type, Period p, {DateTime? now}) {
    final netted = isNetted(s);
    final map = <int?, int>{};
    for (final o in _subjectOps(s, p, now)) {
      if (!netted && o.type != type) continue;
      final k = s.isTag ? rootCategory(o.category) : o.category;
      map[k] = (map[k] ?? 0) + (o.type == type ? o.amountCents : -o.amountCents);
    }
    if (netted) map.removeWhere((_, v) => v == 0);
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

enum FlowKind { category, other, savings, fromSavings }

/// One box of the cash-flow diagram.
class FlowNode {
  final FlowKind kind;
  /// For [FlowKind.category]; null is "uncategorized".
  final int? category;
  final int amount; // always > 0
  /// Positive breakdown amounts, largest first, when the category has subcategories in the
  /// period; empty otherwise.
  final List<int> parts;
  /// For [FlowKind.other]: the merged categories, largest first.
  final List<(int?, int)> merged;
  /// In the breakdown of [category]: the operations directly in it, not its balance.
  final bool direct;
  const FlowNode(this.kind, this.amount, {this.category, this.parts = const [], this.merged = const [], this.direct = false});
  bool get hasSubcategories => parts.isNotEmpty;
}

/// Money entering on the left and leaving on the right; both columns have the same total.
class CashFlow {
  final List<FlowNode> left, right;
  const CashFlow(this.left, this.right);
  bool get isEmpty => left.isEmpty && right.isEmpty;
}

/// Stacked columns: [values] has one list per period, with one amount per entry of
/// [categories] plus a last amount for the merged rest when [hasOther].
class ExpenseColumns {
  final List<Period> periods;
  final List<int?> categories; // stack order, largest total first
  final bool hasOther;
  final List<List<int>> values;
  const ExpenseColumns(this.periods, this.categories, this.hasOther, this.values);
  bool get isEmpty => values.every((c) => c.every((v) => v == 0));
}

/// The data of the Report charts.
extension ReportStats on Data {
  FlowNode _categoryNode(int? cat, int amount, OpType side, Period p, DateTime? now) {
    var parts = const <int>[];
    if (cat != null) {
      final rows = subjectBreakdown(StatSubject.category(cat, side), side, p, now: now);
      if (rows.any((r) => r.$1 != cat)) parts = [for (final r in rows) if (r.$2 > 0) r.$2];
    }
    return FlowNode(FlowKind.category, amount, category: cat, parts: parts);
  }

  /// Income categories on the left, expense categories on the right; the difference is a
  /// savings node on the shorter side. Beyond the limits the smallest categories of a side are
  /// merged, but never just one.
  CashFlow cashFlow(Period p, {int maxIncome = 4, int maxExpense = 7, DateTime? now}) {
    (List<FlowNode>, int) column(OpType side, int max) {
      final rows = byCategory(p, side, now: now);
      final shown = rows.length >= max + 2 ? max : rows.length;
      final rest = rows.sublist(shown);
      final nodes = [
        for (final (cat, amount) in rows.take(shown)) _categoryNode(cat, amount, side, p, now),
        if (rest.isNotEmpty) FlowNode(FlowKind.other, rest.fold(0, (a, r) => a + r.$2), merged: rest),
      ];
      return (nodes, rows.fold(0, (a, r) => a + r.$2));
    }

    final (left, inc) = column(OpType.income, maxIncome);
    final (right, exp) = column(OpType.expense, maxExpense);
    if (inc > exp) right.add(FlowNode(FlowKind.savings, inc - exp));
    if (exp > inc) left.add(FlowNode(FlowKind.fromSavings, exp - inc));
    return CashFlow(left, right);
  }

  /// [category] on one side and its breakdown on the other. Netted rows with the opposite sign
  /// go next to the category, so the columns stay equal.
  CashFlow categoryFlow(int? category, OpType side, Period p, {DateTime? now}) {
    final rows = subjectBreakdown(StatSubject.category(category, side), side, p, now: now);
    final balance = rows.fold<int>(0, (a, r) => a + r.$2);
    final many = [for (final (cat, v) in rows) if (v > 0) FlowNode(FlowKind.category, v, category: cat, direct: cat == category)];
    final single = [
      if (balance > 0) FlowNode(FlowKind.category, balance, category: category),
      for (final (cat, v) in rows.reversed) if (v < 0) FlowNode(FlowKind.category, -v, category: cat, direct: cat == category),
    ];
    return side == OpType.expense ? CashFlow(single, many) : CashFlow(many, single);
  }

  /// The merged node [other] on its side and the categories it stands for on the other.
  CashFlow otherFlow(FlowNode other, OpType side, Period p, {DateTime? now}) {
    final many = [for (final (cat, amount) in other.merged) _categoryNode(cat, amount, side, p, now)];
    return side == OpType.expense ? CashFlow([other], many) : CashFlow(many, [other]);
  }

  /// Expenses of each period by category; beyond the [maxCategories] with the largest total
  /// they are merged.
  ExpenseColumns expenseColumns(List<Period> periods, {int maxCategories = 6, DateTime? now}) {
    final columns = [for (final p in periods) {for (final (cat, v) in byCategory(p, OpType.expense, now: now)) cat: v}];
    final totals = <int?, int>{};
    for (final c in columns) {
      c.forEach((cat, v) => totals[cat] = (totals[cat] ?? 0) + v);
    }
    final sorted = totals.keys.toList()..sort((a, b) => totals[b]!.compareTo(totals[a]!));
    final shown = sorted.take(maxCategories).toList();
    final rest = sorted.skip(maxCategories).toList();
    return ExpenseColumns(periods, shown, rest.isNotEmpty, [
      for (final c in columns)
        [
          for (final cat in shown) c[cat] ?? 0,
          if (rest.isNotEmpty) rest.fold(0, (a, cat) => a + (c[cat] ?? 0)),
        ],
    ]);
  }

  /// The years to compare, at most [max]: the latest ones, or those from [shownYear] on when it
  /// is older.
  List<int> reportYears(int shownYear, {int max = 6, DateTime? now}) {
    final firstDate = firstOperationDate(now: now);
    if (firstDate == null) return [shownYear];
    final fd = settings.firstDayOfMonth;
    var first = monthPeriod(firstDate, fd).start.year;
    var last = monthPeriod(now ?? today(), fd).start.year;
    if (last - first + 1 > max) {
      first = last - max + 1;
      if (shownYear < first) {
        first = shownYear;
        last = shownYear + max - 1;
      }
    }
    return [for (var y = first; y <= last; y++) y];
  }

  /// (category, amount, percent difference from the reference), largest amount first. The
  /// reference is the average of the 12 months ending with [p] or, when [p] is the year [year],
  /// the year before. Categories without a positive reference are left out.
  List<(int?, int, double)> expenseDeviations(Period p, {int? year, int max = 8, DateTime? now}) {
    final months = last12Months(p, settings.firstDayOfMonth);
    final out = <(int?, int, double)>[];
    for (final (cat, amount) in byCategory(p, OpType.expense, now: now)) {
      if (out.length == max) break;
      final s = StatSubject.category(cat, OpType.expense);
      final reference = year == null
          ? monthlyAverage(monthlyAmounts(s, OpType.expense, months, now: now), months, now: now)
          : previousYearAmount(s, OpType.expense, year, now: now);
      if (reference > 0) out.add((cat, amount, (amount - reference) / reference * 100));
    }
    return out;
  }
}
