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
    final d = s.statData;
    final cs = Theme.of(context).colorScheme;
    final cur = d.settings.currency;
    final fd = d.settings.firstDayOfMonth;
    final byYear = s.summaryByYear;
    final p = byYear ? s.year : s.month;
    final months = byYear ? yearMonths(s.shownYear, fd, today()) : last12Months(p, fd);
    final labels = byYear ? monthsShort : [for (final m in months) monthsShort[m.start.month - 1]];
    final types = subject.isTag ? const [OpType.expense, OpType.income] : [d.subjectSide(subject, p)];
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

    // How much [total] is above or below [base], in percent: green when it is good news.
    Widget difference(int total, int base, OpType t) {
      final diff = (total - base) / base * 100;
      final good = t == OpType.expense ? diff <= 0 : diff >= 0;
      return Text('${diff > 0 ? '+' : ''}${fmtPercent(diff)}', style: bold.copyWith(color: good ? incomeColor : expenseColor));
    }

    // Header: a category shows its total, share and averages; a tag its amounts and net.
    final header = <Widget>[];
    int? average;
    if (!subject.isTag) {
      final t = types.single;
      final total = d.isNetted(subject) ? (inc - exp).abs() : (t == OpType.income ? inc : exp);
      final (ti, te) = d.totals(p);
      final typeTotal = t == OpType.income ? ti : te;
      // A netted subcategory can outweigh, or be on the other side of, its main category, whose
      // balance is what the period's total counts: then it has no share of it.
      final root = StatSubject.category(d.rootCategory(subject.category), t);
      final hasShare = typeTotal > 0 && total <= typeTotal && d.subjectSide(root, p) == t;
      final avg = d.monthlyAverage(amounts[t]!, months);
      average = avg;
      final lastYear = byYear ? d.previousYearAmount(subject, t, s.shownYear) : 0;
      header.addAll([
        Row(children: [
          categoryAvatar(d, subject.category, size: 40),
          const SizedBox(width: 12),
          Expanded(child: Text(fmtMoney(total, cur), style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: amountColor(t)))),
        ]),
        const SizedBox(height: 8),
        if (hasShare) kv(l.shareOfTotal, Text(fmtPercent(total / typeTotal * 100), style: bold)),
        kv(l.monthlyAverage, sideAmountText(avg, t, cur)),
        if (!byYear && avg > 0) kv(l.vsAverage, difference(total, avg, t)),
        if (byYear && lastYear > 0) kv(l.vsLastYear, difference(total, lastYear, t)),
      ]);
    } else {
      final net = inc - exp;
      header.addAll([
        if (exp > 0) kv(l.expenses, Text(fmtMoney(exp, cur), style: bold.copyWith(color: expenseColor))),
        if (inc > 0) kv(l.incomes, Text(fmtMoney(inc, cur), style: bold.copyWith(color: incomeColor))),
        kv(l.balance, Text(signedMoney(net, cur), style: bold.copyWith(color: net > 0 ? incomeColor : (net < 0 ? expenseColor : accentOf(context))))),
      ]);
    }

    Widget breakdown(OpType t, String title) {
      final rows = d.subjectBreakdown(subject, t, p);
      // rows on the other side (negative) are not part of the shares
      final total = rows.fold<int>(0, (a, e) => e.$2 > 0 ? a + e.$2 : a);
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
              side: t,
              total: total,
              currency: cur,
              // the main category's own row: what is in none of its subcategories
              onTap: () => openStatsDetail(
                  context, s, !subject.isTag && cat != null && cat == subject.category ? StatSubject.direct(cat, t) : StatSubject.category(cat, t)),
            ),
          const SizedBox(height: 6),
        ]),
      );
    }

    final breakdowns = <Widget>[];
    final c = d.category(subject.category);
    if (!subject.isTag && c != null && c.parent == null) {
      if (d.subjectBreakdown(subject, types.single, p).any((r) => r.$1 != subject.category)) {
        breakdowns.add(breakdown(types.single, l.subcategories));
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
        title: Text(subject.isTag
            ? '#${subject.tag}'
            : (subject.directOnly ? l.withoutSubcategory(d.categoryName(subject.category)) : d.categoryName(subject.category))),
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
      body: Column(children: [
        FilterBanner(state: s),
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 32), children: [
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
                  // the average, or zero when a netted category has months on the other side
                  reference: !byYear && average != null && average > 0
                      ? average
                      : (lines.any((t) => amounts[t]!.any((v) => v < 0)) ? 0 : null),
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
        ])),
      ]),
    );
  }
}
