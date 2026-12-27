import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'format.dart';
import 'l10n/l10n.dart';
import 'model.dart';
import 'state.dart';
import 'theme.dart';

/// Coloured circle with the category's initial.
class Avatar extends StatelessWidget {
  final String text;
  final int color;
  final double size;
  final IconData? icon;
  const Avatar({super.key, required this.text, required this.color, this.size = 42, this.icon});
  @override
  Widget build(BuildContext context) {
    final c = Color(color);
    final light = c.computeLuminance() > 0.6;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      child: icon != null
          ? Icon(icon, size: size * 0.5, color: light ? Colors.black87 : Colors.white)
          : Text(text.isEmpty ? '?' : text.characters.first.toUpperCase(),
              style: TextStyle(color: light ? Colors.black87 : Colors.white, fontSize: size * 0.45, fontWeight: FontWeight.w500)),
    );
  }
}

Widget categoryAvatar(Data d, int? categoryId, {double size = 42}) {
  final c = d.category(categoryId);
  final icon = switch (c?.special) {
    SpecialCat.transfer => Icons.swap_horiz,
    SpecialCat.openingBalance => Icons.flag_outlined,
    SpecialCat.adjustment => Icons.tune,
    _ => null,
  };
  return Avatar(text: c?.name ?? '?', color: d.categoryColor(categoryId), size: size, icon: c == null ? Icons.help_outline : icon);
}

class SectionCard extends StatelessWidget {
  final String? title;
  final Widget? trailing;
  final Widget child;
  final EdgeInsets padding;
  const SectionCard({super.key, this.title, this.trailing, required this.child, this.padding = const EdgeInsets.all(16)});
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: padding,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (title != null) ...[
              Row(children: [
                Expanded(child: Text(title!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                ?trailing,
              ]),
              const SizedBox(height: 10),
            ],
            child,
          ]),
        ),
      );
}

class Dot extends StatelessWidget {
  final Color color;
  final double size;
  const Dot(this.color, {super.key, this.size = 10});
  @override
  Widget build(BuildContext context) => Container(width: size, height: size, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
}

class EmptyState extends StatelessWidget {
  final String? text; // default: "No data"
  final IconData icon;
  const EmptyState({super.key, this.text, this.icon = Icons.query_stats});
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.onSurfaceVariant;
    // centred across the width wherever it is placed (page body, list, card, sheet)
    return Align(
      alignment: Alignment.topCenter,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 56, color: c.withValues(alpha: 0.6)),
          const SizedBox(height: 10),
          Text(text ?? context.l10n.noData, textAlign: TextAlign.center, style: TextStyle(color: c)),
        ]),
      ),
    );
  }
}

String signedMoney(int cents, String cur) => '${cents > 0 ? '+' : ''}${fmtMoney(cents, cur)}';

/// An amount on the [side] of the statistics; a negative one is on the other side and is shown
/// with its real sign and colour (an income among expenses: green, "+").
Text sideAmountText(int cents, OpType side, String cur) {
  if (cents >= 0) return Text(fmtMoney(cents, cur), style: const TextStyle(fontWeight: FontWeight.w600));
  final other = side == OpType.income ? OpType.expense : OpType.income;
  return Text(signedMoney(side == OpType.income ? cents : -cents, cur), style: TextStyle(fontWeight: FontWeight.w600, color: amountColor(other)));
}

Color amountColor(OpType t) => t == OpType.income ? incomeColor : expenseColor;

Widget amountText(Operation o, String cur, {double size = 15, bool transfer = false}) => Text(
      '${o.type == OpType.income ? '+' : '-'}${fmtMoney(o.amountCents, cur)}',
      style: TextStyle(fontWeight: FontWeight.w700, fontSize: size, color: transfer ? transferColor : amountColor(o.type)),
    );

/// One operation row: category avatar, title + amount, category · account, tag chips.
class OpTile extends StatelessWidget {
  final Data data;
  final Operation op;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool showDate;
  final bool planned;
  const OpTile({super.key, required this.data, required this.op, this.onTap, this.onLongPress, this.showDate = false, this.planned = false});

  @override
  Widget build(BuildContext context) {
    final s = data.settings;
    final cs = Theme.of(context).colorScheme;
    final cat = data.categoryPath(op.category);
    final title = op.title.isEmpty ? (op.category == null ? context.l10n.untitled : data.categoryName(op.category)) : op.title;
    final first = s.categoryFirstLine ? cat : title;
    final second = [
      s.categoryFirstLine ? title : cat,
      data.accountName(op.account),
      if (showDate) fmtDate(op.date),
    ].join(' · ');
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          categoryAvatar(data, op.category),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(first, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500))),
                const SizedBox(width: 8),
                amountText(op, s.currency, transfer: op.transfer != null),
              ]),
              const SizedBox(height: 2),
              Row(children: [
                if (op.recurring != null) Padding(padding: const EdgeInsets.only(right: 4), child: Icon(Icons.repeat, size: 14, color: cs.onSurfaceVariant)),
                if (planned) Padding(padding: const EdgeInsets.only(right: 4), child: Icon(Icons.schedule, size: 14, color: cs.onSurfaceVariant)),
                Expanded(child: Text(second, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13.5))),
              ]),
              if (!s.hideTags && op.tags.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Wrap(spacing: 6, runSpacing: 4, children: [
                    for (final t in op.tags)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: cs.primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                        child: Text('#$t', style: TextStyle(color: cs.primary, fontSize: 12)),
                      ),
                  ]),
                ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Day header "giovedì 13 novembre · -45,00 €" used by grouped lists; without [net], only the date.
class DayHeader extends StatelessWidget {
  final DateTime date;
  final int? net;
  final String currency;
  const DayHeader({super.key, required this.date, this.net, required this.currency});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final net = this.net;
    return Container(
      color: cs.surfaceContainerHighest.withValues(alpha: 0.5),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(children: [
        Expanded(child: Text(longDate(date), style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurfaceVariant, fontSize: 13))),
        if (net != null) Text(signedMoney(net, currency), style: TextStyle(color: net < 0 ? expenseColor : incomeColor, fontSize: 13, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

/// One transfer row, laid out like [OpTile]: title + amount, then "from → to".
class TransferTile extends StatelessWidget {
  final Data data;
  final Transfer transfer;
  final VoidCallback? onTap;
  const TransferTile({super.key, required this.data, required this.transfer, this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final t = transfer;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          categoryAvatar(data, data.special(SpecialCat.transfer)?.id),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(
                    t.title.isEmpty ? SpecialCat.transfer.label : t.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                ),
                const SizedBox(width: 8),
                Text(fmtMoney(t.amountCents, data.settings.currency), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: transferColor)),
              ]),
              const SizedBox(height: 2),
              // two lines, so that long account names don't hide the destination
              Text(
                '${data.accountName(t.from)} → ${data.accountName(t.to)}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13.5),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// Lists operations grouped by day; each day header shows the net of the operations listed under it.
List<Widget> groupedOps(BuildContext context, Data d, List<Operation> ops, {void Function(Operation)? onTap, bool planned = false}) {
  final out = <Widget>[];
  DateTime? last;
  for (final o in ops) {
    if (last != o.date) {
      last = o.date;
      final net = ops.where((x) => x.date == o.date).fold<int>(0, (a, x) => a + x.signed);
      out.add(DayHeader(date: o.date, net: net, currency: d.settings.currency));
    }
    out.add(OpTile(data: d, op: o, planned: planned, onTap: onTap == null ? null : () => onTap(o)));
    out.add(const Divider(indent: 72));
  }
  return out;
}

/// Income, expenses and their balance side by side, each with its icon.
class TotalsRow extends StatelessWidget {
  final int income;
  final int expenses;
  final String currency;
  const TotalsRow({super.key, required this.income, required this.expenses, required this.currency});

  Widget _figure(IconData icon, String label, String value, Color c) => Expanded(
        child: Column(children: [
          Icon(icon, color: c, size: 20),
          Text(label, style: const TextStyle(fontSize: 12)),
          FittedBox(child: Text(value, style: TextStyle(fontWeight: FontWeight.w700, color: c))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final net = income - expenses;
    return Row(children: [
      _figure(Icons.arrow_upward, l.incomes, fmtMoney(income, currency), incomeColor),
      _figure(Icons.arrow_downward, l.expenses, fmtMoney(expenses, currency), expenseColor),
      _figure(Icons.functions, l.balance, signedMoney(net, currency), net > 0 ? incomeColor : (net < 0 ? expenseColor : accentOf(context))),
    ]);
  }
}

/// "Filtro attivo" with a button that clears the shared filter; nothing when it is off.
class FilterBanner extends StatelessWidget {
  final AppState state;
  const FilterBanner({super.key, required this.state});
  @override
  Widget build(BuildContext context) {
    final f = state.homeFilter;
    if (!f.active) return const SizedBox.shrink();
    final color = accentOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(children: [
        Icon(Icons.filter_alt, size: 18, color: color),
        const SizedBox(width: 6),
        Expanded(child: Text(context.l10n.filterActive, style: TextStyle(color: color))),
        TextButton(
          onPressed: () {
            f.clear();
            state.save();
          },
          child: Text(context.l10n.clear),
        ),
      ]),
    );
  }
}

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
        painter: _LinePainter(series, xLabels, cs.outlineVariant, cs.onSurfaceVariant, currency, slots, highlight, reference, Theme.of(context).cardTheme.color ?? cs.surface),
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
    final ticks = [for (var i = 0; i <= 3; i++) _tp(fmtMoneyShort((maxV - (maxV - minV) * i / 3).round(), currency), 10)];
    final left = ticks.map((t) => t.width).reduce(math.max) + 6;
    final plot = Rect.fromLTRB(left, 6, s.width - 4, s.height - 18);
    final gp = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var i = 0; i <= 3; i++) {
      final y = plot.top + plot.height * i / 3;
      c.drawLine(Offset(plot.left, y), Offset(plot.right, y), gp);
      final tp = ticks[i];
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

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// A row of a breakdown: avatar, name, bar with its percentage, amount, chevron when tappable.
class StatRow extends StatelessWidget {
  final Widget leading;
  final String name;
  final Color color;
  /// Negative when the row is on the opposite side of [side]: then it has no bar or percentage.
  final int amount;
  final OpType side;
  /// The bar and the percentage are [amount] / [total].
  final int total;
  final String currency;
  final VoidCallback? onTap;
  const StatRow({super.key, required this.leading, required this.name, required this.color, required this.amount, required this.side, required this.total, required this.currency, this.onTap});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final share = total == 0 ? 0.0 : amount / total;
    return ListTile(
      onTap: onTap,
      leading: leading,
      title: Row(children: [
        Expanded(child: Text(name, overflow: TextOverflow.ellipsis)),
        const SizedBox(width: 8),
        sideAmountText(amount, side, currency),
      ]),
      subtitle: amount < 0 ? null : Row(children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: share, minHeight: 5, color: color, backgroundColor: cs.surfaceContainerHighest),
          ),
        ),
        SizedBox(width: 44, child: Text(fmtPercent(share * 100), textAlign: TextAlign.end, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant))),
      ]),
      trailing: onTap != null ? Icon(Icons.chevron_right, color: cs.onSurfaceVariant) : const SizedBox(width: 24),
    );
  }
}

/// Asks to confirm; [ok] is the confirm button (default "Delete").
Future<bool> confirmDialog(BuildContext context, String title, String body, {String? ok, bool danger = true}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: Text(c.l10n.cancel)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: danger ? expenseColor : null, minimumSize: const Size(0, 40)),
          onPressed: () => Navigator.pop(c, true),
          child: Text(ok ?? c.l10n.delete),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Two-choice dialog; returns 0, 1 or null.
Future<int?> choiceDialog(BuildContext context, String title, String body, String a, String b) => showDialog<int>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(c.l10n.cancel)),
          TextButton(onPressed: () => Navigator.pop(c, 0), child: Text(a)),
          FilledButton(onPressed: () => Navigator.pop(c, 1), style: FilledButton.styleFrom(minimumSize: const Size(0, 40)), child: Text(b)),
        ],
      ),
    );

class ColorChooser extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;
  const ColorChooser({super.key, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) => Wrap(spacing: 10, runSpacing: 10, children: [
        for (final c in palette)
          InkWell(
            customBorder: const CircleBorder(),
            onTap: () => onChanged(c),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Color(c),
                shape: BoxShape.circle,
                border: c == value ? Border.all(color: Theme.of(context).colorScheme.onSurface, width: 3) : null,
              ),
              child: c == value ? Icon(Icons.check, color: Color(c).computeLuminance() > 0.6 ? Colors.black : Colors.white, size: 18) : null,
            ),
          ),
      ]);
}

/// Lighter / darker variant of a subcategory's main colour ([shadeColor]), with a preview dot.
class ShadeSlider extends StatelessWidget {
  final int base;
  final int value;
  final ValueChanged<int> onChanged;
  const ShadeSlider({super.key, required this.base, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final shown = Color(shadeColor(base, value));
    // uniform track: the middle is "same colour", not an empty half
    final track = Color(base).withValues(alpha: 0.3);
    return Row(children: [
      Container(width: 36, height: 36, decoration: BoxDecoration(color: shown, shape: BoxShape.circle)),
      Expanded(
        child: Slider(
          min: -maxShade.toDouble(),
          max: maxShade.toDouble(),
          divisions: maxShade * 2,
          value: value.toDouble(),
          activeColor: track,
          inactiveColor: track,
          thumbColor: shown,
          // no visible labels; screen readers still say darker / lighter
          semanticFormatterCallback: (v) => v == 0 ? l.shadeSame : (v < 0 ? l.shadeDarker : l.shadeLighter),
          onChanged: (v) => onChanged(v.round()),
        ),
      ),
    ]);
  }
}

/// Period bar: ‹ title ›
class PeriodBar extends StatelessWidget {
  final String title;
  /// Null on the first / current period: that arrow is shown faded and does nothing.
  final VoidCallback? onPrev;
  final VoidCallback? onNext;
  /// When set, the title can be tapped (it looks the same), e.g. to pick a month.
  final VoidCallback? onTitleTap;
  final String? titleTooltip;
  final Color? color;
  const PeriodBar({super.key, required this.title, required this.onPrev, required this.onNext, this.onTitleTap, this.titleTooltip, this.color});
  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.onSurface;
    final text = Text(title, style: TextStyle(color: c, fontSize: 19, fontWeight: FontWeight.w600));
    return Row(mainAxisSize: MainAxisSize.min, children: [
      IconButton(
        onPressed: onPrev,
        icon: Icon(Icons.chevron_left, color: onPrev == null ? c.withValues(alpha: 0.3) : c),
        tooltip: context.l10n.previous,
      ),
      if (onTitleTap == null)
        text
      else
        Tooltip(message: titleTooltip ?? '', child: InkWell(onTap: onTitleTap, borderRadius: BorderRadius.circular(8), child: text)),
      IconButton(
        onPressed: onNext,
        icon: Icon(Icons.chevron_right, color: onNext == null ? c.withValues(alpha: 0.3) : c),
        tooltip: context.l10n.following,
      ),
    ]);
  }
}

/// Month picker opened from the month title: a year with its 12 months, from the month of the
/// [first] operation to the current one, plus a button for the current month. Returns the first
/// day of the chosen month period, or null when closed. It slides down from the top of the
/// screen, next to the title it was opened from.
Future<DateTime?> pickMonth(BuildContext context, {required DateTime shown, required DateTime? first, required int firstDayOfMonth}) {
  final fd = firstDayOfMonth;
  final now = today();
  final current = monthPeriod(now, fd).start;
  final min = monthPeriod(first != null && first.isBefore(current) ? first : current, fd).start;
  final selected = monthPeriod(shown, fd).start;
  var year = selected.year.clamp(min.year, current.year);
  Widget monthButton(BuildContext c, int year, int m) {
    final start = monthPeriod(DateTime(year, m, fd), fd).start;
    final enabled = !start.isBefore(min) && !start.isAfter(current);
    final label = Text(monthsShort[m - 1]);
    void pick() => Navigator.pop(c, start);
    if (start == selected) return FilledButton(onPressed: pick, child: label);
    if (start == current) return OutlinedButton(onPressed: pick, child: label);
    return TextButton(
      onPressed: enabled ? pick : null,
      style: TextButton.styleFrom(foregroundColor: Theme.of(c).colorScheme.onSurface),
      child: label,
    );
  }

  Widget panel(BuildContext c, StateSetter setState) => SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            PeriodBar(
              title: '$year',
              onPrev: year > min.year ? () => setState(() => year--) : null,
              onNext: year < current.year ? () => setState(() => year++) : null,
            ),
            const SizedBox(height: 8),
            for (var row = 0; row < 3; row++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  for (var m = row * 4 + 1; m <= row * 4 + 4; m++)
                    Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: monthButton(c, year, m))),
                ]),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: selected == current ? null : () => Navigator.pop(c, current),
                icon: const Icon(Icons.today),
                label: Text(c.l10n.currentMonth),
              ),
            ),
          ]),
        ),
      );

  return showGeneralDialog<DateTime>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 220),
    transitionBuilder: (_, animation, _, child) => SlideTransition(
      position: Tween(begin: const Offset(0, -1), end: Offset.zero).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
      child: child,
    ),
    pageBuilder: (c, _, _) => Align(
      alignment: Alignment.topCenter,
      child: Material(
        color: Theme.of(c).colorScheme.surfaceContainerLow,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        clipBehavior: Clip.antiAlias,
        child: StatefulBuilder(builder: panel),
      ),
    ),
  );
}
