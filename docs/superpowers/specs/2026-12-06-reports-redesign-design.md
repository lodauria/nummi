# Reports redesign: Riepilogo by month or year, Report as the trend

Date: 2026-12-06. Status: approved in brainstorming, mockups in the session's visual companion.

## Goal

Today three tabs overlap: Riepilogo (month by category), Riassunto (year by month) and Report
(month charts plus "Rapporto completo"). Seeing, for example, how much went to "Supermercato" in a
whole year is possible only through a hidden full-report table.

After the change each screen answers one question:

| Screen | Question |
| --- | --- |
| Riepilogo tab | Where did the money go in this month / year? |
| Detail page (category or tag) | How is this category or tag doing over time? |
| Report tab | How is the year going, month after month? |

The bottom bar goes from 4 tabs to 3: **Operazioni**, **Riepilogo**, **Report**.

## Operazioni tab

Unchanged.

## Riepilogo tab (`OverviewTab`, was `ReviewTab`)

* A `SegmentedButton` **Mese | Anno** at the top of the list (scrolls with it).
* App bar title:
  * Mese: the month as today (arrows, tap on the title opens the month picker).
  * Anno: the year number with arrows; no picker.
* Content, in this order, for the shown period:
  1. Figures card: Entrate, Uscite, Saldo. Saldo is signed (`+`/`-`) and green / red / accent
     (zero), as already done.
  2. Uscite card: one row per top-level category, largest first: avatar, name, coloured bar,
     **percentage text** next to the bar (new), amount, chevron.
  3. Entrate card: same layout.
  4. Etichette card, only when the period has tagged operations: one row per tag, largest first:
     `#tag` chip, expense amount (red, `↓`) and/or income amount (green, `↑`), chevron.
     No percentages (an operation may have several tags, so shares would not add up to 100%).
* Tapping a category row opens the detail page for that category and that section's type.
  Tapping a tag row opens the detail page for that tag. The inline `ExpansionTile` with the
  operations goes away: operations are listed in the detail page.
* Empty sections keep today's "no data" text; the empty-state rules of the app apply.

### Period state

* `AppState.summaryByYear` (bool, not persisted, default false) is the Mese | Anno choice.
* The month is still `AppState.cursor` / `month`, shared with Operazioni as today.
* Year mode shows `statYear(year of month.start, firstDayOfMonth)`. Year arrows move `cursor` by
  12 months (clamped to today) and follow the same limits as months: no year after the one
  containing today, no year before the one containing the first operation.
* Switching back to Mese shows the month at `cursor`.

### Year period

`statYear(year, fd)` runs from the start of that year's January month period to the end of its
December month period (`monthPeriod(DateTime(year, 1, fd), fd).start` →
`monthPeriod(DateTime(year, 12, fd), fd).end`). With the default first day (1) it is the calendar
year. With another first day it is exactly the twelve month periods shown in Report, so the year
total always equals the sum of its months. This replaces `yearPeriod` in the year views.

## Detail page (`StatsDetailScreen`, new, `lib/screens/stats_detail.dart`)

Opened over the tabs (push), back arrow to return. It follows the Riepilogo period: the app bar
shows the subject's name and, below it, the period with arrows that move the shared month / year
(the Riepilogo underneath moves with it).

Subject: a category (top-level or subcategory, `null` = uncategorized) with one type (the section
it was opened from), or a tag (both types).

Content:

1. **Header card**: total of the subject in the period, coloured by type. For a category also the
   share of that type's total in the period and the averages below. For a tag: its expense and
   income amounts (those that are not zero) and the net; no averages.
   * Mese: average per month over the chart's months that have data (see 2), and the difference
     of this month from that average in percent (green when spending less / earning more, red
     otherwise; hidden when the average is zero).
   * Anno: average per month = year total / months of the year up to today (and not before the
     first operation).
2. **Trend card**: `LineChart` of the subject's monthly amounts.
   * Mese: the 12 month periods ending with the shown month; the shown month is highlighted
     with a dot; for a category the average as a dashed reference line. Months before the first operation are
     left out of the average.
   * Anno: the twelve month periods of the year; months after today are not drawn.
   * A tag with both types draws two lines (income green, expense red).
3. **Breakdown card**:
   * Top-level category: by subcategory (operations on the main category itself count under its
     own name), bar + percentage + amount, tap opens the detail of that subcategory. Hidden when
     everything is on the main category.
   * Subcategory: none.
   * Tag: by top-level category, per type, tap opens that category's detail.
4. **Operations card**: the subject's operations in the period, newest first, grouped by day as in
   the other lists, tap opens the operation.

## Report tab (`ReportTab`, built from today's `SummaryTab`, which is removed)

* App bar: the year with arrows, as today in Riassunto (`HomeShell.year`).
* **Year card** at the top:
  * "Anno 2026", chip "In guadagno" (green, trending up icon) or "In perdita" (red, trending down
    icon); zero counts as gain.
  * The year's net (signed, coloured) in large type, income and expense totals below.
  * A coloured left border (green / red).
  * **Accumulated savings line**: for each month period of the year up to today, income − expense
    summed from the start of the year. A dashed line at zero. One-line caption explaining it.
  * Tap → Riepilogo tab in Anno mode on that year.
* **Month cards**, latest first, as today in Riassunto, but:
  * no "N operazioni" line;
  * the Saldo line is green / red like Riepilogo;
  * a chevron on the right;
  * tap → Riepilogo tab in Mese mode on that month.
* Nothing else: the old month report cards and "Rapporto completo" are removed.

## Removed

* Tab Riassunto (`SummaryTab`), old `ReportTab` cards, `FullReportScreen`, `ReportKind`, `RangeKind`,
  `dailySeries`, `dailyBalance`, `_monthly`.
* Widgets left without users: `CategoryBreakdown`, `HBars`. `SectionCard` stays (used by other
  screens) but loses `onMore` ("Rapporto completo").
* ARB keys left without users, from both files (e.g. `tabSummary`, `reportOperations`,
  `reportBalance`, `reportCategoriesInPeriod`, `reportTags`, `fullReport`, `expensesByCategory`,
  `incomeByCategory`, `tagsExpenses`, `week`, `periodStart`, `periodEnd`, `addTagsHint`,
  `yearTotals`, `mostSpentOn`, `operationsCount` if unused). Checked key by key while removing.
* The daily operations and daily account balance charts are dropped on purpose; the current
  account balances stay in the bottom strip.

## Shared pieces

* `lib/stats.dart` (new, pure functions on `Data`, unit-tested): `statYear`, the month periods of
  a year up to today, the last 12 month periods ending with one, monthly amounts for a subject,
  accumulated net, average per month, breakdown by subcategory, breakdown of a tag by category.
  All of them use `statOps` (today is the limit, transfers excluded when the setting says so).
* `LineChart` gains optional `slots` (number of x positions, so a partial year is not stretched),
  `highlight` (index drawn with a dot) and `reference` (value drawn as a dashed line; the fill goes
  to it instead of the bottom).
* Riepilogo rows and detail breakdown rows share one row widget (avatar, bar + percentage,
  amount, chevron).

## Texts (both ARB files)

New, Italian / English (final wording checked in review):

* `tags` Etichette / Tags (section title).
* `yearGain` In guadagno / In profit, `yearLoss` In perdita / At a loss.
* `savingsTrendCaption`: "Entrate meno uscite dall'inizio dell'anno: sopra lo zero stai
  risparmiando." / "Income minus expenses since the start of the year: above zero you are saving."
* `monthlyAverage` Media al mese / Monthly average, `vsAverage` Rispetto alla media / Compared with
  the average, `shareOfTotal` Sul totale / Share of total, `subcategories` Sottocategorie /
  Subcategories, `byCategory` Per categoria / By category, `trendLast12` Ultimi 12 mesi / Last 12
  months, `trendByMonth` Mese per mese / Month by month.

Existing keys are reused where they fit (`incomes`, `expenses`, `balance`, `noData`,
`tabOverview`, `tabReports`, `yearTitle`, `month` / `year` for the selector, `total`).

## Docs

`MECHANICS.md`: tabs list, "Today is the limit" and month picker lines, the Reports paragraph
(rewritten for Riepilogo month/year, detail page, Report trend), the year period rule.

## Testing

* `test/stats_test.dart`: `statYear` with first day 1 and 15; year months stop at today; last 12
  months cross a year boundary; monthly amounts for a main category include its subcategories,
  for a subcategory only its own; accumulated net; average ignores months before the first
  operation; tag breakdown by category; future operations and excluded transfers not counted.
* Widget tests: Riepilogo in Anno mode shows the year total and the percentage text; tapping a
  category opens the detail page with its subcategories; the Report year card shows "In perdita"
  for a negative year; tapping a month card calls back with that month.
* `flutter analyze` clean for the touched files, `flutter test` green, then a debug build on the
  emulator to look at the three screens.
