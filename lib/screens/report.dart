import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../format.dart';
import '../l10n/l10n.dart';
import '../model.dart';
import '../report_charts.dart';
import '../state.dart';
import '../stats.dart';
import '../theme.dart';
import '../widgets.dart';
import 'stats_detail.dart';

const _titleStyle = TextStyle(fontSize: 16, fontWeight: FontWeight.w600);

/// What the cash-flow card shows instead of the overview: a category, or the merged ones.
class _Focus {
  final OpType side;
  final int? category; // ignored when [other]
  final bool other;
  const _Focus(this.side, this.category, {this.other = false});
}

/// Report: charts of the month or year shown by Riepilogo.
class ReportTab extends StatefulWidget {
  final AppState state;
  const ReportTab({super.key, required this.state});
  @override
  State<ReportTab> createState() => _ReportTabState();
}

class _ReportTabState extends State<ReportTab> {
  _Focus? _focus;

  AppState get s => widget.state;
  Data get d => s.statData;
  String get cur => d.settings.currency;
  Period get p => s.summaryByYear ? s.year : s.month;

  FlowNode? _otherNode(CashFlow flow, OpType side) =>
      (side == OpType.expense ? flow.right : flow.left).where((n) => n.kind == FlowKind.other).firstOrNull;

  /// The focus lasts as long as it has an amount in the period shown.
  bool _stillThere(_Focus f, CashFlow flow) =>
      f.other ? _otherNode(flow, f.side) != null : d.byCategory(p, f.side).any((e) => e.$1 == f.category);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final flow = d.cashFlow(p);
    if (_focus != null && !_stillThere(_focus!, flow)) _focus = null;
    final cards = [
      _balance(context),
      if (!flow.isEmpty) _cashFlow(context, flow),
      ?_expenses(context),
      if (!flow.isEmpty) ?_deviations(context),
    ];
    return ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 96), children: [
      SegmentedButton<bool>(
        segments: [ButtonSegment(value: false, label: Text(l.month)), ButtonSegment(value: true, label: Text(l.year))],
        selected: {s.summaryByYear},
        onSelectionChanged: (v) {
          _focus = null;
          s.setSummaryByYear(v.first);
        },
      ),
      for (final c in cards) ...[const SizedBox(height: 12), c],
    ]);
  }

  Widget _card(List<Widget> children) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      );

  // ------------------------------------------------------------------ balance

  Widget _balance(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final (inc, exp) = d.totals(p);
    final title = Text(l.reportBalance, style: _titleStyle);
    if (inc == 0 && exp == 0) {
      return _card([title, const SizedBox(height: 12), Text(l.noData, style: TextStyle(color: cs.onSurfaceVariant))]);
    }
    final largest = math.max(inc, exp);
    TableRow bar(String label, int amount, Color color) => TableRow(children: [
          Text(label, maxLines: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                height: 16,
                color: cs.surfaceContainerHighest,
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: amount / largest,
                  heightFactor: 1,
                  child: DecoratedBox(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8))),
                ),
              ),
            ),
          ),
          Text(fmtMoney(amount, cur), maxLines: 1, textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.w700, color: color)),
        ]);

    final diff = fmtMoney((inc - exp).abs(), cur);
    final String text;
    if (inc >= exp) {
      text = inc == 0 ? l.balanceSaved(diff) : l.balanceSavedShare(diff, fmtPercent((inc - exp) / inc * 100));
    } else {
      text = inc == 0 ? l.balanceDeficit(diff) : l.balanceDeficitShare(diff, fmtPercent((exp - inc) / inc * 100));
    }
    final color = inc >= exp ? incomeColor : expenseColor;
    return _card([
      title,
      const SizedBox(height: 8),
      Table(
        columnWidths: const {0: IntrinsicColumnWidth(), 1: FlexColumnWidth(), 2: IntrinsicColumnWidth()},
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [bar(l.incomes, inc, incomeColor), bar(l.expenses, exp, expenseColor)],
      ),
      const SizedBox(height: 10),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
        child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600)),
      ),
    ]);
  }

  // ---------------------------------------------------------------- cash flow

  void _openDetail(int? category, OpType side, {bool direct = false}) => openStatsDetail(
      context, s, direct && category != null ? StatSubject.direct(category, side) : StatSubject.category(category, side));

  FlowItem _item(FlowNode n, {FlowTap tap = FlowTap.none, VoidCallback? onTap}) {
    final l = context.l10n;
    final (name, color) = switch (n.kind) {
      FlowKind.category => (d.categoryName(n.category), Color(d.categoryColor(n.category))),
      FlowKind.other => (l.otherCategories, Theme.of(context).colorScheme.outline),
      FlowKind.savings => (l.flowSavings, incomeColor),
      FlowKind.fromSavings => (l.flowFromSavings, expenseColor),
    };
    return FlowItem(name: name, amount: fmtMoney(n.amount, cur), value: n.amount, color: color, parts: n.parts, tap: tap, onTap: onTap);
  }

  /// A category or "other" node that drills down, or opens the detail page when there is
  /// nothing below it.
  FlowItem _mainItem(FlowNode n, OpType side) {
    void focus(_Focus f) => setState(() => _focus = f);
    if (n.kind == FlowKind.other) return _item(n, tap: FlowTap.drill, onTap: () => focus(_Focus(side, null, other: true)));
    if (n.kind != FlowKind.category) return _item(n);
    if (n.hasSubcategories) return _item(n, tap: FlowTap.drill, onTap: () => focus(_Focus(side, n.category)));
    return _item(n, tap: FlowTap.detail, onTap: () => _openDetail(n.category, side));
  }

  Widget _cashFlow(BuildContext context, CashFlow flow) {
    final f = _focus;
    return _card([
      Text(context.l10n.cashFlow, style: _titleStyle),
      const SizedBox(height: 12),
      AnimatedSize(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
          child: KeyedSubtree(
            key: ValueKey(f == null ? null : (f.side, f.category, f.other)),
            child: f == null ? _overview(context, flow) : _drill(context, flow, f),
          ),
        ),
      ),
    ]);
  }

  Widget _overview(BuildContext context, CashFlow flow) {
    final l = context.l10n;
    final style = TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant);
    Widget legend(IconData icon, String text) => Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 14, color: accentOf(context)),
          const SizedBox(width: 3),
          Flexible(child: Text(text, style: style)),
        ]);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      FlowChart(
        left: [for (final n in flow.left) _mainItem(n, OpType.income)],
        right: [for (final n in flow.right) _mainItem(n, OpType.expense)],
      ),
      const SizedBox(height: 12),
      Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
        legend(Icons.chevron_right, l.legendOpensSubcategories),
        Text(' · ', style: style),
        legend(Icons.north_east, l.legendOpensDetails),
      ]),
    ]);
  }

  Widget _drill(BuildContext context, CashFlow flow, _Focus f) {
    final l = context.l10n;
    final name = f.other ? l.otherCategories : d.categoryName(f.category);
    final CashFlow drill;
    final FlowItem Function(FlowNode) item;
    if (f.other) {
      drill = d.otherFlow(_otherNode(flow, f.side)!, f.side, p);
      item = (n) => n.kind == FlowKind.other ? _item(n) : _mainItem(n, f.side);
    } else {
      drill = d.categoryFlow(f.category, f.side, p);
      item = (n) => n.category == f.category && !n.direct
          ? _item(n)
          : _item(n, tap: FlowTap.detail, onTap: () => _openDetail(n.category, f.side, direct: n.direct));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Wrap(spacing: 10, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
        ActionChip(
          avatar: Icon(Icons.chevron_left, size: 18, color: accentOf(context)),
          label: Text(l.allCategories),
          onPressed: () => setState(() => _focus = null),
        ),
        Text('${f.side == OpType.expense ? l.expenses : l.incomes} › $name', style: const TextStyle(fontWeight: FontWeight.w600)),
      ]),
      const SizedBox(height: 12),
      FlowChart(
        left: [for (final n in drill.left) item(n)],
        right: [for (final n in drill.right) item(n)],
        colorFromLeft: f.side == OpType.income,
        flowHeight: 150,
      ),
      if (!f.other) ...[
        const SizedBox(height: 12),
        const Divider(),
        InkWell(
          onTap: () => _openDetail(f.category, f.side),
          child: Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Row(children: [
              Expanded(child: Text(l.detailsOf(name), style: TextStyle(color: accentOf(context), fontWeight: FontWeight.w600))),
              Icon(Icons.chevron_right, color: accentOf(context)),
            ]),
          ),
        ),
      ],
    ]);
  }

  // --------------------------------------------------- expenses by category

  /// Null when no column has data.
  Widget? _expenses(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final fd = d.settings.firstDayOfMonth;
    final byYear = s.summaryByYear;
    final years = byYear ? d.reportYears(s.shownYear) : const <int>[];
    final periods = byYear ? [for (final y in years) statYear(y, fd)] : last12Months(p, fd);
    final cols = d.expenseColumns(periods);
    if (cols.isEmpty) return null;
    final first = d.firstOperationDate();
    final selected = byYear ? years.indexOf(s.shownYear) : periods.length - 1;
    final f = _focus;
    final focused = f != null && !f.other && f.side == OpType.expense ? cols.categories.indexOf(f.category) : -1;
    final colors = [for (final c in cols.categories) Color(d.categoryColor(c)), if (cols.hasOther) cs.outline];
    final names = [for (final c in cols.categories) d.categoryName(c), if (cols.hasOther) l.otherCategories];
    final small = TextStyle(fontSize: 12, color: cs.onSurfaceVariant);
    return _card([
      Text(l.expensesByCategory, style: _titleStyle),
      Text(byYear ? l.yearByYear : l.trendLast12, style: small),
      const SizedBox(height: 12),
      StackedColumns(
        values: cols.values,
        colors: colors,
        labels: byYear ? [for (final y in years) '$y'] : [for (final m in periods) monthsShort[m.start.month - 1][0].toUpperCase()],
        selected: selected < 0 ? null : selected,
        dimmedExcept: focused < 0 ? null : focused,
        canTap: (i) => first != null && !periods[i].end.isBefore(first),
        onTap: (i) => byYear ? s.shiftYear(years[i] - s.shownYear) : s.showMonth(periods[i].start),
      ),
      const SizedBox(height: 12),
      Wrap(spacing: 12, runSpacing: 4, children: [
        for (var i = 0; i < names.length; i++)
          Row(mainAxisSize: MainAxisSize.min, children: [
            Dot(colors[i], size: 8),
            const SizedBox(width: 5),
            Flexible(child: Text(names[i], maxLines: 1, overflow: TextOverflow.ellipsis, style: small)),
          ]),
      ]),
    ]);
  }

  // --------------------------------------------------------------- deviations

  /// Null when there is nothing earlier to compare with.
  Widget? _deviations(BuildContext context) {
    final l = context.l10n;
    final cs = Theme.of(context).colorScheme;
    final byYear = s.summaryByYear;
    // in the first month the average is the month itself
    if (!byYear && !p.hasPreviousFrom(d.firstStatDate())) return null;
    final rows = d.expenseDeviations(p, year: byYear ? s.shownYear : null);
    if (rows.isEmpty) return null;
    final largest = rows.map((r) => r.$3.abs()).reduce(math.max);
    final full = largest == 0 ? 1.0 : math.min(largest, 100.0);

    Widget row(int? cat, double value) {
      final percent = value.abs() < 0.5 ? 0.0 : value; // what the label rounds to
      final color = percent > 0 ? expenseColor : (percent < 0 ? incomeColor : cs.onSurfaceVariant);
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          SizedBox(width: 84, child: Text(d.categoryName(cat), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13))),
          const SizedBox(width: 8),
          Expanded(
            child: LayoutBuilder(builder: (_, box) {
              final half = box.maxWidth / 2;
              final width = math.min(percent.abs() / full, 1.0) * half;
              return SizedBox(
                height: 18,
                child: Stack(children: [
                  Positioned(
                    left: percent < 0 ? half - width : half,
                    width: width,
                    top: 4,
                    height: 10,
                    child: DecoratedBox(decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
                  ),
                  Positioned(left: half - 0.5, width: 1, top: 0, bottom: 0, child: ColoredBox(color: cs.outlineVariant)),
                ]),
              );
            }),
          ),
          SizedBox(
            width: 70,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (percent != 0) Icon(percent > 0 ? Icons.arrow_drop_up : Icons.arrow_drop_down, size: 20, color: color),
                Text('${percent > 0 ? '+' : ''}${fmtPercent(percent)}', style: TextStyle(fontWeight: FontWeight.w600, color: color)),
              ]),
            ),
          ),
        ]),
      );
    }

    return _card([
      Text(byYear ? l.changeFromYear('${s.shownYear - 1}') : l.deviationFromAverage, style: _titleStyle),
      const SizedBox(height: 8),
      for (final (cat, _, percent) in rows) row(cat, percent),
      const SizedBox(height: 6),
      Text(byYear ? l.deviationYearCaption : l.deviationMonthCaption, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
    ]);
  }
}
