import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'theme.dart';

/// What tapping a [FlowItem] does; it sets the icon next to its amount.
enum FlowTap { none, drill, detail }

class FlowItem {
  final String name;
  final String amount; // already formatted
  final int value; // > 0, sets the bar height
  final Color color;
  /// Shares marked by notches on the bar; empty = plain bar.
  final List<int> parts;
  final FlowTap tap;
  final VoidCallback? onTap;
  const FlowItem({required this.name, required this.amount, required this.value, required this.color, this.parts = const [], this.tap = FlowTap.none, this.onTap});
}

/// Two-column flow diagram; both columns should have the same total. Ribbons take the colour
/// of the right items, or of the left ones with [colorFromLeft].
class FlowChart extends StatelessWidget {
  final List<FlowItem> left;
  final List<FlowItem> right;
  final bool colorFromLeft;
  /// Height of a column's bars together; slots of small items make the chart taller.
  final double flowHeight;
  const FlowChart({super.key, required this.left, required this.right, this.colorFromLeft = false, this.flowHeight = 200});

  static const _barWidth = 8.0, _slotGap = 4.0, _labelGap = 6.0;

  static int _total(List<FlowItem> items) => items.fold(0, (a, e) => a + e.value);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final total = math.max(_total(left), _total(right));
    if (total <= 0) return const SizedBox.shrink();
    final scaler = MediaQuery.textScalerOf(context);
    final nameHeight = scaler.scale(13) * 1.2;
    final amountHeight = math.max(scaler.scale(12) * 1.2, 16.0);
    // room for the two lines, also with large system fonts
    final minSlot = math.max(36.0, nameHeight + amountHeight + 4);

    double slotOf(FlowItem e) => math.max(_barOf(e, total), minSlot);
    double heightOf(List<FlowItem> items) => items.isEmpty ? 0 : items.fold(0.0, (a, e) => a + slotOf(e)) + _slotGap * (items.length - 1);
    final height = math.max(heightOf(left), heightOf(right));

    // Slot and bar of every item, top to bottom, the shorter column centred.
    List<({double slotTop, double slotHeight, double barTop, double barHeight})> layout(List<FlowItem> items) {
      var y = (height - heightOf(items)) / 2;
      return [
        for (final e in items)
          () {
            final slot = slotOf(e), bar = _barOf(e, total);
            final r = (slotTop: y, slotHeight: slot, barTop: y + (slot - bar) / 2, barHeight: bar);
            y += slot + _slotGap;
            return r;
          }(),
      ];
    }

    final leftBoxes = layout(left), rightBoxes = layout(right);

    Widget label(FlowItem e, {required bool atLeft}) => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: atLeft ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              e.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: atLeft ? TextAlign.right : TextAlign.left,
              style: const TextStyle(fontSize: 13, height: 1.2, fontWeight: FontWeight.w600),
            ),
            SizedBox(
              height: amountHeight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(e.amount, style: TextStyle(fontSize: 12, height: 1.2, color: cs.onSurfaceVariant)),
                  if (e.tap != FlowTap.none) ...[
                    const SizedBox(width: 2),
                    Icon(e.tap == FlowTap.drill ? Icons.chevron_right : Icons.north_east, size: 16, color: accentOf(context)),
                  ],
                ]),
              ),
            ),
          ],
        );

    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth;
      final leftX = w * 0.30, rightX = w * 0.56;

      Widget slot(FlowItem e, double top, double slotHeight, {required bool atLeft}) => Positioned(
            top: top,
            height: slotHeight,
            left: atLeft ? 0 : rightX,
            width: atLeft ? leftX + _barWidth : w - rightX,
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: e.tap == FlowTap.none ? null : e.onTap,
              child: Padding(
                padding: atLeft ? const EdgeInsets.only(right: _barWidth + _labelGap) : const EdgeInsets.only(left: _barWidth + _labelGap),
                child: label(e, atLeft: atLeft),
              ),
            ),
          );

      return SizedBox(
        width: w,
        height: height,
        child: Stack(children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _FlowPainter(
                left: left,
                right: right,
                leftBars: [for (final b in leftBoxes) Rect.fromLTWH(leftX, b.barTop, _barWidth, b.barHeight)],
                rightBars: [for (final b in rightBoxes) Rect.fromLTWH(rightX, b.barTop, _barWidth, b.barHeight)],
                colorFromLeft: colorFromLeft,
                notch: Theme.of(context).cardTheme.color ?? cs.surface,
              ),
            ),
          ),
          for (var i = 0; i < left.length; i++) slot(left[i], leftBoxes[i].slotTop, leftBoxes[i].slotHeight, atLeft: true),
          for (var i = 0; i < right.length; i++) slot(right[i], rightBoxes[i].slotTop, rightBoxes[i].slotHeight, atLeft: false),
        ]),
      );
    });
  }

  double _barOf(FlowItem e, int total) => math.max(e.value * flowHeight / total, 3);
}

class _FlowPainter extends CustomPainter {
  final List<FlowItem> left, right;
  final List<Rect> leftBars, rightBars;
  final bool colorFromLeft;
  final Color notch;
  _FlowPainter({required this.left, required this.right, required this.leftBars, required this.rightBars, required this.colorFromLeft, required this.notch});

  @override
  void paint(Canvas c, Size s) {
    // Walk both columns together: each stretch of money shared by one left and one right item
    // is a ribbon between the matching parts of their bars.
    var i = 0, j = 0, usedLeft = 0, usedRight = 0;
    while (i < left.length && j < right.length) {
      final l = left[i], r = right[j];
      final v = math.min(l.value - usedLeft, r.value - usedRight);
      double yl(int used) => leftBars[i].top + leftBars[i].height * used / l.value;
      double yr(int used) => rightBars[j].top + rightBars[j].height * used / r.value;
      final x0 = leftBars[i].right, x1 = rightBars[j].left, mid = (x0 + x1) / 2;
      final path = Path()
        ..moveTo(x0, yl(usedLeft))
        ..cubicTo(mid, yl(usedLeft), mid, yr(usedRight), x1, yr(usedRight))
        ..lineTo(x1, yr(usedRight + v))
        ..cubicTo(mid, yr(usedRight + v), mid, yl(usedLeft + v), x0, yl(usedLeft + v))
        ..close();
      c.drawPath(path, Paint()..color = (colorFromLeft ? l : r).color.withValues(alpha: 0.28));
      usedLeft += v;
      usedRight += v;
      if (usedLeft >= l.value) {
        i++;
        usedLeft = 0;
      }
      if (usedRight >= r.value) {
        j++;
        usedRight = 0;
      }
    }
    _bars(c, left, leftBars);
    _bars(c, right, rightBars);
  }

  void _bars(Canvas c, List<FlowItem> items, List<Rect> bars) {
    final line = Paint()
      ..color = notch
      ..strokeWidth = 1.3;
    for (var i = 0; i < items.length; i++) {
      final bar = bars[i], parts = items[i].parts;
      c.drawRRect(RRect.fromRectAndRadius(bar, const Radius.circular(2)), Paint()..color = items[i].color);
      final total = parts.fold<int>(0, (a, v) => a + v);
      var sum = 0;
      var last = bar.top;
      for (final v in parts.take(math.max(parts.length - 1, 0))) {
        sum += v;
        final y = bar.top + bar.height * sum / total;
        // notches too close to each other would hide the bar
        if (y - last < 3 || bar.bottom - y < 2) continue;
        c.drawLine(Offset(bar.left, y), Offset(bar.right, y), line);
        last = y;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// Stacked columns with a label under each; [selected] has a tinted band.
class StackedColumns extends StatelessWidget {
  final List<List<int>> values; // [column][series], bottom to top
  final List<Color> colors; // one per series
  final List<String> labels; // one per column
  final int? selected;
  /// Series kept at full opacity in every column, with the others dimmed.
  final int? dimmedExcept;
  final void Function(int column)? onTap;
  /// Which columns can be tapped; by default those with an amount.
  final bool Function(int column)? canTap;
  /// Labels included.
  final double height;
  const StackedColumns({super.key, required this.values, required this.colors, required this.labels, this.selected, this.dimmedExcept, this.onTap, this.canTap, this.height = 150});

  bool _tappable(int i) => onTap != null && (canTap?.call(i) ?? values[i].any((v) => v > 0));

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final labelHeight = MediaQuery.textScalerOf(context).scale(11) * 1.3 + 6;
    return SizedBox(
      height: height,
      child: Stack(children: [
        Positioned.fill(
          child: CustomPaint(painter: _ColumnsPainter(values, colors, selected, dimmedExcept, cs.surfaceContainerHighest, labelHeight)),
        ),
        Positioned.fill(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (var i = 0; i < values.length; i++)
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _tappable(i) ? () => onTap!(i) : null,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: SizedBox(
                      height: labelHeight,
                      child: Center(
                        child: Text(
                          labels[i],
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 11,
                            height: 1.3,
                            fontWeight: i == selected ? FontWeight.w700 : FontWeight.w400,
                            color: i == selected ? cs.onSurface : cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ]),
    );
  }
}

class _ColumnsPainter extends CustomPainter {
  final List<List<int>> values;
  final List<Color> colors;
  final int? selected;
  final int? dimmedExcept;
  final Color band;
  final double labelHeight;
  _ColumnsPainter(this.values, this.colors, this.selected, this.dimmedExcept, this.band, this.labelHeight);

  @override
  void paint(Canvas c, Size s) {
    if (values.isEmpty) return;
    final slot = s.width / values.length;
    final width = math.min(slot * 0.6, 34.0);
    final sel = selected;
    if (sel != null) {
      final w = math.min(slot, width * 1.9);
      c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(slot * (sel + 0.5) - w / 2, 0, w, s.height), const Radius.circular(6)),
        Paint()..color = band,
      );
    }
    final largest = values.map((v) => v.fold<int>(0, (a, x) => a + x)).reduce(math.max);
    if (largest <= 0) return;
    const top = 6.0;
    final bottom = s.height - labelHeight;
    for (var i = 0; i < values.length; i++) {
      final x = slot * (i + 0.5) - width / 2;
      var y = bottom;
      for (var k = 0; k < values[i].length; k++) {
        final h = (bottom - top) * values[i][k] / largest;
        if (h <= 0) continue;
        // 1 px gap above each segment, unless it is too thin
        final gap = h > 2 ? 1.0 : 0.0;
        final full = dimmedExcept == null ? sel == null || i == sel : k == dimmedExcept;
        c.drawRect(Rect.fromLTRB(x, y - h + gap, x + width, y), Paint()..color = colors[k].withValues(alpha: full ? 1 : 0.3));
        y -= h;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
