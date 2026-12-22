import 'package:flutter/material.dart';

import '../format.dart';
import '../l10n/l10n.dart';
import '../model.dart';
import '../state.dart';
import '../stats.dart';
import '../theme.dart';
import '../widgets.dart';
import 'forms.dart';
import 'stats_detail.dart';

/// Operazioni: the month's operations up to today, grouped by day (future ones are "programmate").
class OperationsTab extends StatelessWidget {
  final AppState state;
  const OperationsTab({super.key, required this.state});
  @override
  Widget build(BuildContext context) {
    final d = state.data;
    final f = state.homeFilter;
    final ops = d.listedOps(f, state.month);
    if (ops.isEmpty) {
      return ListView(children: [
        EmptyState(
          icon: Icons.waving_hand_outlined,
          text: f.active ? context.l10n.noOperationsMatchFilter : context.l10n.welcomeAddOperation,
        ),
      ]);
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        if (f.active)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(children: [
              Icon(Icons.filter_alt, size: 18, color: accentOf(context)),
              const SizedBox(width: 6),
              Expanded(child: Text(context.l10n.filterActive, style: TextStyle(color: accentOf(context)))),
              TextButton(onPressed: () {
                f.clear();
                state.save();
              }, child: Text(context.l10n.clear)),
            ]),
          ),
        ...groupedOps(context, d, ops, onTap: (o) => openOperation(context, state, o)),
      ],
    );
  }
}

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
              side: type,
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

Widget _figure(IconData icon, String label, String value, Color c) => Expanded(
      child: Column(children: [
        Icon(icon, color: c, size: 20),
        Text(label, style: const TextStyle(fontSize: 12)),
        FittedBox(child: Text(value, style: TextStyle(fontWeight: FontWeight.w700, color: c))),
      ]),
    );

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
