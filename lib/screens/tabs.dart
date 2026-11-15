import 'package:flutter/material.dart';

import '../format.dart';
import '../l10n/l10n.dart';
import '../model.dart';
import '../state.dart';
import '../theme.dart';
import '../widgets.dart';
import 'forms.dart';

/// Operazioni: the month's operations up to today, grouped by day (future ones are "programmate").
class OperationsTab extends StatelessWidget {
  final AppState state;
  const OperationsTab({super.key, required this.state});
  @override
  Widget build(BuildContext context) {
    final d = state.data;
    final p = state.month;
    final now = today();
    final f = state.homeFilter;
    final ops = d.filtered(f, until: now).where((o) => p.contains(o.date)).toList();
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

/// Anteprima: the month by category (expenses and incomes), each expandable to its operations.
class ReviewTab extends StatelessWidget {
  final AppState state;
  const ReviewTab({super.key, required this.state});
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = state.data;
    final p = state.month;
    final cur = d.settings.currency;
    final cs = Theme.of(context).colorScheme;
    final (inc, exp) = d.totals(p);
    Widget section(OpType type, String title) {
      final rows = d.byCategory(p, type);
      final total = rows.fold<int>(0, (s, e) => s + e.$2);
      return Card(
        clipBehavior: Clip.antiAlias,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
            child: Row(children: [
              Icon(type == OpType.expense ? Icons.arrow_downward : Icons.arrow_upward, color: amountColor(type), size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
              Text(fmtMoney(total, cur), style: TextStyle(fontWeight: FontWeight.w700, color: amountColor(type))),
            ]),
          ),
          if (rows.isEmpty) Padding(padding: const EdgeInsets.all(16), child: Text(l.noData, style: TextStyle(color: cs.onSurfaceVariant))),
          for (final (cat, amount) in rows)
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                leading: categoryAvatar(d, cat, size: 38),
                title: Text(d.categoryName(cat)),
                subtitle: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(value: total == 0 ? 0 : amount / total, minHeight: 5, color: Color(d.categoryColor(cat)), backgroundColor: cs.surfaceContainerHighest),
                ),
                trailing: Text(fmtMoney(amount, cur), style: const TextStyle(fontWeight: FontWeight.w600)),
                children: [
                  for (final o in d.statOps().where((o) => o.type == type && p.contains(o.date) && d.rootCategory(o.category) == cat))
                    OpTile(data: d, op: o, showDate: true, onTap: () => openOperation(context, state, o)),
                ],
              ),
            ),
          const SizedBox(height: 6),
        ]),
      );
    }

    return ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 96), children: [
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            _figure(Icons.arrow_upward, l.incomes, inc, incomeColor, cur),
            _figure(Icons.arrow_downward, l.expenses, exp, expenseColor, cur),
            _figure(Icons.functions, l.balance, inc - exp, accentOf(context), cur),
          ]),
        ),
      ),
      const SizedBox(height: 12),
      section(OpType.expense, l.expenses),
      const SizedBox(height: 12),
      section(OpType.income, l.incomes),
    ]);
  }
}

Widget _figure(IconData icon, String label, int v, Color c, String cur) => Expanded(
      child: Column(children: [
        Icon(icon, color: c, size: 20),
        Text(label, style: const TextStyle(fontSize: 12)),
        FittedBox(child: Text(fmtMoney(v, cur), style: TextStyle(fontWeight: FontWeight.w700, color: c))),
      ]),
    );

/// Riassunto: one card per month of the year (latest first).
class SummaryTab extends StatelessWidget {
  final AppState state;
  final int year;
  const SummaryTab({super.key, required this.state, required this.year});
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = state.data;
    final cur = d.settings.currency;
    final now = today();
    final cs = Theme.of(context).colorScheme;
    final fd = d.settings.firstDayOfMonth;
    final lastMonth = year == now.year ? monthPeriod(now, fd).start.month : 12;
    final yp = yearPeriod(year);
    final (yi, ye) = d.totals(yp);
    final cards = <Widget>[
      Card(
        color: brandGreen,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            Text(l.yearTitle('$year'), style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 4),
            Text(signedMoney(yi - ye, cur), style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(l.yearTotals(fmtMoney(yi, cur), fmtMoney(ye, cur)), style: const TextStyle(color: Colors.white, fontSize: 13)),
          ]),
        ),
      ),
    ];
    for (var m = lastMonth; m >= 1; m--) {
      final p = monthPeriod(DateTime(year, m, fd), fd);
      final (inc, exp) = d.totals(p);
      final count = d.statOps().where((o) => p.contains(o.date)).length;
      final cats = d.byCategory(p, OpType.expense);
      cards.add(Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(monthYear(p.start), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                _line(Icons.arrow_upward, fmtMoney(inc, cur), incomeColor),
                _line(Icons.arrow_downward, fmtMoney(exp, cur), expenseColor),
                _line(Icons.functions, signedMoney(inc - exp, cur), cs.onSurface),
                const SizedBox(height: 6),
                Text(l.operationsCount(count), style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5)),
                if (cats.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(children: [
                    Text(l.mostSpentOn, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12.5)),
                    categoryAvatar(d, cats.first.$1, size: 20),
                    const SizedBox(width: 6),
                    Flexible(child: Text(d.categoryName(cats.first.$1), overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
                  ]),
                ],
              ]),
            ),
            DonutChart(size: 96, stroke: 14, parts: [for (final e in cats) (Color(d.categoryColor(e.$1)), e.$2)]),
          ]),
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

enum ReportKind { operations, balance, categories, categoriesInPeriod, tags }

extension ReportKindX on ReportKind {
  String title(AppLocalizations l) => switch (this) {
        ReportKind.operations => l.reportOperations,
        ReportKind.balance => l.reportBalance,
        ReportKind.categories => l.categories,
        ReportKind.categoriesInPeriod => l.reportCategoriesInPeriod,
        ReportKind.tags => l.reportTags,
      };
}

/// Daily income and expense for a period.
(List<int>, List<int>, List<String>) dailySeries(Data d, Period p) {
  final n = p.days;
  final inc = List.filled(n, 0), exp = List.filled(n, 0);
  for (final o in d.statOps()) {
    if (p.contains(o.date)) {
      final i = o.date.difference(p.start).inDays;
      if (o.type == OpType.income) inc[i] += o.amountCents; else exp[i] += o.amountCents;
    }
  }
  final labels = [for (var i = 0; i < n; i++) '${p.start.add(Duration(days: i)).day}'];
  return (inc, exp, labels);
}

/// Balance of the included accounts at the end of each day of the period. Operations after
/// today are not counted, so the line stays flat after today.
List<int> dailyBalance(Data d, Period p) {
  final now = today();
  final before = p.start.subtract(const Duration(days: 1));
  var b = d.accounts.where((a) => a.included).fold<int>(0, (s, a) => s + d.accountBalance(a.id, at: before));
  final inc = d.includedAccounts;
  final out = <int>[];
  for (var i = 0; i < p.days; i++) {
    final day = p.start.add(Duration(days: i));
    if (day.isAfter(now)) {
      out.add(b);
      continue;
    }
    for (final a in d.accounts.where((a) => a.included && a.openingDate == day)) {
      b += a.openingCents;
    }
    for (final o in d.operations) {
      if (o.date == day && inc.contains(o.account)) b += o.signed;
    }
    out.add(b);
  }
  return out;
}

/// Report: cards with charts for the month; "Rapporto completo" opens a bigger version.
class ReportTab extends StatelessWidget {
  final AppState state;
  final void Function(ReportKind) onFull;
  const ReportTab({super.key, required this.state, required this.onFull});
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = state.data;
    final p = state.month;
    final cur = d.settings.currency;
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final (inc, exp, labels) = dailySeries(d, p);
    final legend = Row(mainAxisSize: MainAxisSize.min, children: [
      const Dot(incomeColor, size: 8), const SizedBox(width: 4), Text(l.incomes, style: const TextStyle(fontSize: 12)), const SizedBox(width: 10),
      const Dot(expenseColor, size: 8), const SizedBox(width: 4), Text(l.expenses, style: const TextStyle(fontSize: 12)),
    ]);
    final cards = <Widget>[
      SectionCard(
        title: ReportKind.operations.title(l),
        trailing: legend,
        onMore: () => onFull(ReportKind.operations),
        child: LineChart(series: [(incomeColor, inc), (expenseColor, exp)], xLabels: labels, currency: cur),
      ),
      SectionCard(
        title: ReportKind.balance.title(l),
        onMore: () => onFull(ReportKind.balance),
        child: LineChart(series: [(transferColor, dailyBalance(d, p))], xLabels: labels, currency: cur),
      ),
      SectionCard(title: l.expensesByCategory, onMore: () => onFull(ReportKind.categories), child: CategoryBreakdown(data: d, rows: d.byCategory(p, OpType.expense), donut: 110)),
      SectionCard(title: l.incomeByCategory, onMore: () => onFull(ReportKind.categories), child: CategoryBreakdown(data: d, rows: d.byCategory(p, OpType.income), donut: 110)),
      SectionCard(
        title: ReportKind.categoriesInPeriod.title(l),
        onMore: () => onFull(ReportKind.categoriesInPeriod),
        child: HBars(currency: cur, rows: [for (final e in d.byCategory(p, OpType.expense).take(6)) (d.categoryName(e.$1), Color(d.categoryColor(e.$1)), e.$2)]),
      ),
      SectionCard(
        title: l.tagsExpenses,
        onMore: () => onFull(ReportKind.tags),
        child: HBars(currency: cur, rows: [for (final e in d.byTag(p, OpType.expense).take(6)) ('#${e.$1}', accentOf(context), e.$2)]),
      ),
    ];
    if (!wide) {
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
        itemCount: cards.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, i) => cards[i],
      );
    }
    return ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 96), children: [
      for (var i = 0; i < cards.length; i += 2)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: cards[i]),
              const SizedBox(width: 12),
              Expanded(child: i + 1 < cards.length ? cards[i + 1] : const SizedBox()),
            ]),
          ),
        ),
    ]);
  }
}

enum RangeKind { week, month, year }

/// Full report with its own period: settimana / mese / anno, and a table.
class FullReportScreen extends StatefulWidget {
  final AppState state;
  final ReportKind kind;
  const FullReportScreen({super.key, required this.state, required this.kind});
  @override
  State<FullReportScreen> createState() => _FullReportScreenState();
}

class _FullReportScreenState extends State<FullReportScreen> {
  RangeKind range = RangeKind.month;
  late DateTime anchor = widget.state.cursor;
  OpType type = OpType.expense;

  Period get period {
    final d = widget.state.data;
    switch (range) {
      case RangeKind.week:
        final start = anchor.subtract(Duration(days: anchor.weekday - 1));
        return Period(start, start.add(const Duration(days: 6)));
      case RangeKind.month:
        return monthPeriod(anchor, d.settings.firstDayOfMonth);
      case RangeKind.year:
        return yearPeriod(anchor.year);
    }
  }

  void shift(int dir) => setState(() {
        if (dir > 0 && !period.hasNextUpTo(today())) return;
        if (dir < 0 && !period.hasPreviousFrom(widget.state.data.firstOperationDate())) return;
        anchor = switch (range) {
          RangeKind.week => anchor.add(Duration(days: 7 * dir)),
          RangeKind.month => dir > 0 ? period.end.add(const Duration(days: 1)) : period.start.subtract(const Duration(days: 1)),
          RangeKind.year => DateTime(anchor.year + dir, anchor.month, 1),
        };
      });

  String get title {
    final p = period;
    return switch (range) {
      RangeKind.week => '${fmtDate(p.start)} → ${fmtDate(p.end)}',
      RangeKind.month => monthTitle(p.start, p.end),
      RangeKind.year => '${p.start.year}',
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final d = widget.state.data;
    final cur = d.settings.currency;
    final p = period;
    final cs = Theme.of(context).colorScheme;
    Widget content;
    switch (widget.kind) {
      case ReportKind.operations:
        final (inc, exp, labels) = range == RangeKind.year ? _monthly(d, p) : dailySeries(d, p);
        final ti = inc.fold<int>(0, (a, b) => a + b), te = exp.fold<int>(0, (a, b) => a + b);
        content = Column(children: [
          LineChart(series: [(incomeColor, inc), (expenseColor, exp)], xLabels: labels, currency: cur, height: 260),
          const SizedBox(height: 12),
          _table([(l.incomes, fmtMoney(ti, cur)), (l.expenses, fmtMoney(te, cur)), (l.balance, signedMoney(ti - te, cur))]),
        ]);
      case ReportKind.balance:
        final values = dailyBalance(d, p);
        final labels = [for (var i = 0; i < p.days; i++) '${p.start.add(Duration(days: i)).day}'];
        content = Column(children: [
          LineChart(series: [(transferColor, values)], xLabels: labels, currency: cur, height: 260),
          const SizedBox(height: 12),
          _table([
            (l.periodStart, signedMoney(values.isEmpty ? 0 : values.first, cur)),
            (l.periodEnd, signedMoney(values.isEmpty ? 0 : values.last, cur)),
            for (final a in d.accounts.where((a) => a.included))
              (a.name, signedMoney(d.accountBalance(a.id, at: p.end.isAfter(today()) ? today() : p.end), cur)),
          ]),
        ]);
      case ReportKind.categories:
      case ReportKind.categoriesInPeriod:
        final rows = d.byCategory(p, type);
        final total = rows.fold<int>(0, (s, e) => s + e.$2);
        content = Column(children: [
          _typeSwitch(),
          const SizedBox(height: 12),
          if (widget.kind == ReportKind.categories)
            CategoryBreakdown(data: d, rows: rows, donut: 160, maxRows: 8)
          else
            HBars(currency: cur, rows: [for (final e in rows) (d.categoryName(e.$1), Color(d.categoryColor(e.$1)), e.$2)]),
          const SizedBox(height: 12),
          _table([for (final e in rows) ('${d.categoryName(e.$1)}  ${total == 0 ? '' : '(${fmtPercent(e.$2 / total * 100, digits: 1)})'}', fmtMoney(e.$2, cur))]),
        ]);
      case ReportKind.tags:
        final rows = d.byTag(p, type);
        content = Column(children: [
          _typeSwitch(),
          const SizedBox(height: 12),
          HBars(currency: cur, rows: [for (final e in rows) ('#${e.$1}', accentOf(context), e.$2)]),
          if (rows.isEmpty) Text(l.addTagsHint, style: TextStyle(color: cs.onSurfaceVariant)),
        ]);
    }
    return Scaffold(
      appBar: AppBar(title: Text(widget.kind.title(l))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        SegmentedButton<RangeKind>(
          segments: [
            ButtonSegment(value: RangeKind.week, label: Text(l.week)),
            ButtonSegment(value: RangeKind.month, label: Text(l.month)),
            ButtonSegment(value: RangeKind.year, label: Text(l.year)),
          ],
          selected: {range},
          onSelectionChanged: (s) => setState(() => range = s.first),
        ),
        Center(
          child: PeriodBar(
            title: title,
            onPrev: p.hasPreviousFrom(d.firstOperationDate()) ? () => shift(-1) : null,
            onNext: p.hasNextUpTo(today()) ? () => shift(1) : null,
          ),
        ),
        Card(child: Padding(padding: const EdgeInsets.all(16), child: content)),
      ]),
    );
  }

  Widget _typeSwitch() => SegmentedButton<OpType>(
        segments: [
          ButtonSegment(value: OpType.expense, label: Text(context.l10n.expenses)),
          ButtonSegment(value: OpType.income, label: Text(context.l10n.incomes)),
        ],
        selected: {type},
        onSelectionChanged: (s) => setState(() => type = s.first),
      );

  Widget _table(List<(String, String)> rows) => Column(children: [
        for (final (a, b) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(children: [Expanded(child: Text(a)), Text(b, style: const TextStyle(fontWeight: FontWeight.w600))]),
          ),
      ]);

  (List<int>, List<int>, List<String>) _monthly(Data d, Period p) {
    final inc = List.filled(12, 0), exp = List.filled(12, 0);
    for (final o in d.statOps()) {
      if (p.contains(o.date)) {
        if (o.type == OpType.income) inc[o.date.month - 1] += o.amountCents; else exp[o.date.month - 1] += o.amountCents;
      }
    }
    return (inc, exp, monthsShort);
  }
}
