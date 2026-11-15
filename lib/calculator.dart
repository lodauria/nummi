// Amount entry with a built-in calculator (C / * ⌫, digits, - + =, comma): a tiny left-to-right
// evaluator with * and / precedence.

import 'package:flutter/material.dart';

import 'format.dart';
import 'l10n/l10n.dart';

/// Evaluates "12,5+3*2" (or "12.5+3*2") → cents (1850). Returns null when the expression is invalid.
int? evalExpression(String expr) {
  final s = expr.replaceAll(' ', '').replaceAll(',', '.');
  if (s.isEmpty) return 0;
  final tokens = <String>[];
  var num = '';
  for (var i = 0; i < s.length; i++) {
    final c = s[i];
    if ('+-*/'.contains(c)) {
      if (num.isEmpty && c == '-' && (tokens.isEmpty || '+-*/'.contains(tokens.last))) {
        num = '-';
        continue;
      }
      if (num.isEmpty || num == '-') return null;
      tokens..add(num)..add(c);
      num = '';
    } else {
      num += c;
    }
  }
  if (num.isEmpty || num == '-') {
    if (tokens.isNotEmpty) tokens.removeLast(); // trailing operator is ignored
  } else {
    tokens.add(num);
  }
  if (tokens.isEmpty) return 0;
  // first pass: * and /
  final terms = <double>[];
  final ops = <String>[];
  double? cur = double.tryParse(tokens[0]);
  if (cur == null) return null;
  for (var i = 1; i < tokens.length; i += 2) {
    final op = tokens[i];
    final v = double.tryParse(tokens[i + 1]);
    if (v == null) return null;
    if (op == '*') {
      cur = cur! * v;
    } else if (op == '/') {
      if (v == 0) return null;
      cur = cur! / v;
    } else {
      terms.add(cur!);
      ops.add(op);
      cur = v;
    }
  }
  terms.add(cur!);
  var total = terms[0];
  for (var i = 0; i < ops.length; i++) {
    total = ops[i] == '+' ? total + terms[i + 1] : total - terms[i + 1];
  }
  if (total.isNaN || total.isInfinite || total.abs() > 1e12) return null;
  return (total * 100).round();
}

/// Shows the calculator; returns the amount in cents (absolute value) or null when cancelled.
Future<int?> showCalculator(BuildContext context, {int initialCents = 0, String currency = '€'}) => showDialog<int>(
      context: context,
      builder: (_) => _CalculatorDialog(initial: initialCents, currency: currency),
    );

class _CalculatorDialog extends StatefulWidget {
  final int initial;
  final String currency;
  const _CalculatorDialog({required this.initial, required this.currency});
  @override
  State<_CalculatorDialog> createState() => _CalculatorDialogState();
}

class _CalculatorDialogState extends State<_CalculatorDialog> {
  /// Decimal separator of the app language, used by the "," / "." key.
  final sep = decimalSeparator;
  late String expr = _plain(widget.initial);
  String? error;

  /// Amount as typed in the calculator: "12,5" / "12.5", no decimals when they are zero.
  String _plain(int cents) => cents == 0 ? '' : moneyInput(cents).replaceAll(RegExp('${RegExp.escape(sep)}00\$'), '');

  void _press(String k) {
    setState(() {
      error = null;
      switch (k) {
        case 'C':
          expr = '';
        case '⌫':
          if (expr.isNotEmpty) expr = expr.substring(0, expr.length - 1);
        case '=':
          final v = evalExpression(expr);
          if (v == null) {
            error = context.l10n.invalidAmount;
          } else {
            expr = _plain(v);
          }
        default:
          final last = expr.isEmpty ? '' : expr[expr.length - 1];
          if ('+-*/'.contains(k) && '+-*/'.contains(last) && last.isNotEmpty) {
            expr = expr.substring(0, expr.length - 1) + k;
          } else if (k == sep) {
            final lastNum = expr.split(RegExp(r'[+\-*/]')).last;
            if (!lastNum.contains(sep)) expr += lastNum.isEmpty ? '0$sep' : sep;
          } else {
            final lastNum = expr.split(RegExp(r'[+\-*/]')).last;
            final dec = lastNum.contains(sep) ? lastNum.split(sep)[1] : '';
            if (RegExp(r'\d').hasMatch(k) && dec.length >= 2) return;
            if (expr.length < 40) expr += k;
          }
      }
    });
  }

  void _ok() {
    final v = evalExpression(expr);
    if (v == null || v < 0) {
      setState(() => error = v == null ? context.l10n.invalidAmount : context.l10n.amountNegative);
      return;
    }
    Navigator.pop(context, v);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final preview = evalExpression(expr);
    const keys = [
      ['C', '/', '*', '⌫'],
      ['7', '8', '9', '-'],
      ['4', '5', '6', '+'],
      ['1', '2', '3', '='],
    ];
    Widget key(String k) {
      final op = 'C/*⌫-+='.contains(k);
      return Expanded(
        child: SizedBox(
          height: 60,
          child: k.isEmpty
              ? const SizedBox()
              : TextButton(
                  onPressed: () => _press(k),
                  child: k == '⌫'
                      ? Icon(Icons.backspace_outlined, color: cs.primary)
                      : Text(k, style: TextStyle(fontSize: 24, color: op ? cs.primary : cs.onSurface, fontWeight: op ? FontWeight.w600 : FontWeight.w400)),
                ),
        ),
      );
    }

    return Dialog(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: double.infinity,
            color: cs.primary,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text(expr.isEmpty ? '0' : expr, style: TextStyle(color: cs.onPrimary.withValues(alpha: 0.8), fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              FittedBox(
                child: Text(preview == null ? '—' : fmtMoney(preview, widget.currency),
                    style: TextStyle(color: cs.onPrimary, fontSize: 34, fontWeight: FontWeight.w700)),
              ),
              if (error != null) Text(error!, style: TextStyle(color: cs.onPrimary, fontSize: 13)),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(children: [
              for (final row in keys) Row(children: [for (final k in row) key(k)]),
              Row(children: [
                key('0'),
                key(sep),
                Expanded(
                  child: TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 52)),
                    onPressed: () => Navigator.pop(context),
                    child: FittedBox(child: Text(context.l10n.cancel, style: const TextStyle(color: Colors.red, fontSize: 16))),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 52)),
                    onPressed: _ok,
                    child: const Text('OK', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  ),
                ),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}
