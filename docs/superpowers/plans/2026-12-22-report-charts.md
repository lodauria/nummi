# Report Charts Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the content of the Report tab with four chart cards (balance, cash flow with drill-down, expenses by category over time, deviation) that follow the same month / year as Riepilogo.

**Architecture:** Pure data builders in `lib/stats.dart` (unit-tested), two chart widgets in `lib/report_charts.dart` (CustomPaint for shapes, ordinary widgets on top for labels and taps), and the tab itself in `lib/screens/report.dart`. `HomeShell` stops keeping its own report year.

**Tech Stack:** Flutter (Material 3), Dart records, gen-l10n ARB files, `flutter_test`.

**Spec:** `docs/superpowers/specs/2026-12-22-report-charts-design.md` — read it first, together with `CLAUDE.md` and the Report / Riepilogo bullets of `MECHANICS.md`.

## Global Constraints

- Riepilogo (`OverviewTab`) and `StatsDetailScreen` must not change in behaviour or look.
- Code, comments, identifiers and docs in English. Comments short, no "what changed" comments.
- Every user-facing string in both `lib/l10n/app_en.arb` and `lib/l10n/app_it.arb` with the same key; never edit `app_localizations*.dart` by hand, run `flutter gen-l10n`.
- In widgets use `context.l10n.key`; money with `fmtMoney` / `signedMoney`, percentages with `fmtPercent` (`lib/format.dart`).
- All figures come from the existing statistics functions (`Data.totals`, `byCategory`, `subjectBreakdown`, `monthlyAmounts`, `monthlyAverage`, `previousYearAmount`) so they honour `statOps` and `Settings.netByCategory`.
- Both light and dark theme: take colours from `Theme.of(context)` / `lib/theme.dart`, no hardcoded greys.
- **Do not run any git command that modifies the repository** (no add, commit, stash, checkout). Leave the work uncommitted.
- Do not run `adb` or `flutter run`. Allowed: `flutter gen-l10n`, `flutter analyze`, `flutter test`.
- Toolchain is not on the PATH. In Git Bash, before any flutter command:

```sh
export JAVA_HOME="$USERPROFILE/dev/jdk-17.0.21+9"
export ANDROID_SDK="$LOCALAPPDATA/Android/Sdk"
export PATH="$JAVA_HOME/bin:$USERPROFILE/dev/flutter/bin:$ANDROID_SDK/platform-tools:$ANDROID_SDK/emulator:$PATH"
```

## File Structure

| File | Responsibility |
|---|---|
| `lib/stats.dart` (modify) | New `ReportStats` extension and its small data classes; `accumulatedNet` removed |
| `lib/report_charts.dart` (create) | `FlowChart`, `StackedColumns`: drawing and taps, no knowledge of `Data` |
| `lib/screens/report.dart` (create) | `ReportTab` and the four cards; maps stats to chart inputs |
| `lib/screens/tabs.dart` (modify) | Old `ReportTab` and its helper removed |
| `lib/screens/home.dart`, `lib/state.dart` (modify) | Shared period |
| `lib/l10n/app_en.arb`, `app_it.arb` (modify) + generated files | Texts |
| `test/stats_test.dart`, `test/reports_test.dart` (modify) | Tests |
| `MECHANICS.md` (modify) | Report bullet |

---

### Task 1: Report data builders

**Files:**
- Modify: `lib/stats.dart`
- Test: `test/stats_test.dart` (read its existing helpers and reuse them)

**Interfaces — Produces:**

```dart
enum FlowKind { category, other, savings, fromSavings }

/// One box of the cash-flow diagram.
class FlowNode {
  final FlowKind kind;
  /// For [FlowKind.category]; null is "uncategorized".
  final int? category;
  final int amount; // always > 0
  /// Positive breakdown amounts, largest first, when the category has subcategories in the
  /// period (the notches); empty otherwise.
  final List<int> parts;
  /// For [FlowKind.other]: the merged categories, largest first.
  final List<(int?, int)> merged;
  const FlowNode(this.kind, this.amount, {this.category, this.parts = const [], this.merged = const []});
  bool get hasSubcategories => parts.isNotEmpty;
}

/// Both columns have the same total.
class CashFlow {
  final List<FlowNode> left, right;
  const CashFlow(this.left, this.right);
  bool get isEmpty => left.isEmpty && right.isEmpty;
}

/// Stacked columns: [values] has one list per period, one amount per entry of [categories],
/// plus a last amount for the merged rest when [hasOther].
class ExpenseColumns {
  final List<Period> periods;
  final List<int?> categories; // stack order, largest total first
  final bool hasOther;
  final List<List<int>> values;
  const ExpenseColumns(this.periods, this.categories, this.hasOther, this.values);
  bool get isEmpty => values.every((c) => c.every((v) => v == 0));
}

extension ReportStats on Data {
  CashFlow cashFlow(Period p, {int maxIncome = 4, int maxExpense = 7, DateTime? now});
  CashFlow categoryFlow(int? category, OpType side, Period p, {DateTime? now});
  CashFlow otherFlow(FlowNode other, OpType side, Period p, {DateTime? now});
  ExpenseColumns expenseColumns(List<Period> periods, {int maxCategories = 6, DateTime? now});
  List<int> reportYears(int shownYear, {int max = 6, DateTime? now});
  /// (category, amount, percent difference from the reference), largest amount first.
  List<(int?, int, double)> expenseDeviations(Period p, {int? year, int max = 8, DateTime? now});
}
```

**Rules (each is a test):**

`cashFlow`
- `left` = `byCategory(p, income)` as category nodes; `right` = `byCategory(p, expense)`. Totals from the sums of those lists (equal to `totals(p)`).
- income > expense: append `FlowNode(FlowKind.savings, income - expense)` to `right`. expense > income: append `FlowNode(FlowKind.fromSavings, expense - income)` to `left`. Equal: neither.
- A category node's `parts`: take `subjectBreakdown(StatSubject.category(id, side), side, p)`; if any row's category differs from `id`, `parts` = its positive amounts (already largest first); else empty. "Uncategorized" (null) always has empty `parts`.
- Merging per side with its max `m`: when the side has at least `m + 2` categories, keep the first `m` and replace the rest with one `FlowNode(FlowKind.other, sum, merged: rest)` placed after them (before savings / fromSavings). With `m + 1` categories nothing is merged.
- Nothing in the period: both lists empty.

`categoryFlow(category, side, p)` — the drill level
- rows = `subjectBreakdown(StatSubject.category(category, side), side, p)`; positives = rows with amount > 0; negatives = the others (only possible with netting).
- "many" column = positives as category nodes (no `parts`). "single" column = the category itself with amount `sum(positives) - sum(|negatives|)` (left out when that is ≤ 0), followed by the negatives as category nodes with `|amount|`.
- `side == expense`: `left` = single column, `right` = many column. `side == income`: mirrored.

`otherFlow(other, side, p)`
- "many" column = `other.merged` as category nodes with `parts` computed as in `cashFlow`; "single" column = `[other]`. Expense: single on the left; income: single on the right.

`expenseColumns(periods)`
- Per period `byCategory(period, expense)`. Sum each category over all periods; `categories` = the `maxCategories` largest (all of them when there are at most `maxCategories + 1`), largest first; `hasOther` when something was left out; that rest is summed in the last value of each column.

`reportYears(shownYear)`
- first = year of `monthPeriod(firstOperationDate(now: now), fd).start`; last = year of `monthPeriod(now ?? today(), fd).start`. No operations: `[shownYear]`.
- All years first..last when there are at most `max`. Otherwise the `max` years ending at `last`; if `shownYear` is before that window, the `max` years starting at `shownYear`.

`expenseDeviations(p, year:)`
- For each `(cat, amount)` of `byCategory(p, expense)`, in order, with `s = StatSubject.category(cat, OpType.expense)`:
  - `year == null` (month): `months = last12Months(p, fd)`; reference = `monthlyAverage(monthlyAmounts(s, expense, months, now: now), months, now: now)`.
  - `year != null`: reference = `previousYearAmount(s, OpType.expense, year, now: now)`.
  - reference ≤ 0: skip. Otherwise `(cat, amount, (amount - reference) / reference * 100)`.
- At most `max` rows.

Also in this task: remove `accumulatedNet` from `lib/stats.dart` and its expectations from `test/stats_test.dart` (it is only used by the old Report; `tabs.dart` stops compiling until Task 3, so for now leave the function and delete it in Task 3 if you prefer a green tree after each task).

- [ ] **Step 1: Write failing tests** in a new `group('report', ...)` of `test/stats_test.dart`, with a fixed `now` and `firstDayOfMonth = 1`, building `Data.withDefaults()` plus explicit operations as the existing tests do. Cover at least:
  - surplus: income 3000 (one category), expenses 1200 + 800 in two categories → `right` ends with `savings 1000`, `left` has one node, column sums equal.
  - deficit: income 1000, expense 1500 → `left` ends with `fromSavings 500`, no savings node.
  - merging: 9 expense categories with `maxExpense: 7` → 7 category nodes + `other` whose `merged.length == 2` and amount is their sum; 8 categories → 8 nodes, no `other`. (Add extra main categories to the data if the defaults are fewer.)
  - `parts`: a main category with 300 of its own and 700 + 500 in two subcategories → `parts == [700, 500, 300]`; a category with only its own operations → empty.
  - netting on vs off: one category with expense 5000 and income 1000 → with `netByCategory` one expense node of 4000 and no income node; with it off, expense 5000 and income 1000.
  - `categoryFlow` expense: the category above (300 / 700 / 500) → `left` one node 1500, `right` three nodes `[700, 500, 300]`, the 300 one having `category == main id`.
  - `categoryFlow` with an opposite row (netting on): main with own expense 5000 and a subcategory income 1000 → `left == [main 4000, sub 1000]`, `right == [main 5000]`.
  - `categoryFlow` income is mirrored.
  - `expenseColumns`: two months, three categories → order by total, values per column; with `maxCategories: 1` and three categories → `hasOther` and the rest summed.
  - `reportYears`: first operation in 2024, now 2026 → `[2024, 2025, 2026]`; first in 2015, now 2026, shown 2026 → `2021..2026`; shown 2017 → `2017..2022`; no operations → `[shown]`.
  - `expenseDeviations` month: a category with 100 in each of the previous months since the first operation and 150 in the shown one → percent computed from the average `monthlyAverage` returns (assert against that function, plus the sign); a category whose first month is the shown one has reference = amount → `0.0`.
  - `expenseDeviations` year: 2000 last year, 2500 this year (both complete or compared up to the same day) → `+25.0`; a category with nothing last year is left out.
- [ ] **Step 2:** `flutter test test/stats_test.dart` → the new tests fail to compile / fail.
- [ ] **Step 3:** Implement the classes and the extension in `lib/stats.dart`.
- [ ] **Step 4:** `flutter test test/stats_test.dart` → all pass.

---

### Task 2: Chart widgets

**Files:**
- Create: `lib/report_charts.dart`
- Test: `test/reports_test.dart` (new tests next to the existing chart test)

**Interfaces — Produces:**

```dart
enum FlowTap { none, drill, detail }

class FlowItem {
  final String name;
  final String amount; // already formatted
  final int value;     // > 0, sets the bar height
  final Color color;
  final List<int> parts; // notches; empty = plain bar
  final FlowTap tap;
  final VoidCallback? onTap;
  const FlowItem({required this.name, required this.amount, required this.value, required this.color, this.parts = const [], this.tap = FlowTap.none, this.onTap});
}

/// Two-column flow diagram. Ribbons take the colour of the right items, or of the left ones
/// with [colorFromLeft].
class FlowChart extends StatelessWidget {
  const FlowChart({super.key, required this.left, required this.right, this.colorFromLeft = false, this.flowHeight = 200});
}

/// Stacked columns with a label under each; [selected] has a tinted band.
class StackedColumns extends StatelessWidget {
  const StackedColumns({super.key, required this.values, required this.colors, required this.labels, this.selected, this.dimmedExcept, this.onTap, this.height = 150});
  final List<List<int>> values;   // [column][series]
  final List<Color> colors;       // one per series
  final List<String> labels;      // one per column
  final int? selected;
  final int? dimmedExcept;        // series index kept at full opacity, others dimmed
  final void Function(int column)? onTap; // not called for all-zero columns
}
```

**FlowChart layout** (inside a `LayoutBuilder`, width `w`):
- Constants: bar width 8, minimum slot height 36, gap between slots 4, left bar at `x = w * 0.30`, right bar at `x = w * 0.56` (labels: left of the left bar, right of the right bar, 6 px away).
- `scale = flowHeight / total` where total = sum of one column's values. Per item: `barHeight = max(value * scale, 3)`, `slotHeight = max(barHeight, 36)`, bar vertically centred in its slot. Column height = slots + gaps; chart height = the taller column; the shorter column is centred vertically.
- Ribbons: walk both columns by cumulative value. Cut the value axis at every item boundary of both columns; for each resulting interval draw one ribbon between the matching y-range of the left bar and of the right bar (linear inside a bar). Shape: cubic curves with control points at the horizontal midpoint, filled with the colouring side's item colour at alpha 0.28. This handles any number of items on both sides.
- Bars: rounded rectangles (radius 2) in the item colour; notches = 1.3 px lines in the card colour (`Theme.of(context).cardTheme.color ?? colorScheme.surface`) at the cumulative shares of `parts` (not after the last).
- Everything above is one `CustomPaint`. On top, in a `Stack`, one `Positioned` per item covering its slot from the card edge to the bar (label area + bar): an `InkWell` (rounded, `onTap: item.onTap`, null when `tap == none`) holding two lines — name (13, w600, `maxLines: 1`, ellipsis) and, below, the amount (12, `onSurfaceVariant`) followed, when `tap != none`, by a 16 px icon in `accentOf(context)`: `Icons.chevron_right` for `drill`, `Icons.north_east` for `detail`. Left column text is right-aligned, right column left-aligned.

**StackedColumns layout:**
- Columns share the width equally; bar width = `min(slot * 0.6, 34)`; scale to the largest column total; series stacked bottom-up in list order with a 1 px gap; labels (11) under the bars, bold and `onSurface` for `selected`, otherwise `onSurfaceVariant`.
- `selected`: rounded band (radius 6) behind the column in `colorScheme.surfaceContainerHighest`.
- Opacity: a segment is at 1.0 when its column is `selected` (or `selected == null`) and its series is not dimmed by `dimmedExcept`; otherwise 0.3.
- Taps: a `Row` of `Expanded(GestureDetector(behavior: opaque))` over the chart, one per column.

- [ ] **Step 1: Write failing widget tests** (use the `app(...)` wrapper already in `test/reports_test.dart`):
  - `FlowChart` with 2 left and 4 right items (one `drill` with `parts: [3, 2, 1]`, one `detail`, one `none`) at width 360: no exception; every name and amount is found; one `Icons.chevron_right` and one `Icons.north_east`; tapping the `drill` item's name calls its callback; tapping the `none` item does nothing.
  - `FlowChart` with a single item per side, and with 1 left and 10 right items: no exception, no overflow.
  - `StackedColumns` with 12 columns × 3 series (two columns all zero): no exception; tapping a label calls `onTap` with its index; tapping an all-zero column does not.
- [ ] **Step 2:** `flutter test test/reports_test.dart` → fail.
- [ ] **Step 3:** Implement `lib/report_charts.dart`.
- [ ] **Step 4:** `flutter test test/reports_test.dart` → the new tests pass.

---

### Task 3: The Report tab, shared period, texts

**Files:**
- Create: `lib/screens/report.dart`
- Modify: `lib/screens/tabs.dart` (remove `ReportTab` and its `_line` helper; update the imports), `lib/screens/home.dart`, `lib/state.dart`, `lib/stats.dart` (remove `accumulatedNet` if still there), both ARB files, `MECHANICS.md`
- Test: `test/reports_test.dart`, `test/stats_test.dart` (drop `accumulatedNet` expectations)

**Interfaces — Consumes:** everything from Tasks 1 and 2; `openStatsDetail(context, state, StatSubject.category(id, side))`; `AppState.month / year / shownYear / summaryByYear / setSummaryByYear / showMonth / shiftYear`; `Data.categoryName`, `Data.categoryColor`; `last12Months`, `statYear`, `monthsShort`.

**Produces:** `class ReportTab extends StatefulWidget { final AppState state; const ReportTab({super.key, required this.state}); }`

**New texts** (key: English / Italian). Add `@key` placeholder metadata as the other parametrised keys do.

| Key | English | Italian |
|---|---|---|
| `reportBalance` | Balance | Bilancio |
| `balanceSaved(amount)` | Saved {amount} | Risparmio {amount} |
| `balanceSavedShare(amount, percent)` | Saved {amount} · {percent} of income | Risparmio {amount} · {percent} delle entrate |
| `balanceDeficit(amount)` | Deficit {amount} | Disavanzo {amount} |
| `balanceDeficitShare(amount, percent)` | Deficit {amount} · {percent} over income | Disavanzo {amount} · {percent} oltre le entrate |
| `cashFlow` | Cash flow | Flusso di cassa |
| `flowSavings` | Savings | Risparmio |
| `flowFromSavings` | From savings | Dai risparmi |
| `otherCategories` | Other categories | Altre categorie |
| `allCategories` | All categories | Tutte le categorie |
| `detailsOf(name)` | {name} details | Dettaglio di {name} |
| `legendOpensSubcategories` | opens subcategories | apre le sottocategorie |
| `legendOpensDetails` | opens details | apre il dettaglio |
| `expensesByCategory` | Expenses by category | Spese per categoria |
| `yearByYear` | Year by year | Anno per anno |
| `deviationFromAverage` | Deviation from average | Scostamento dalla media |
| `changeFromYear(year)` | Change from {year} | Variazione sul {year} |
| `deviationMonthCaption` | Each category's expenses against its monthly average over the last 12 months. | Spese di ogni categoria rispetto alla media mensile degli ultimi 12 mesi. |
| `deviationYearCaption` | Each category's expenses against the year before. | Spese di ogni categoria rispetto all'anno precedente. |

Reuse existing keys where they exist (`incomes`, `expenses`, `month`, `year`, `noData`, `trendLast12`). Remove keys that nothing references any more after the old Report is gone (check with a search: `yearGain`, `yearLoss`, `savingsTrendCaption`, `yearTitle`). Then run `flutter gen-l10n`.

**Shared period**
- `home.dart`: delete `reportYear`, `ry`, `ryPeriod` and the `tab == 2` title branch; the year bar is used when `tab != 0 && s.summaryByYear`, the month bar otherwise. Body: `_ => ReportTab(state: s)`. Remove imports that become unused.
- `state.dart`: remove `showInSummary` (nothing else calls it); reword the comments on `cursor` and `summaryByYear` to say Riepilogo and Report.

**ReportTab** (`State` holds the focus):

```dart
/// What the cash-flow card is showing below the overview.
class _Focus {
  final OpType side;
  final int? category; // ignored when [other]
  final bool other;
  const _Focus(this.side, this.category, {this.other = false});
}
```

- Period: `final byYear = s.summaryByYear; final p = byYear ? s.year : s.month;`
- Build `final flow = d.cashFlow(p);`. Validate the focus on every build: a category focus is kept only if that category still has subcategories on that side in `p` (it is a node of `flow` with `hasSubcategories`, or it is among an `other` node's `merged` and `categoryFlow` gives it more than its own row); an "other" focus only if that side still has an `other` node; otherwise treat it as null. Clear it in the Mese | Anno handler.
- `ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 96))` with 12 px gaps, cards built like Riepilogo's (title style `fontSize: 16, fontWeight: FontWeight.w600`, padding 16).

Card 1, Bilancio: per spec. Track = `colorScheme.surfaceContainerHighest`, height 16, radius 8; banner = rounded 12, colour `incomeColor` / `expenseColor` at alpha 0.12, text in that colour w600. Percentages: `fmtPercent(value)`. No data: `Text(l.noData)`.

Card 2, Flusso di cassa: `AnimatedSize` + `AnimatedSwitcher` (200 ms) keyed by the focus.
- Mapping a `FlowNode` to a `FlowItem`:
  - `category`: name `d.categoryName(id)`, colour `Color(d.categoryColor(id))`.
  - `other`: `l.otherCategories`, `colorScheme.outline`. `savings`: `l.flowSavings`, `incomeColor`. `fromSavings`: `l.flowFromSavings`, `expenseColor`.
  - amount `fmtMoney(node.amount, cur)`.
- Overview: category with subcategories → `FlowTap.drill`, sets the focus; category without → `FlowTap.detail`, `openStatsDetail(context, s, StatSubject.category(id, side))`; `other` → drill; savings / fromSavings → none. `parts` only for drillable categories. Below the chart the legend row: chevron icon + `l.legendOpensSubcategories`, " · ", north-east icon + `l.legendOpensDetails` (12, `onSurfaceVariant`, icons 14 in `accentOf(context)`).
- Category drill: `d.categoryFlow(id, side, p)`; `colorFromLeft: side == OpType.income`. Nodes of the breakdown column whose category differs from the focused one → `detail` (their own page, same side); the focused category's nodes → none.
- Other drill: `d.otherFlow(node, side, p)`; the merged categories behave as in the overview; the `other` node → none.
- Drill header: `ActionChip` / tonal chip with `Icons.chevron_left` and `l.allCategories` (clears the focus), then the path `'${side == OpType.expense ? l.expenses : l.incomes} › $name'`. Category drill footer: divider and an `InkWell` row `l.detailsOf(name)` + `Icons.chevron_right` in the accent colour, opening the detail page.
- Use `flowHeight: 200` for the overview and `150` for drill levels.

Card 3, Spese per categoria: title + subtitle (`l.trendLast12` in month mode, `l.yearByYear` in year mode, 12, `onSurfaceVariant`).
- Month mode: `periods = last12Months(p, fd)`, labels = first letter of `monthsShort[m.start.month - 1]` (uppercased), `selected = 11`, tap → `s.showMonth(periods[i].start)`.
- Year mode: `years = d.reportYears(s.shownYear)`, `periods = [statYear(y, fd)]`, labels the years, `selected = years.indexOf(s.shownYear)`, tap → `s.shiftYear(years[i] - s.shownYear)`.
- `cols = d.expenseColumns(periods)`; colours = the categories' colours, plus `colorScheme.outline` when `hasOther`. `dimmedExcept` = index in `cols.categories` of the focused expense category (null if none or not among them).
- Legend: `Wrap(spacing: 12, runSpacing: 4)` of dot + name (12), with `l.otherCategories` last when `hasOther`.
- Hidden when `cols.isEmpty`.

Card 4: `rows = d.expenseDeviations(p, year: byYear ? s.shownYear : null)`; hidden when empty. Title `byYear ? l.changeFromYear('${s.shownYear - 1}') : l.deviationFromAverage`. Row: name (fixed width ~84, ellipsis), then an `Expanded` `LayoutBuilder` drawing a 1 px centre line (`outlineVariant`) and a 10 px-high rounded bar from the centre, width = `min(|pct| / scaleMax, 1) * half` where `scaleMax = min(max(|pct| over rows), 100)` (use 1 when all are 0); then a trailing fixed-width (~70) right-aligned label: `Icons.arrow_drop_up` / `arrow_drop_down` (none at exactly 0) + `'${pct > 0 ? '+' : ''}${fmtPercent(pct)}'`, w600. Colour: `expenseColor` when pct > 0, `incomeColor` when < 0, `onSurfaceVariant` at 0. Caption under the rows.

`MECHANICS.md`: rewrite the **Report** bullet to describe the four cards, the shared period and the cash-flow tap rules (keep it as concise as the neighbouring bullets); in the month-period bullet and the **Riepilogo** bullet fix any sentence that still describes the old Report ("Tapping the year or a month shows it in Riepilogo").

- [ ] **Step 1: Replace the old Report widget test** (`'Report: a losing year, month cards open Riepilogo'`) with failing tests, all with the tall view helper and `ListenableBuilder(listenable: s, builder: (_, _) => ReportTab(state: s))` inside `Scaffold(body: ...)`, operations dated in the previous year and `s.showMonth(...)` on their month:
  - month with income 3000 and expenses in two categories (one with two subcategories, one without): finds 'Bilancio', 'Flusso di cassa', 'Spese per categoria'; finds 'Risparmio' node and a banner containing 'delle entrate'.
  - deficit month: finds 'Dai risparmi' and text starting with 'Disavanzo'.
  - tap the category with subcategories → the subcategory names and 'Tutte le categorie' appear (`pumpAndSettle`); tap 'Tutte le categorie' → the other category is back.
  - tap the category without subcategories → `find.byType(StatsDetailScreen)` finds one.
  - tap 'Anno' → `s.summaryByYear` is true and 'Anno per anno' is shown; with operations in the year before as well, a 'Variazione sul ${y - 1}' title is shown.
  - a month with no operations (but operations elsewhere): 'Senza dati' is shown and 'Flusso di cassa' is not.
- [ ] **Step 2:** `flutter test test/reports_test.dart` → fail.
- [ ] **Step 3:** Add the ARB keys, run `flutter gen-l10n`, write `lib/screens/report.dart`, update `tabs.dart`, `home.dart`, `state.dart`, `stats.dart`, tests that referenced removed code, and `MECHANICS.md`.
- [ ] **Step 4:** `flutter analyze` → "No issues found". `flutter test` → everything passes (including `l10n_test.dart` and `widget_test.dart`).
- [ ] **Step 5:** Search the repo for leftovers: `reportYear`, `showInSummary`, `accumulatedNet`, `onYear`, `onMonth`, and each removed ARB key → no references outside generated history.

---

## Final report

End with: files created / modified, the exact last output lines of `flutter analyze` and `flutter test`, anything in the spec you implemented differently and why, and anything you could not verify.
