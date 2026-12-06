# Reports Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Go from four tabs to three: Riepilogo shows a month or a year by category and tag, a new detail page shows one category or tag over time, Report shows the year's trend with its months.

**Architecture:** Pure statistics functions go in a new `lib/stats.dart` (extension on `Data`, unit-tested). `AppState` gets the Mese | Anno choice and year navigation. A new `lib/screens/stats_detail.dart` holds the detail page. `lib/screens/tabs.dart` gets the new `OverviewTab` (Riepilogo) and `ReportTab`; the old Riassunto, Report cards and full report go away.

**Tech Stack:** Flutter / Dart, gen-l10n (ARB files), flutter_test.

**Spec:** `docs/superpowers/specs/2026-12-06-reports-redesign-design.md`

## Global Constraints

- Code comments, identifiers, logs and docs in English. Comments short, no history ("was X, now Y").
- Every user-facing string in both `lib/l10n/app_en.arb` and `lib/l10n/app_it.arb` with the same key. Never edit `app_localizations*.dart` by hand: run `flutter gen-l10n` after changing ARB files and commit the generated files with them.
- In widgets use `context.l10n.key`; without a `BuildContext` use `appText.key`.
- Statistics use `Data.statOps` (nothing after today, transfers excluded when the setting says so).
- Toolchain in Git Bash, before any flutter command:
  ```sh
  export JAVA_HOME="$USERPROFILE/dev/jdk-17.0.21+9"
  export ANDROID_SDK="$LOCALAPPDATA/Android/Sdk"
  export PATH="$JAVA_HOME/bin:$USERPROFILE/dev/flutter/bin:$ANDROID_SDK/platform-tools:$ANDROID_SDK/emulator:$PATH"
  ```
- `flutter analyze` must report no new issues in touched code (7 pre-existing infos in `model.dart:643`, `tabs.dart` `if/else` one-liners, `widgets.dart:60` are known; the `tabs.dart` ones disappear with the removed code).
- **Git:** ask the user before every commit (project rule). Never add Claude as author or co-author: no `Co-Authored-By` line.
- Emulator only, never the physical phone: always pass the emulator serial (`adb -s emulator-5554`, `flutter run -d emulator-5554`).

---

## File structure

| File | Responsibility |
| --- | --- |
| `lib/stats.dart` (new) | `statYear`, `yearMonths`, `last12Months`, `StatSubject`, `DataStats` extension (subject totals, monthly amounts, average, accumulated net, breakdowns, tag totals). No Flutter imports. |
| `lib/state.dart` | `summaryByYear`, `shownYear`, `year`, `canShiftYearBack/Forward`, `shiftYear`, `setSummaryByYear`, `showInSummary`. |
| `lib/widgets.dart` | `LineChart` options (`slots`, `highlight`, `reference`); new `StatRow`; remove `CategoryBreakdown`, `HBars`, `SectionCard.onMore`. |
| `lib/screens/stats_detail.dart` (new) | `openStatsDetail`, `StatsDetailScreen`. |
| `lib/screens/tabs.dart` | `OperationsTab` (unchanged), `OverviewTab` (Riepilogo), `ReportTab` (new); old `ReviewTab`, `SummaryTab`, `ReportTab`, `FullReportScreen` and helpers removed. |
| `lib/screens/home.dart` | 3 tabs, app bar titles per tab, Report → Riepilogo jumps. |
| `lib/l10n/app_en.arb`, `app_it.arb` (+ generated) | New keys, unused keys removed. |
| `MECHANICS.md` | Tabs and reports description. |
| `test/stats_test.dart` (new) | Unit tests for `stats.dart` and the `AppState` year navigation. |
| `test/reports_test.dart` (new) | Widget tests for `LineChart` options, detail page, Riepilogo, Report. |

---

### Task 1: Statistics functions (`lib/stats.dart`)

**Files:**
- Create: `lib/stats.dart`
- Test: `test/stats_test.dart`

**Interfaces:**
- Consumes: `Data`, `Operation`, `OpType`, `Period`, `monthPeriod` from `lib/model.dart`.
- Produces:
  - `Period statYear(int year, int firstDay)`
  - `List<Period> yearMonths(int year, int firstDay, DateTime now)`
  - `List<Period> last12Months(Period last, int firstDay)`
  - `class StatSubject { final int? category; final String? tag; final OpType? type; const StatSubject.category(int? category, OpType type); const StatSubject.tag(String tag); bool get isTag; }`
  - `extension DataStats on Data` with:
    `bool matches(StatSubject s, Operation o)`,
    `List<Operation> subjectOps(StatSubject s, Period p, {DateTime? now})`,
    `(int, int) subjectTotals(StatSubject s, Period p, {DateTime? now})` → (income, expense),
    `List<int> monthlyAmounts(StatSubject s, OpType type, List<Period> months, {DateTime? now})`,
    `int monthlyAverage(List<int> amounts, List<Period> months, {DateTime? now})`,
    `List<int> accumulatedNet(List<Period> months, {DateTime? now})`,
    `List<(int?, int)> subjectBreakdown(StatSubject s, OpType type, Period p, {DateTime? now})`,
    `List<(String, int, int)> tagTotals(Period p, {DateTime? now})` → (tag, income, expense).

- [ ] **Step 1: Write the failing tests**

Create `test/stats_test.dart`:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nummi/l10n/l10n.dart';
import 'package:nummi/model.dart';
import 'package:nummi/stats.dart';

void main() {
  setUpAll(() => appText = lookupAppLocalizations(const Locale('it')));

  group('periods', () {
    test('statYear is the calendar year with first day 1', () {
      final p = statYear(2026, 1);
      expect(p.start, DateTime(2026, 1, 1));
      expect(p.end, DateTime(2026, 12, 31));
    });

    test('statYear covers the twelve month periods with another first day', () {
      final p = statYear(2026, 15);
      expect(p.start, DateTime(2026, 1, 15));
      expect(p.end, DateTime(2027, 1, 14));
    });

    test('yearMonths stops at the month containing now', () {
      final m = yearMonths(2026, 1, DateTime(2026, 4, 10));
      expect(m.length, 4);
      expect(m.first.start, DateTime(2026, 1, 1));
      expect(m.last.start, DateTime(2026, 4, 1));
      expect(yearMonths(2025, 1, DateTime(2026, 4, 10)).length, 12);
    });

    test('last12Months crosses the year boundary, oldest first', () {
      final m = last12Months(monthPeriod(DateTime(2026, 2, 10), 1), 1);
      expect(m.length, 12);
      expect(m.first.start, DateTime(2025, 3, 1));
      expect(m.last.start, DateTime(2026, 2, 1));
    });
  });

  group('subject statistics', () {
    late Data d;
    late int main, sub, other;
    final now = DateTime(2026, 6, 15);
    final year = statYear(2026, 1);

    setUp(() {
      d = Data.withDefaults();
      d.settings.firstDayOfMonth = 1;
      final acc = d.accounts[0].id;
      main = d.children(null).first.id;
      sub = d.children(main).first.id;
      other = d.children(null)[1].id;
      void add(OpType t, int cents, int? cat, DateTime date, [List<String> tags = const []]) =>
          d.operations.add(Operation(id: d.newId(), type: t, amountCents: cents, category: cat, tags: [...tags], date: date, account: acc));
      add(OpType.expense, 1000, main, DateTime(2026, 3, 5), ['trip']);
      add(OpType.expense, 500, sub, DateTime(2026, 3, 20));
      add(OpType.expense, 200, sub, DateTime(2026, 5, 2), ['trip']);
      add(OpType.expense, 400, other, DateTime(2026, 5, 3), ['trip']);
      add(OpType.income, 3000, other, DateTime(2026, 4, 1), ['trip']);
      add(OpType.expense, 50, null, DateTime(2026, 4, 9));
      add(OpType.expense, 900, main, DateTime(2026, 7, 1)); // after now: never counted
    });

    test('a main category includes its subcategories, a subcategory only itself', () {
      expect(d.subjectTotals(StatSubject.category(main, OpType.expense), year, now: now), (0, 1700));
      expect(d.subjectTotals(StatSubject.category(sub, OpType.expense), year, now: now), (0, 700));
      expect(d.subjectTotals(StatSubject.category(other, OpType.income), year, now: now), (3000, 0));
      expect(d.subjectTotals(StatSubject.category(null, OpType.expense), year, now: now), (0, 50));
    });

    test('a tag counts both types', () {
      expect(d.subjectTotals(const StatSubject.tag('trip'), year, now: now), (3000, 1600));
    });

    test('operations of a subject, newest first', () {
      final ops = d.subjectOps(StatSubject.category(main, OpType.expense), year, now: now);
      expect([for (final o in ops) o.date], [DateTime(2026, 5, 2), DateTime(2026, 3, 20), DateTime(2026, 3, 5)]);
    });

    test('monthly amounts and the average from the first operation on', () {
      final months = yearMonths(2026, 1, now);
      final amounts = d.monthlyAmounts(StatSubject.category(main, OpType.expense), OpType.expense, months, now: now);
      expect(amounts, [0, 0, 1500, 0, 200, 0]);
      // January and February are before the first operation (5 March): 1700 / 4
      expect(d.monthlyAverage(amounts, months, now: now), 425);
    });

    test('accumulated net month after month', () {
      expect(d.accumulatedNet(yearMonths(2026, 1, now), now: now), [0, 0, -1500, 1450, 850, 850]);
    });

    test('breakdown of a main category by exact category', () {
      expect(d.subjectBreakdown(StatSubject.category(main, OpType.expense), OpType.expense, year, now: now), [(main, 1000), (sub, 700)]);
    });

    test('breakdown of a tag by main category, per type', () {
      const trip = StatSubject.tag('trip');
      expect(d.subjectBreakdown(trip, OpType.expense, year, now: now), [(main, 1200), (other, 400)]);
      expect(d.subjectBreakdown(trip, OpType.income, year, now: now), [(other, 3000)]);
    });

    test('tag totals, largest first', () {
      expect(d.tagTotals(year, now: now), [('trip', 3000, 1600)]);
    });
  });
}
```

Accumulated net check: March −1500, April +3000 −50 → 1450, May −600 → 850, June 0 → 850.

- [ ] **Step 2: Run the tests to verify they fail**

Run: `flutter test test/stats_test.dart`
Expected: FAIL, compilation error `Target of URI doesn't exist: 'package:nummi/stats.dart'`.

- [ ] **Step 3: Write the implementation**

Create `lib/stats.dart`:

```dart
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
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `flutter test test/stats_test.dart`
Expected: all tests PASS.

Run: `flutter analyze lib/stats.dart test/stats_test.dart`
Expected: `No issues found!`

- [ ] **Step 5: Commit (ask the user first)**

```bash
git add lib/stats.dart test/stats_test.dart
git commit -m "Statistics for categories, tags and years"
```

---

### Task 2: Mese | Anno state and year navigation (`AppState`)

**Files:**
- Modify: `lib/state.dart` (the block starting at `/// The month shown by the Operations / Overview / Reports tabs.`, around lines 66–89)
- Test: `test/stats_test.dart` (new group)

**Interfaces:**
- Consumes: `statYear` (Task 1), `monthPeriod`, `today`, `dateOnly`, `Period.hasNextUpTo`, `Period.hasPreviousFrom`.
- Produces on `AppState`:
  `bool summaryByYear` (default false),
  `int get shownYear`,
  `Period get year`,
  `bool get canShiftYearForward`, `bool get canShiftYearBack`,
  `void shiftYear(int delta)`,
  `void setSummaryByYear(bool byYear)`,
  `void showInSummary(DateTime day, {required bool byYear})`.

- [ ] **Step 1: Write the failing tests**

Add to `test/stats_test.dart` the import `import 'package:nummi/state.dart';` and, inside `main()`, this group:

```dart
  group('Riepilogo year navigation', () {
    test('shiftYear keeps the month and stops at the first operation and at today', () {
      final s = AppState()..data = Data.withDefaults();
      final d = s.data;
      d.settings.firstDayOfMonth = 1;
      final t = today();
      d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 100, date: DateTime(t.year - 1, 2, 10), account: d.accounts[0].id));
      s.showMonth(DateTime(t.year, 1, 1));
      expect(s.shownYear, t.year);
      expect(s.year.start, DateTime(t.year, 1, 1));
      expect(s.canShiftYearForward, isFalse);
      expect(s.canShiftYearBack, isTrue);
      s.shiftYear(-1);
      expect(s.shownYear, t.year - 1);
      expect(s.month.start, DateTime(t.year - 1, 1, 1));
      expect(s.canShiftYearBack, isFalse);
      s.shiftYear(-1);
      expect(s.shownYear, t.year - 1);
      s.shiftYear(1);
      expect(s.shownYear, t.year);
    });

    test('showInSummary picks month or year and never goes past today', () {
      final s = AppState()..data = Data.withDefaults();
      s.data.settings.firstDayOfMonth = 1;
      s.showInSummary(DateTime(2020, 3, 1), byYear: false);
      expect(s.summaryByYear, isFalse);
      expect(s.month.start, DateTime(2020, 3, 1));
      s.showInSummary(today().add(const Duration(days: 40)), byYear: true);
      expect(s.summaryByYear, isTrue);
      expect(s.cursor, today());
      s.setSummaryByYear(false);
      expect(s.summaryByYear, isFalse);
    });
  });
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `flutter test test/stats_test.dart`
Expected: FAIL, compilation errors such as `The getter 'shownYear' isn't defined for the type 'AppState'`.

- [ ] **Step 3: Write the implementation**

In `lib/state.dart` add `import 'stats.dart';` with the other local imports. Replace the comment line `/// The month shown by the Operations / Overview / Reports tabs.` with `/// The month shown by the Operations and Overview tabs (and the year around it).` and add, right after `showMonth`:

```dart
  /// Riepilogo shows the year of [month] instead of the month.
  bool summaryByYear = false;

  int get shownYear => month.start.year;
  Period get year => statYear(shownYear, data.settings.firstDayOfMonth);
  bool get canShiftYearForward => year.hasNextUpTo(today());
  bool get canShiftYearBack => year.hasPreviousFrom(data.firstOperationDate());

  /// Moves [cursor] by [delta] years, keeping the month (never past today).
  void shiftYear(int delta) {
    if (delta > 0 && !canShiftYearForward) return;
    if (delta < 0 && !canShiftYearBack) return;
    // day capped at 28 so the date stays in the same month period
    final c = DateTime(cursor.year + delta, cursor.month, cursor.day > 28 ? 28 : cursor.day);
    final now = today();
    cursor = c.isAfter(now) ? now : c;
    notifyListeners();
  }

  void setSummaryByYear(bool byYear) {
    summaryByYear = byYear;
    notifyListeners();
  }

  /// From Report: shows the month containing [day], or its year with [byYear].
  void showInSummary(DateTime day, {required bool byYear}) {
    final now = today();
    cursor = day.isAfter(now) ? now : dateOnly(day);
    summaryByYear = byYear;
    notifyListeners();
  }
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `flutter test test/stats_test.dart`
Expected: all tests PASS.

- [ ] **Step 5: Commit (ask the user first)**

```bash
git add lib/state.dart test/stats_test.dart
git commit -m "Riepilogo month or year: state and year navigation"
```

---

### Task 3: `LineChart` options (slots, highlight, reference)

**Files:**
- Modify: `lib/widgets.dart` (`LineChart` and `_LinePainter`, around lines 213–289)
- Test: `test/reports_test.dart` (new)

**Interfaces:**
- Produces: `LineChart({required List<(Color, List<int>)> series, required List<String> xLabels, double height = 180, required String currency, int? slots, int? highlight, int? reference})`.
  - `slots`: number of x positions (at least the longest series); a partial year keeps room on the right.
  - `highlight`: index drawn with a dot on every series that has it.
  - `reference`: value drawn as a dashed line; the fill under each line goes to it.

- [ ] **Step 1: Write the failing test**

Create `test/reports_test.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nummi/l10n/l10n.dart';
import 'package:nummi/widgets.dart';

void main() {
  setUpAll(() => appText = lookupAppLocalizations(const Locale('it')));

  Widget app(Widget home) => MaterialApp(
        locale: const Locale('it'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: home,
      );

  testWidgets('line chart with slots, highlight and a reference below zero', (tester) async {
    await tester.pumpWidget(app(const Scaffold(
      body: LineChart(
        series: [(Colors.green, [100, -300, 250])],
        xLabels: ['G', 'F', 'M', 'A', 'M', 'G', 'L', 'A', 'S', 'O', 'N', 'D'],
        slots: 12,
        highlight: 2,
        reference: 0,
        currency: '€',
      ),
    )));
    expect(tester.takeException(), isNull);
    expect(find.byType(LineChart), findsOneWidget);
  });
}
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/reports_test.dart`
Expected: FAIL, `No named parameter with the name 'slots'`.

- [ ] **Step 3: Write the implementation**

In `lib/widgets.dart` replace the `LineChart` class and the start of `_LinePainter` (fields, constructor) and its `paint` method with:

```dart
/// Simple multi-series line chart (one value per x step).
class LineChart extends StatelessWidget {
  final List<(Color, List<int>)> series;
  final List<String> xLabels;
  final double height;
  final String currency;
  /// Number of x positions, at least the longest series: a year still in progress keeps
  /// room on the right instead of being stretched.
  final int? slots;
  /// Index drawn with a dot, e.g. the month being looked at.
  final int? highlight;
  /// Value drawn as a dashed line (an average, zero); the fill under each line goes to it.
  final int? reference;
  const LineChart({super.key, required this.series, required this.xLabels, this.height = 180, required this.currency, this.slots, this.highlight, this.reference});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: height,
      child: CustomPaint(
        size: Size.infinite,
        painter: _LinePainter(series, xLabels, cs.outlineVariant, cs.onSurfaceVariant, currency, slots, highlight, reference, cs.surface),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  final List<(Color, List<int>)> series;
  final List<String> labels;
  final Color grid;
  final Color text;
  final String currency;
  final int? slots;
  final int? highlight;
  final int? reference;
  final Color surface;
  _LinePainter(this.series, this.labels, this.grid, this.text, this.currency, this.slots, this.highlight, this.reference, this.surface);

  TextPainter _tp(String s, double size) =>
      TextPainter(text: TextSpan(text: s, style: TextStyle(color: text, fontSize: size)), textDirection: TextDirection.ltr)..layout();

  @override
  void paint(Canvas c, Size s) {
    var maxV = 1, minV = 0;
    for (final (_, v) in series) {
      for (final x in v) {
        maxV = math.max(maxV, x);
        minV = math.min(minV, x);
      }
    }
    if (reference != null) {
      maxV = math.max(maxV, reference!);
      minV = math.min(minV, reference!);
    }
    final top = _tp(fmtMoneyShort(maxV, currency), 10);
    final left = top.width + 6;
    final plot = Rect.fromLTRB(left, 6, s.width - 4, s.height - 18);
    final gp = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = plot.top + plot.height * i / 3;
      c.drawLine(Offset(plot.left, y), Offset(plot.right, y), gp);
      final v = maxV - (maxV - minV) * i / 3;
      final tp = _tp(fmtMoneyShort(v.round(), currency), 10);
      tp.paint(c, Offset(left - tp.width - 4, y - tp.height / 2));
    }
    var n = slots ?? 0;
    for (final (_, v) in series) {
      n = math.max(n, v.length);
    }
    if (n == 0) return;
    double x(int i) => n == 1 ? plot.center.dx : plot.left + plot.width * i / (n - 1);
    double y(int v) => plot.bottom - plot.height * (v - minV) / (maxV - minV);
    final base = reference == null ? plot.bottom : y(reference!);
    if (reference != null) {
      final rp = Paint()
        ..color = text.withValues(alpha: 0.6)
        ..strokeWidth = 1.2;
      for (var dx = plot.left; dx < plot.right; dx += 8) {
        c.drawLine(Offset(dx, base), Offset(math.min(dx + 4, plot.right), base), rp);
      }
    }
    for (final (col, values) in series) {
      if (values.isEmpty) continue;
      final path = Path();
      for (var i = 0; i < values.length; i++) {
        i == 0 ? path.moveTo(x(i), y(values[i])) : path.lineTo(x(i), y(values[i]));
      }
      c.drawPath(path, Paint()
        ..color = col
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round);
      final fill = Path.from(path)
        ..lineTo(x(values.length - 1), base)
        ..lineTo(x(0), base)
        ..close();
      c.drawPath(fill, Paint()..color = col.withValues(alpha: 0.08));
      final h = highlight;
      if (h != null && h >= 0 && h < values.length) {
        final o = Offset(x(h), y(values[h]));
        c.drawCircle(o, 5.5, Paint()..color = surface);
        c.drawCircle(o, 4, Paint()..color = col);
      }
    }
    final step = math.max(1, (n / 7).ceil());
    for (var i = 0; i < labels.length && i < n; i += step) {
      final tp = _tp(labels[i], 10.5);
      tp.paint(c, Offset((x(i) - tp.width / 2).clamp(0, s.width - tp.width), s.height - 14));
    }
  }
```

(Keep the existing `shouldRepaint` override below it.)

- [ ] **Step 4: Run the tests to verify they pass**

Run: `flutter test test/reports_test.dart && flutter test`
Expected: PASS (the old Report tab still compiles: the new parameters are optional).

- [ ] **Step 5: Commit (ask the user first)**

```bash
git add lib/widgets.dart test/reports_test.dart
git commit -m "Line chart: slots, highlighted point, reference line"
```

---

### Task 4: Texts, `StatRow` and the detail page

**Files:**
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_it.arb` (+ regenerate `lib/l10n/app_localizations*.dart`)
- Modify: `lib/widgets.dart` (add `StatRow` after `DonutChart`)
- Create: `lib/screens/stats_detail.dart`
- Test: `test/reports_test.dart`

**Interfaces:**
- Consumes: everything from Tasks 1–3; `categoryAvatar`, `groupedOps`, `PeriodBar`, `EmptyState`, `amountColor`, `signedMoney` (`lib/widgets.dart`); `openOperation(BuildContext, AppState, Operation)` (`lib/screens/forms.dart`); `fmtMoney`, `fmtPercent`, `monthTitle`, `monthsShort` (`lib/format.dart`).
- Produces:
  - ARB keys `tags`, `yearGain`, `yearLoss`, `savingsTrendCaption`, `monthlyAverage`, `vsAverage`, `shareOfTotal`, `subcategories`, `byCategory`, `trendLast12`, `trendByMonth`.
  - `StatRow({required Widget leading, required String name, required Color color, required int amount, required int total, required String currency, VoidCallback? onTap})`.
  - `Future<void> openStatsDetail(BuildContext context, AppState state, StatSubject subject)`.
  - `StatsDetailScreen({required AppState state, required StatSubject subject})`.

- [ ] **Step 1: Add the texts**

Run this from the project root (the ARB files round-trip exactly through Python's `json`, checked):

```sh
python - <<'EOF'
import json
new = {
    'tags': ('Tags', 'Etichette'),
    'yearGain': ('In profit', 'In guadagno'),
    'yearLoss': ('At a loss', 'In perdita'),
    'savingsTrendCaption': ('Income minus expenses since the start of the year: above zero you are saving.',
                            "Entrate meno uscite dall'inizio dell'anno: sopra lo zero stai risparmiando."),
    'monthlyAverage': ('Monthly average', 'Media al mese'),
    'vsAverage': ('Compared with the average', 'Rispetto alla media'),
    'shareOfTotal': ('Share of total', 'Sul totale'),
    'subcategories': ('Subcategories', 'Sottocategorie'),
    'byCategory': ('By category', 'Per categoria'),
    'trendLast12': ('Last 12 months', 'Ultimi 12 mesi'),
    'trendByMonth': ('Month by month', 'Mese per mese'),
}
for i, lang in enumerate(['en', 'it']):
    p = f'lib/l10n/app_{lang}.arb'
    src = json.load(open(p, encoding='utf-8'))
    out = {}
    for k, v in src.items():
        out[k] = v
        if k == 'tabReports':
            for nk, texts in new.items():
                assert nk not in src, nk
                out[nk] = texts[i]
    open(p, 'w', encoding='utf-8').write(json.dumps(out, ensure_ascii=False, indent=2) + '\n')
EOF
flutter gen-l10n
```

Expected: no assertion error; `git diff --stat lib/l10n` shows only additions.

- [ ] **Step 2: Write the failing test**

Add to `test/reports_test.dart` these imports:

```dart
import 'package:nummi/model.dart';
import 'package:nummi/screens/stats_detail.dart';
import 'package:nummi/state.dart';
import 'package:nummi/stats.dart';
```

and this test inside `main()`:

```dart
  testWidgets('detail page of a main category: total, subcategories, operations', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final s = AppState()..data = Data.withDefaults();
    final d = s.data;
    d.settings.firstDayOfMonth = 1;
    final y = today().year - 1;
    final main = d.children(null).first;
    final sub = d.children(main.id).first;
    final acc = d.accounts[0].id;
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 1000, category: sub.id, title: 'Uno', date: DateTime(y, 3, 5), account: acc));
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 500, category: sub.id, title: 'Due', date: DateTime(y, 3, 6), account: acc));
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 300, category: main.id, title: 'Tre', date: DateTime(y, 3, 7), account: acc));
    s.showMonth(DateTime(y, 3, 10));

    await tester.pumpWidget(app(StatsDetailScreen(state: s, subject: StatSubject.category(main.id, OpType.expense))));
    expect(find.text('18,00 €'), findsWidgets); // the month's total
    expect(find.text('Sottocategorie'), findsOneWidget);
    expect(find.text(sub.name), findsWidgets);
    expect(find.text('15,00 €'), findsOneWidget); // the subcategory's row
    expect(find.text('Uno'), findsOneWidget);
    expect(find.text('Tre'), findsOneWidget);
  });
```

- [ ] **Step 3: Run the test to verify it fails**

Run: `flutter test test/reports_test.dart`
Expected: FAIL, `Target of URI doesn't exist: 'package:nummi/screens/stats_detail.dart'`.

- [ ] **Step 4: Add `StatRow` to `lib/widgets.dart`**

Right after the `_DonutPainter` class:

```dart
/// A row of a breakdown: avatar, name, bar with its percentage, amount, chevron when tappable.
class StatRow extends StatelessWidget {
  final Widget leading;
  final String name;
  final Color color;
  final int amount;
  /// The bar and the percentage are [amount] / [total].
  final int total;
  final String currency;
  final VoidCallback? onTap;
  const StatRow({super.key, required this.leading, required this.name, required this.color, required this.amount, required this.total, required this.currency, this.onTap});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final share = total == 0 ? 0.0 : amount / total;
    return ListTile(
      onTap: onTap,
      leading: leading,
      title: Text(name, overflow: TextOverflow.ellipsis),
      subtitle: Row(children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: share, minHeight: 5, color: color, backgroundColor: cs.surfaceContainerHighest),
          ),
        ),
        SizedBox(width: 44, child: Text(fmtPercent(share * 100), textAlign: TextAlign.end, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant))),
      ]),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(fmtMoney(amount, currency), style: const TextStyle(fontWeight: FontWeight.w600)),
        if (onTap != null) Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
      ]),
    );
  }
}
```

- [ ] **Step 5: Create `lib/screens/stats_detail.dart`**

```dart
import 'package:flutter/material.dart';

import '../format.dart';
import '../l10n/l10n.dart';
import '../model.dart';
import '../state.dart';
import '../stats.dart';
import '../theme.dart';
import '../widgets.dart';
import 'forms.dart';

/// Opens the detail page of [subject]; it follows the shared month / year while open.
Future<void> openStatsDetail(BuildContext context, AppState state, StatSubject subject) => Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => ListenableBuilder(listenable: state, builder: (_, _) => StatsDetailScreen(state: state, subject: subject)),
    ));

/// A category or a tag in the period shown by Riepilogo (month or year): total, trend,
/// breakdown and operations. The arrows move that shared period.
class StatsDetailScreen extends StatelessWidget {
  final AppState state;
  final StatSubject subject;
  const StatsDetailScreen({super.key, required this.state, required this.subject});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = state;
    final d = s.data;
    final cs = Theme.of(context).colorScheme;
    final cur = d.settings.currency;
    final fd = d.settings.firstDayOfMonth;
    final byYear = s.summaryByYear;
    final p = byYear ? s.year : s.month;
    final months = byYear ? yearMonths(s.shownYear, fd, today()) : last12Months(p, fd);
    final labels = byYear ? monthsShort : [for (final m in months) monthsShort[m.start.month - 1]];
    final types = subject.isTag ? const [OpType.expense, OpType.income] : [subject.type!];
    final amounts = {for (final t in types) t: d.monthlyAmounts(subject, t, months)};
    final lines = [for (final t in types) if (!subject.isTag || amounts[t]!.any((v) => v > 0)) t];
    final (inc, exp) = d.subjectTotals(subject, p);
    final ops = d.subjectOps(subject, p);
    const bold = TextStyle(fontWeight: FontWeight.w600);
    const titleStyle = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);

    Widget kv(String k, Widget v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: [Expanded(child: Text(k, style: TextStyle(color: cs.onSurfaceVariant))), v]),
        );

    // Header: a category shows its total, share and averages; a tag its amounts and net.
    final header = <Widget>[];
    int? average;
    if (!subject.isTag) {
      final t = subject.type!;
      final total = t == OpType.income ? inc : exp;
      final (ti, te) = d.totals(p);
      final typeTotal = t == OpType.income ? ti : te;
      final avg = d.monthlyAverage(amounts[t]!, months);
      average = avg;
      header.addAll([
        Row(children: [
          categoryAvatar(d, subject.category, size: 40),
          const SizedBox(width: 12),
          Expanded(child: Text(fmtMoney(total, cur), style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: amountColor(t)))),
        ]),
        const SizedBox(height: 8),
        if (typeTotal > 0) kv(l.shareOfTotal, Text(fmtPercent(total / typeTotal * 100), style: bold)),
        kv(l.monthlyAverage, Text(fmtMoney(avg, cur), style: bold)),
        if (!byYear && avg > 0)
          kv(l.vsAverage, () {
            final diff = (total - avg) / avg * 100;
            final good = t == OpType.expense ? diff <= 0 : diff >= 0;
            return Text('${diff > 0 ? '+' : ''}${fmtPercent(diff)}', style: bold.copyWith(color: good ? incomeColor : expenseColor));
          }()),
      ]);
    } else {
      final net = inc - exp;
      header.addAll([
        if (exp > 0) kv(l.expenses, Text(fmtMoney(exp, cur), style: bold.copyWith(color: expenseColor))),
        if (inc > 0) kv(l.incomes, Text(fmtMoney(inc, cur), style: bold.copyWith(color: incomeColor))),
        kv(l.balance, Text(signedMoney(net, cur), style: bold.copyWith(color: net > 0 ? incomeColor : (net < 0 ? expenseColor : cs.onSurface)))),
      ]);
    }

    Widget breakdown(OpType t, String title) {
      final rows = d.subjectBreakdown(subject, t, p);
      final total = rows.fold<int>(0, (a, e) => a + e.$2);
      return Card(
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 4), child: Text(title, style: titleStyle)),
          for (final (cat, amount) in rows)
            StatRow(
              leading: categoryAvatar(d, cat, size: 38),
              name: d.categoryName(cat),
              color: Color(d.categoryColor(cat)),
              amount: amount,
              total: total,
              currency: cur,
              // the main category's own row has nothing more to show
              onTap: !subject.isTag && cat == subject.category ? null : () => openStatsDetail(context, s, StatSubject.category(cat, t)),
            ),
          const SizedBox(height: 6),
        ]),
      );
    }

    final breakdowns = <Widget>[];
    final c = d.category(subject.category);
    if (!subject.isTag && c != null && c.parent == null) {
      if (d.subjectBreakdown(subject, subject.type!, p).any((r) => r.$1 != subject.category)) {
        breakdowns.add(breakdown(subject.type!, l.subcategories));
      }
    } else if (subject.isTag) {
      for (final t in types) {
        if ((t == OpType.expense ? exp : inc) == 0) continue;
        final title = exp > 0 && inc > 0 ? '${l.byCategory} · ${t == OpType.expense ? l.expenses : l.incomes}' : l.byCategory;
        breakdowns.add(breakdown(t, title));
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(subject.isTag ? '#${subject.tag}' : d.categoryName(subject.category)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: PeriodBar(
            title: byYear ? '${s.shownYear}' : monthTitle(p.start, p.end),
            color: Colors.white,
            onPrev: (byYear ? s.canShiftYearBack : s.canShiftBack) ? () => byYear ? s.shiftYear(-1) : s.shiftMonth(-1) : null,
            onNext: (byYear ? s.canShiftYearForward : s.canShiftForward) ? () => byYear ? s.shiftYear(1) : s.shiftMonth(1) : null,
          ),
        ),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 32), children: [
        Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: header))),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(byYear ? l.trendByMonth : l.trendLast12, style: titleStyle),
              const SizedBox(height: 10),
              LineChart(
                series: [
                  for (final t in lines) (subject.isTag ? amountColor(t) : Color(d.categoryColor(subject.category)), amounts[t]!),
                ],
                xLabels: labels,
                slots: 12,
                highlight: byYear ? null : months.length - 1,
                reference: !byYear && average != null && average > 0 ? average : null,
                currency: cur,
              ),
            ]),
          ),
        ),
        for (final b in breakdowns) ...[const SizedBox(height: 12), b],
        const SizedBox(height: 12),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 4), child: Text('${l.tabOperations} (${ops.length})', style: titleStyle)),
            if (ops.isEmpty) const EmptyState() else ...groupedOps(context, d, ops, onTap: (o) => openOperation(context, s, o)),
          ]),
        ),
      ]),
    );
  }
}
```

- [ ] **Step 6: Run the tests to verify they pass**

Run: `flutter test test/reports_test.dart && flutter analyze lib/screens/stats_detail.dart lib/widgets.dart`
Expected: PASS; analyze `No issues found!` (the known `widgets.dart:60` info may still be listed).

- [ ] **Step 7: Commit (ask the user first)**

```bash
git add lib/l10n lib/widgets.dart lib/screens/stats_detail.dart test/reports_test.dart
git commit -m "Detail page for a category or a tag"
```

---

### Task 5: Riepilogo by month or year, with tags (`OverviewTab`)

**Files:**
- Modify: `lib/screens/tabs.dart` (replace `ReviewTab`, lines ~50–117; keep `_figure`)
- Modify: `lib/screens/home.dart` (body `1 =>` and the app bar title for tab 1 in year mode)
- Test: `test/reports_test.dart`

**Interfaces:**
- Consumes: `StatRow`, `openStatsDetail`, `StatSubject`, `DataStats.tagTotals`, `AppState.summaryByYear/year/setSummaryByYear/shownYear/shiftYear/canShiftYear*`.
- Produces: `OverviewTab({required AppState state})` (replaces `ReviewTab`).

- [ ] **Step 1: Write the failing test**

Add to `test/reports_test.dart` the import `import 'package:nummi/screens/tabs.dart';` and:

```dart
  testWidgets('Riepilogo: month or year, percentages, tags, tap opens the detail', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final s = AppState()..data = Data.withDefaults();
    final d = s.data;
    d.settings.firstDayOfMonth = 1;
    final y = today().year - 1;
    final food = d.children(null).first;
    final home = d.children(null)[1];
    final acc = d.accounts[0].id;
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 1000, category: food.id, tags: ['vacanze'], date: DateTime(y, 3, 5), account: acc));
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 3000, category: home.id, date: DateTime(y, 6, 5), account: acc));
    s.showMonth(DateTime(y, 3, 10));

    await tester.pumpWidget(app(Scaffold(body: ListenableBuilder(listenable: s, builder: (_, _) => OverviewTab(state: s)))));
    expect(find.text('100%'), findsOneWidget); // March: one category
    expect(find.text('#vacanze'), findsOneWidget);

    await tester.tap(find.text('Anno'));
    await tester.pump();
    expect(s.summaryByYear, isTrue);
    expect(find.text('40,00 €'), findsWidgets); // the year's expenses
    expect(find.text('75%'), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);

    await tester.tap(find.text(home.name));
    await tester.pumpAndSettle();
    expect(find.byType(StatsDetailScreen), findsOneWidget);
  });
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/reports_test.dart`
Expected: FAIL, `The method 'OverviewTab' isn't defined`.

- [ ] **Step 3: Replace `ReviewTab` in `lib/screens/tabs.dart`**

Add the imports `import '../stats.dart';` and `import 'stats_detail.dart';`. Replace the whole `ReviewTab` class (from its doc comment `/// Overview tab: the month by category ...` to its closing brace) with:

```dart
/// Riepilogo: where the money went in the month or the year, by category and by tag.
/// A row opens its detail page.
class OverviewTab extends StatelessWidget {
  final AppState state;
  const OverviewTab({super.key, required this.state});
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final s = state;
    final d = s.data;
    final p = s.summaryByYear ? s.year : s.month;
    final cur = d.settings.currency;
    final cs = Theme.of(context).colorScheme;
    final (inc, exp) = d.totals(p);
    const titleStyle = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);

    Widget section(OpType type, String title) {
      final rows = d.byCategory(p, type);
      final total = rows.fold<int>(0, (a, e) => a + e.$2);
      return Card(
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Row(children: [
              Icon(type == OpType.expense ? Icons.arrow_downward : Icons.arrow_upward, color: amountColor(type), size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: titleStyle)),
              Text(fmtMoney(total, cur), style: TextStyle(fontWeight: FontWeight.w700, color: amountColor(type))),
            ]),
          ),
          if (rows.isEmpty) Padding(padding: const EdgeInsets.all(16), child: Text(l.noData, style: TextStyle(color: cs.onSurfaceVariant))),
          for (final (cat, amount) in rows)
            StatRow(
              leading: categoryAvatar(d, cat, size: 38),
              name: d.categoryName(cat),
              color: Color(d.categoryColor(cat)),
              amount: amount,
              total: total,
              currency: cur,
              onTap: () => openStatsDetail(context, s, StatSubject.category(cat, type)),
            ),
          const SizedBox(height: 6),
        ]),
      );
    }

    final tags = d.tagTotals(p);
    Widget tagRow(String tag, int tInc, int tExp) => ListTile(
          onTap: () => openStatsDetail(context, s, StatSubject.tag(tag)),
          title: Align(
            alignment: Alignment.centerLeft,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(color: accentOf(context).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
              child: Text('#$tag', style: TextStyle(color: accentOf(context), fontWeight: FontWeight.w600)),
            ),
          ),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
              if (tExp > 0) Text('↓ ${fmtMoney(tExp, cur)}', style: const TextStyle(color: expenseColor, fontWeight: FontWeight.w600)),
              if (tInc > 0) Text('↑ ${fmtMoney(tInc, cur)}', style: const TextStyle(color: incomeColor, fontWeight: FontWeight.w600)),
            ]),
            Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
          ]),
        );

    return ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 96), children: [
      SegmentedButton<bool>(
        segments: [ButtonSegment(value: false, label: Text(l.month)), ButtonSegment(value: true, label: Text(l.year))],
        selected: {s.summaryByYear},
        onSelectionChanged: (v) => s.setSummaryByYear(v.first),
      ),
      const SizedBox(height: 12),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            _figure(Icons.arrow_upward, l.incomes, fmtMoney(inc, cur), incomeColor),
            _figure(Icons.arrow_downward, l.expenses, fmtMoney(exp, cur), expenseColor),
            _figure(
              Icons.functions,
              l.balance,
              signedMoney(inc - exp, cur),
              inc > exp ? incomeColor : (inc < exp ? expenseColor : accentOf(context)),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      section(OpType.expense, l.expenses),
      const SizedBox(height: 12),
      section(OpType.income, l.incomes),
      if (tags.isNotEmpty) ...[
        const SizedBox(height: 12),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 4), child: Text(l.tags, style: titleStyle)),
            for (final (tag, tInc, tExp) in tags) tagRow(tag, tInc, tExp),
            const SizedBox(height: 6),
          ]),
        ),
      ],
    ]);
  }
}
```

- [ ] **Step 4: Wire it in `lib/screens/home.dart`**

Change the body entry `1 => ReviewTab(state: s),` to `1 => OverviewTab(state: s),`.

Replace the `final title = tab == 2 ? PeriodBar(...) : PeriodBar(...);` expression with:

```dart
    final PeriodBar title;
    if (tab == 2) {
      title = PeriodBar(
        title: '$year',
        color: Colors.white,
        onPrev: year > firstYear ? () => setState(() => year--) : null,
        onNext: year < today().year ? () => setState(() => year++) : null,
      );
    } else if (tab == 1 && s.summaryByYear) {
      title = PeriodBar(
        title: '${s.shownYear}',
        color: Colors.white,
        onPrev: s.canShiftYearBack ? () => s.shiftYear(-1) : null,
        onNext: s.canShiftYearForward ? () => s.shiftYear(1) : null,
      );
    } else {
      title = PeriodBar(
        title: monthTitle(month.start, month.end),
        color: Colors.white,
        onPrev: s.canShiftBack ? () => s.shiftMonth(-1) : null,
        onNext: s.canShiftForward ? () => s.shiftMonth(1) : null,
        titleTooltip: l.chooseMonth,
        onTitleTap: () async {
          final m = await pickMonth(context, shown: s.cursor, first: d.firstOperationDate(), firstDayOfMonth: d.settings.firstDayOfMonth);
          if (m != null) s.showMonth(m);
        },
      );
    }
```

(`year`, `firstYear` and tab 2 are replaced in Task 6.)

- [ ] **Step 5: Run the tests**

Run: `flutter test && flutter analyze`
Expected: all tests PASS; analyze shows only the known pre-existing infos.

- [ ] **Step 6: Commit (ask the user first)**

```bash
git add lib/screens/tabs.dart lib/screens/home.dart test/reports_test.dart
git commit -m "Riepilogo by month or year, with percentages and tags"
```

---

### Task 6: New Report tab, three tabs, old reports removed

**Files:**
- Modify: `lib/screens/tabs.dart` (remove `SummaryTab`, `ReportKind`, `ReportKindX`, `dailySeries`, `dailyBalance`, old `ReportTab`, `RangeKind`, `FullReportScreen`; add the new `ReportTab`)
- Modify: `lib/screens/home.dart`
- Modify: `lib/widgets.dart` (remove `CategoryBreakdown`, `HBars`, `SectionCard.onMore`)
- Modify: `lib/l10n/app_en.arb`, `lib/l10n/app_it.arb` (+ regenerate)
- Test: `test/reports_test.dart`

**Interfaces:**
- Consumes: `statYear`, `yearMonths`, `DataStats.accumulatedNet`, `AppState.showInSummary`, `LineChart(slots:, reference:)`.
- Produces: `ReportTab({required AppState state, required int year, required VoidCallback onYear, required void Function(Period month) onMonth})`.

- [ ] **Step 1: Write the failing test**

Add to `test/reports_test.dart` the import `import 'package:nummi/format.dart';` and:

```dart
  testWidgets('Report: a losing year, month cards open Riepilogo', (tester) async {
    final s = AppState()..data = Data.withDefaults();
    final d = s.data;
    d.settings.firstDayOfMonth = 1;
    final y = today().year - 1;
    final acc = d.accounts[0].id;
    final cat = d.children(null).first.id;
    d.operations.add(Operation(id: d.newId(), type: OpType.expense, amountCents: 5000, category: cat, date: DateTime(y, 3, 5), account: acc));
    d.operations.add(Operation(id: d.newId(), type: OpType.income, amountCents: 1000, date: DateTime(y, 3, 6), account: acc));
    Period? opened;
    var yearTapped = false;

    await tester.pumpWidget(app(Scaffold(body: ReportTab(state: s, year: y, onYear: () => yearTapped = true, onMonth: (p) => opened = p))));
    expect(find.text('In perdita'), findsOneWidget);
    expect(find.text('-40,00 €'), findsWidgets); // the year card (and the March card once built)

    await tester.tap(find.text('Anno $y'));
    await tester.pump();
    expect(yearTapped, isTrue);

    final march = find.text(monthYear(DateTime(y, 3, 1)));
    await tester.scrollUntilVisible(march, 300);
    await tester.tap(march);
    await tester.pump();
    expect(opened?.start, DateTime(y, 3, 1));
  });
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `flutter test test/reports_test.dart`
Expected: FAIL, `No named parameter with the name 'year'` (old `ReportTab` signature).

- [ ] **Step 3: Rewrite the Report part of `lib/screens/tabs.dart`**

Delete, in this order: the `SummaryTab` class (doc comment `/// Riassunto: one card per month of the year (latest first).` to its end), `enum ReportKind`, `extension ReportKindX`, `dailySeries`, `dailyBalance`, the old `ReportTab` class, `enum RangeKind` and the whole `FullReportScreen` / `_FullReportScreenState` (to the end of the file). Then append:

```dart
/// Report: how the year is going (savings accumulated month after month) and one card per
/// month, latest first. Tapping the year or a month shows it in Riepilogo.
class ReportTab extends StatelessWidget {
  final AppState state;
  final int year;
  final VoidCallback onYear;
  final void Function(Period month) onMonth;
  const ReportTab({super.key, required this.state, required this.year, required this.onYear, required this.onMonth});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = state.data;
    final cur = d.settings.currency;
    final cs = Theme.of(context).colorScheme;
    final fd = d.settings.firstDayOfMonth;
    final months = yearMonths(year, fd, today());
    final (yi, ye) = d.totals(statYear(year, fd));
    final net = yi - ye;
    final gain = net >= 0;
    final c = gain ? incomeColor : expenseColor;
    final cards = <Widget>[
      Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onYear,
          child: Container(
            decoration: BoxDecoration(border: Border(left: BorderSide(color: c, width: 5))),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(l.yearTitle('$year'), style: TextStyle(color: cs.onSurfaceVariant))),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(color: c.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(gain ? Icons.trending_up : Icons.trending_down, size: 16, color: c),
                    const SizedBox(width: 4),
                    Text(gain ? l.yearGain : l.yearLoss, style: TextStyle(color: c, fontWeight: FontWeight.w700, fontSize: 12.5)),
                  ]),
                ),
              ]),
              const SizedBox(height: 4),
              Text(signedMoney(net, cur), style: TextStyle(color: c, fontSize: 26, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Row(children: [
                Text('↑ ${fmtMoney(yi, cur)}', style: const TextStyle(color: incomeColor, fontWeight: FontWeight.w600)),
                const SizedBox(width: 14),
                Text('↓ ${fmtMoney(ye, cur)}', style: const TextStyle(color: expenseColor, fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 12),
              LineChart(series: [(accentOf(context), d.accumulatedNet(months))], xLabels: monthsShort, slots: 12, reference: 0, currency: cur, height: 150),
              const SizedBox(height: 6),
              Text(l.savingsTrendCaption, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
            ]),
          ),
        ),
      ),
    ];
    for (final p in months.reversed) {
      final (inc, exp) = d.totals(p);
      final mNet = inc - exp;
      final cats = d.byCategory(p, OpType.expense);
      cards.add(Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onMonth(p),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(monthYear(p.start), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  _line(Icons.arrow_upward, fmtMoney(inc, cur), incomeColor),
                  _line(Icons.arrow_downward, fmtMoney(exp, cur), expenseColor),
                  _line(Icons.functions, signedMoney(mNet, cur), mNet > 0 ? incomeColor : (mNet < 0 ? expenseColor : cs.onSurface)),
                ]),
              ),
              DonutChart(size: 96, stroke: 14, parts: [for (final e in cats) (Color(d.categoryColor(e.$1)), e.$2)]),
              Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
            ]),
          ),
        ),
      ));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
      itemCount: cards.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, i) => cards[i],
    );
  }

  Widget _line(IconData i, String v, Color c) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 1),
        child: Row(children: [Icon(i, size: 16, color: Colors.grey), const SizedBox(width: 6), Text(v, style: TextStyle(color: c, fontWeight: FontWeight.w600))]),
      );
}
```

- [ ] **Step 4: Update `lib/screens/home.dart`**

Add `import '../stats.dart';`. In `_HomeShellState` replace `int year = DateTime.now().year;` with:

```dart
  /// Year shown by Report; null = the year of the current month.
  int? reportYear;
```

Replace the tab list with three entries:

```dart
  List<(IconData, IconData, String)> _tabs(AppLocalizations l) => [
        (Icons.home_outlined, Icons.home, l.tabOperations),
        (Icons.style_outlined, Icons.style, l.tabOverview),
        (Icons.insights_outlined, Icons.insights, l.tabReports),
      ];
```

In `build`, delete `final firstYear = ...;` and, before the title, add:

```dart
    final fd = d.settings.firstDayOfMonth;
    final ry = reportYear ?? monthPeriod(today(), fd).start.year;
    final ryPeriod = statYear(ry, fd);
```

Replace the `if (tab == 2) { title = PeriodBar(...) }` branch with:

```dart
    if (tab == 2) {
      title = PeriodBar(
        title: '$ry',
        color: Colors.white,
        onPrev: ryPeriod.hasPreviousFrom(d.firstOperationDate()) ? () => setState(() => reportYear = ry - 1) : null,
        onNext: ryPeriod.hasNextUpTo(today()) ? () => setState(() => reportYear = ry + 1) : null,
      );
    } else if (tab == 1 && s.summaryByYear) {
```

(the rest of the if / else chain from Task 5 stays). Replace the body `switch` with:

```dart
    final body = switch (tab) {
      0 => OperationsTab(state: s),
      1 => OverviewTab(state: s),
      _ => ReportTab(
          state: s,
          year: ry,
          onYear: () {
            s.showInSummary(ryPeriod.end, byYear: true);
            setState(() => tab = 1);
          },
          onMonth: (p) {
            s.showInSummary(p.start, byYear: false);
            setState(() => tab = 1);
          },
        ),
    };
```

- [ ] **Step 5: Remove widgets left without users in `lib/widgets.dart`**

Delete the `CategoryBreakdown` and `HBars` classes. In `SectionCard` remove the `onMore` field, the `this.onMore` constructor parameter and the `if (onMore != null) Align(...)` block. Then check nothing else used them:

Run: `grep -rn "CategoryBreakdown\|HBars\|onMore\|FullReportScreen\|ReportKind\|RangeKind\|SummaryTab\|ReviewTab" lib test --include=*.dart | grep -v app_localizations`
Expected: no output.

- [ ] **Step 6: Remove texts left without users**

```sh
python - <<'EOF'
import json, pathlib, re
candidates = ['tabSummary', 'reportOperations', 'reportBalance', 'reportCategoriesInPeriod', 'reportTags',
              'fullReport', 'expensesByCategory', 'incomeByCategory', 'tagsExpenses', 'week', 'periodStart',
              'periodEnd', 'addTagsHint', 'yearTotals', 'mostSpentOn', 'operationsCount', 'other', 'total',
              'categories', 'month', 'year', 'noData', 'yearTitle']
src = ''.join(p.read_text(encoding='utf-8') for p in pathlib.Path('lib').rglob('*.dart') if not p.name.startswith('app_localizations'))
unused = [k for k in candidates if not re.search(r'\b(l|l10n|appText)\.' + k + r'\b', src)]
print('removing:', unused)
for lang in ['en', 'it']:
    p = f'lib/l10n/app_{lang}.arb'
    data = json.load(open(p, encoding='utf-8'))
    for k in unused:
        data.pop(k, None)
        data.pop('@' + k, None)
    open(p, 'w', encoding='utf-8').write(json.dumps(data, ensure_ascii=False, indent=2) + '\n')
EOF
flutter gen-l10n
```

Expected: the printed list holds only report keys (e.g. `tabSummary`, `reportOperations`, …, `mostSpentOn`, `other`, `total`), and **not** `operationsCount`, `categories`, `month`, `year`, `noData`, `yearTitle`, which are still used. If one of those appears, stop and check why.

- [ ] **Step 7: Run everything**

Run: `flutter test && flutter analyze`
Expected: all tests PASS; analyze shows only the pre-existing infos in `model.dart:643` and `widgets.dart:60`.

- [ ] **Step 8: Commit (ask the user first)**

```bash
git add lib test
git commit -m "Report shows the year's trend; Riassunto and the old reports removed"
```

---

### Task 7: Docs and check on the emulator

**Files:**
- Modify: `MECHANICS.md` (lines ~38, ~44, ~74–76, ~93)

- [ ] **Step 1: Update `MECHANICS.md`**

* Line 38: `(Operazioni, Riepilogo, Riassunto, Report,` → `(Operazioni, Riepilogo, Report,`.
* Line 44: `tapping the month title (Operazioni, Riepilogo, Report)` → `tapping the month title (Operazioni, Riepilogo by month)`.
* Replace the `* **Reports**: ...` bullet (3 lines) with:

```markdown
* **Riepilogo**: the month or the year (Mese | Anno, `AppState.summaryByYear`) by top-level
  category for expenses and incomes (bar, percentage, amount) and by tag (amounts only: an
  operation can have several tags). A row opens the **detail page** (`StatsDetailScreen`):
  total, share, monthly average (and, for a month, the difference from it), a line of the last
  12 months or of the year's months, subcategories (or, for a tag, categories) and operations.
  Its arrows move the same month / year.
* **Report**: one year (`statYear`: the twelve month periods, so with a first day other than 1
  it does not match the calendar year) with gain / loss, the savings accumulated month by month
  (line, dashed zero) and one card per month (income, expense, net, expense pie). Tapping the
  year or a month shows it in Riepilogo. Statistics: `lib/stats.dart`.
```

* Line 93: `tabs Operazioni / Riepilogo / Riassunto / Report` → `tabs Operazioni / Riepilogo / Report`.

- [ ] **Step 2: Full check**

Run: `flutter analyze && flutter test`
Expected: only the known pre-existing infos; all tests PASS.

- [ ] **Step 3: Look at it on the emulator (debug build, so screenshots work)**

```sh
emulator -list-avds
emulator -avd Pixel_10a_API_37 &      # if no emulator is running
adb devices                           # use the emulator-XXXX serial only
flutter build apk --debug
adb -s emulator-5554 install -r build/app/outputs/flutter-apk/app-debug.apk
```

Open the app in demo mode and check: Riepilogo Mese / Anno (percentages, tags at the bottom, saldo colour), a category's detail page in both modes (arrows move the period), a tag's detail page, Report (gain / loss chip, savings line, month cards), tapping a month and the year card jumps to Riepilogo. Capture screens with `adb -s emulator-5554 emu screenrecord screenshot <file>.png` (plain `screencap` is black with Impeller) and show them to the user.

- [ ] **Step 4: Commit (ask the user first)**

```bash
git add MECHANICS.md
git commit -m "MECHANICS: Riepilogo, detail page and Report"
```
