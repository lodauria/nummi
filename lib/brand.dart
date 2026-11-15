// Nummi brand: colours and the logo drawn as vectors (no image files).
//
// Geometry and colours were measured on the brand board ("Nummi logo.pdf"). The mark is
// described in a 100 × 100 box whose ring touches the edges; the same numbers are used by the
// Android launcher icon (android/app/src/main/res/drawable/ic_launcher_foreground.xml).
// The wordmark is set in Outfit SemiBold (SIL Open Font License, assets/fonts).

import 'package:flutter/material.dart';

/// Version shown in "Informazioni"; must match `version:` in pubspec.yaml (a test checks it).
const appVersion = '1.0.0';

abstract final class Brand {
  // Light background (main logo)
  static const gold = Color(0xFFB8860B);
  static const green = Color(0xFF0F7C67);
  static const ink = Color(0xFF14201C);
  static const paper = Color(0xFFF6F5F0);
  // App icon: yellow ring and white "n" on green
  static const iconRing = Color(0xFFF3C14E);
  // Dark background
  static const darkRing = Color(0xFFE2B342);
  static const mint = Color(0xFF3FD0A7);

  static const fontFamily = 'Outfit';
}

/// Colour set of the logo: [light] on light backgrounds, [dark] on dark ones,
/// [onColor] on the brand green or other saturated backgrounds (like the app icon).
enum LogoTone {
  light(Brand.gold, Brand.green, Brand.ink),
  dark(Brand.darkRing, Brand.mint, Brand.paper),
  onColor(Brand.iconRing, Colors.white, Colors.white);

  final Color ring;
  final Color letter;
  final Color text;
  const LogoTone(this.ring, this.letter, this.text);

  static LogoTone of(BuildContext context) => Theme.of(context).brightness == Brightness.dark ? dark : light;
}

// Mark geometry, 100 × 100 box.
const _ringRadius = 45.6; // centre line; outer diameter 100
const _ringStroke = 8.8;
const _letterStroke = 8.4;
const _stemX = 36.0, _legX = 66.0; // centre lines of the two strokes of the "n"
const _stemTop = 34.9, _shoulderY = 48.0, _foot = 66.4;
const _archRadius = (_legX - _stemX) / 2;

void _paintMark(Canvas canvas, double size, LogoTone tone) {
  canvas.save();
  canvas.scale(size / 100);
  canvas.drawCircle(
    const Offset(50, 50),
    _ringRadius,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _ringStroke
      ..color = tone.ring
      ..isAntiAlias = true,
  );
  final n = Path()
    ..moveTo(_stemX, _foot)
    ..lineTo(_stemX, _stemTop)
    ..moveTo(_stemX, _shoulderY)
    ..arcToPoint(const Offset(_legX, _shoulderY), radius: const Radius.circular(_archRadius))
    ..lineTo(_legX, _foot);
  canvas.drawPath(
    n,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _letterStroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = tone.letter
      ..isAntiAlias = true,
  );
  canvas.restore();
}

/// The ring with the "n".
class NummiMark extends StatelessWidget {
  final double size;
  final LogoTone? tone;
  const NummiMark({super.key, this.size = 40, this.tone});
  @override
  Widget build(BuildContext context) =>
      SizedBox.square(dimension: size, child: CustomPaint(painter: _MarkPainter(tone ?? LogoTone.of(context))));
}

class _MarkPainter extends CustomPainter {
  final LogoTone tone;
  _MarkPainter(this.tone);
  @override
  void paint(Canvas canvas, Size s) => _paintMark(canvas, s.shortestSide, tone);
  @override
  bool shouldRepaint(_MarkPainter old) => old.tone != tone;
}

/// The app icon: green rounded square with the yellow ring and white "n".
class NummiAppIcon extends StatelessWidget {
  final double size;
  const NummiAppIcon({super.key, this.size = 64});
  @override
  Widget build(BuildContext context) => SizedBox.square(dimension: size, child: CustomPaint(painter: _AppIconPainter()));
}

class _AppIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.shortestSide;
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & Size.square(w), Radius.circular(w * 0.23)), Paint()..color = Brand.green);
    const ratio = 0.588; // ring diameter / icon side, as on the board
    canvas.save();
    canvas.translate(w * (1 - ratio) / 2, w * (1 - ratio) / 2);
    _paintMark(canvas, w * ratio, LogoTone.onColor);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AppIconPainter old) => false;
}

/// "nummi" in the brand typeface.
class NummiWordmark extends StatelessWidget {
  final double fontSize;
  final Color? color;
  const NummiWordmark({super.key, this.fontSize = 32, this.color});
  @override
  Widget build(BuildContext context) => Text('nummi', style: wordmarkStyle(fontSize, color ?? LogoTone.of(context).text));
}

TextStyle wordmarkStyle(double fontSize, Color color) => TextStyle(
      fontFamily: Brand.fontFamily,
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
      fontVariations: const [FontVariation.weight(600)],
      letterSpacing: -0.0226 * fontSize,
      height: 1,
      color: color,
    );

/// Main logo: mark and wordmark side by side, laid out as on the brand board.
/// [height] is the ring diameter; the logo is about 3.9 × [height] wide.
class NummiLogo extends StatelessWidget {
  final double height;
  final LogoTone? tone;
  const NummiLogo({super.key, this.height = 48, this.tone});

  // Proportions of the board, in ring diameters.
  static const _fontSize = 0.885;
  static const _textX = 1.289; // pen position (the "n" ink starts at 1.339)
  static const _baseline = 0.83;
  static const _width = 3.89;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: height * _width,
        height: height,
        child: CustomPaint(painter: _LogoPainter(tone ?? LogoTone.of(context))),
      );
}

class _LogoPainter extends CustomPainter {
  final LogoTone tone;
  _LogoPainter(this.tone);
  @override
  void paint(Canvas canvas, Size s) {
    final d = s.height;
    _paintMark(canvas, d, tone);
    final tp = TextPainter(
      text: TextSpan(text: 'nummi', style: wordmarkStyle(d * NummiLogo._fontSize, tone.text)),
      textDirection: TextDirection.ltr,
    )..layout();
    final top = d * NummiLogo._baseline - tp.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    tp.paint(canvas, Offset(d * NummiLogo._textX, top));
    tp.dispose();
  }

  @override
  bool shouldRepaint(_LogoPainter old) => old.tone != tone;
}
