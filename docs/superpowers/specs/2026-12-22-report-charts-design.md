# Report tab: charts instead of numbers

Date: 2026-12-22. Approved on interactive mockups (fifth version).

## Goal

Riepilogo stays the place for numbers, categories and operations and is **not changed**. Report
becomes the visual tab: four chart cards for one period, with numbers only as labels. The current
Report content (year card with the accumulated-savings line, one card per month) is removed.

## Period

Report shows the same period as Riepilogo: the month or the year around `AppState.cursor`,
chosen with the same Mese | Anno segmented button (`AppState.summaryByYear`) placed at the top of
the tab. Switching tab keeps the period and the mode.

* `HomeShell.reportYear` is removed. The app bar title of the Report tab is the one Riepilogo
  has: year bar when `summaryByYear`, otherwise the month bar with the month picker.
* `ReportTab` takes only `state`. `AppState.showInSummary` is removed if nothing else uses it.
* The detail page (`StatsDetailScreen`) already follows this shared period, so it opens on the
  period Report is showing.

All figures follow the statistics rules already used by Riepilogo (`Data.statOps`, `totals`,
`byCategory`, `subjectBreakdown`): nothing after today, transfers excluded by the setting,
`Settings.netByCategory` honoured. Report totals therefore always equal Riepilogo totals. Tags
are not part of Report.

## Page layout

A scrolling list, same paddings and card style as Riepilogo:

1. Mese | Anno segmented button
2. **Bilancio** (Balance)
3. **Flusso di cassa** (Cash flow)
4. **Spese per categoria** (Expenses by category)
5. **Scostamento dalla media** (month) / **Variazione sul {previous year}** (year)

Wording follows the app: "Entrate" and "Spese" (`l.incomes`, `l.expenses`).

When the period has no income and no expense, Bilancio shows the "no data" text and cards 3 and 5
are hidden. Card 4 is still shown when any of its columns has data.

## 1. Bilancio

Two horizontal bars, income (green, `incomeColor`) and expenses (red, `expenseColor`), each with
its label on the left and its amount on the right. The longer one fills the track; the other is
proportional to it.

Below, a rounded banner:

* income ≥ expenses: green tint, "Risparmio {amount} · {percent} delle entrate" (the percentage
  part is left out when income is 0).
* expenses > income: red tint, "Disavanzo {amount}", followed by "· {percent} oltre le entrate"
  when income > 0.

## 2. Flusso di cassa

A two-column flow diagram: money enters on the left and leaves on the right. Both columns always
have the same total, so the diagram is balanced.

### Overview level

* Left: the income categories of the period (`byCategory(p, income)`, top-level), largest first.
  When expenses exceed income, a last red node **Dai risparmi** (From savings) = expenses − income.
* Right: the expense categories (`byCategory(p, expense)`), largest first. When income exceeds
  expenses, a last green node **Risparmio** (Savings) = income − expenses.
* Too many categories: at most 7 expense categories and 4 income categories are drawn; the
  smaller ones are merged into one grey node **Altre categorie** (Other categories) on that side.
  Merging happens only when it replaces at least two categories.
* Each node is a short vertical bar in the category colour (`Data.categoryColor`), its height
  proportional to the amount, with the name and the amount beside it (left column: text on the
  left of the bar; right column: on the right). Names are ellipsized, never wrapped over the
  bars. Income categories use their own colours like any category.
* Ribbons: one per right-hand node, in that node's colour at low opacity, running from a
  contiguous slice of the left column to the node. The left column is treated as one pool.
* Labels never overlap: every node gets a slot at least as tall as a comfortable tap target
  (about 28 logical pixels), and the chart height grows with the number of nodes.

### What a tap does, and how it is shown

| Node | Tap | Visual cue |
|---|---|---|
| Category with subcategories in the period | drills into it (below) | chevron icon (`Icons.chevron_right`) in the accent colour after the amount; the bar is split by thin notches in the card colour, one segment per subcategory share |
| Category without subcategories, "Senza categoria" | opens `StatsDetailScreen` for that category and side | arrow icon (`Icons.north_east`) in the accent colour; plain bar |
| Altre categorie | drills into the merged categories | chevron, plain bar |
| Risparmio, Dai risparmi | nothing | no icon |

"With subcategories" means what the detail page already checks: `subjectBreakdown` for the
category, side and period has a row other than the category itself.

A one-line legend under the overview explains the two icons: "› apre le sottocategorie · ↗ apre
il dettaglio" (drawn with the real icons).

### Drill level

Shown inside the same card, replacing the overview with a short animation (cross-fade and size).
On top: a chip "‹ Tutte le categorie" that goes back to the overview, and the path
"Spese › Casa" or "Entrate › Stipendio".

* Expense category: the category alone on the left, its breakdown on the right
  (`subjectBreakdown(StatSubject.category(id, expense), expense, p)`): one node per subcategory
  plus, when the category has operations of its own, a node with the category's own name (as the
  detail page lists it). Colours are the subcategory colours (`categoryColor`).
* Income category: mirrored, breakdown on the left flowing into the category on the right, so
  money still moves left to right.
* With `netByCategory`, a breakdown row on the other side (negative amount) is drawn on the same
  column as the category, as a second source (expense drill) or a second destination (income
  drill), keeping the two columns equal: category balance + opposite rows = positive rows.
* Subcategory nodes open their own detail page (arrow icon). The category's own node is not
  tappable.
* Altre categorie: the node on its original side, the merged categories on the other; each of
  them behaves as in the overview (drill or detail). No footer link.
* Footer link "Dettaglio di {name}" opens the detail page of the focused category.

The focused node is local state of the Report tab. It is cleared when the focused category has no
amount on that side in the newly shown period, or when the mode changes; otherwise it survives
moving between months, so one category can be followed over time.

## 3. Spese per categoria

Stacked columns, one per period, each segment a top-level expense category
(`byCategory(period, expense)`) in its colour.

* Month mode: the 12 months ending with the shown one (`last12Months`), labelled with the month
  initials. Subtitle "Ultimi 12 mesi".
* Year mode: one column per year (`statYear`), from the year of the first operation to the
  current year; when there are more than 6, the 6 ending at the current year, or the 6 starting
  at the shown year if that one is older. Labelled with the year. Subtitle "Anno per anno".
* The 6 categories with the largest total over the shown columns keep their colour, stacked in
  the same order in every column (largest at the bottom); the rest is one grey "Altre categorie"
  segment on top.
* The shown period's column has a tinted background band and a bold label; the other columns are
  drawn at reduced opacity.
* Tapping a column shows that month (`AppState.showMonth`) or year in the whole tab. Columns
  before the first operation are empty and not tappable.
* While an expense category is focused in the cash flow, its segments stay at full opacity and
  the others are dimmed.
* A wrapping legend (colour dot + name) under the chart.

## 4. Scostamento dalla media / Variazione sul {year}

One row per top-level expense category of the shown period, largest first, at most 8: name, a
bar growing left or right from a centre line, and the signed percentage with an up or down
arrow. More than the reference is red and to the right; less is green and to the left (same
"good news is green" rule as the detail page). The bar is full at the largest absolute
percentage among the rows, capped at 100%.

* Month mode: reference = the category's monthly average over the last 12 months
  (`monthlyAmounts` + `monthlyAverage`, as the detail page). Caption: "Spese di ogni categoria
  rispetto alla media mensile degli ultimi 12 mesi."
* Year mode: reference = `previousYearAmount` (a running year is compared up to the same day).
  Title "Variazione sul {year − 1}". Caption: "Spese di ogni categoria rispetto all'anno
  precedente."
* Rows whose reference is not positive are left out; with no rows the card is hidden (first
  year, first month).

## Code structure

* `lib/stats.dart`: pure functions that build the data of each card (cash-flow nodes with
  merging, drill breakdown, stacked columns, deviations, the years to show). No Flutter imports;
  unit-tested with a fixed `now`.
* `lib/report_charts.dart`: the two new chart widgets (flow diagram and stacked columns), drawn
  with `CustomPainter` like the existing `LineChart` / `DonutChart`, with hit testing for taps.
* `lib/screens/report.dart`: `ReportTab` (stateful: holds the focused node) and its four cards.
  `ReportTab` leaves `lib/screens/tabs.dart`.
* `lib/screens/home.dart`, `lib/state.dart`: shared period as described above.
* Texts: new keys in both ARB files; keys used only by the old Report are removed. Generated
  localization files are regenerated, never edited by hand.
* `MECHANICS.md`: the Report bullet is rewritten.

Code no longer used after the change (`accumulatedNet`, its tests, old ARB keys) is removed.

## Testing

* Unit tests (`test/stats_test.dart`): cash flow with surplus, with deficit, with merging, with
  netting on and off; drill breakdown with an own-category row and with an opposite-side row;
  stacked columns for months and for years (window rule, top-6 rule); deviations for month and
  year, including left-out rows.
* Widget tests (`test/reports_test.dart`): the old Report test is replaced. New ones: the four
  card titles in month and year mode; Mese | Anno switches `summaryByYear`; a deficit period
  shows "Dai risparmi" and the deficit banner; tapping a category with subcategories shows the
  drill level and the back chip returns; tapping one without opens `StatsDetailScreen`; empty
  period shows the no-data text.
* `flutter analyze` clean, `flutter test` green, then a manual pass on the emulator with the
  demo data in both languages and both themes.

## Out of scope

Riepilogo, the detail page, tags, store screenshots.
