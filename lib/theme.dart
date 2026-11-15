import 'package:flutter/material.dart';

import 'brand.dart';

// Palette from the Nummi brand (lib/brand.dart, branding/README.md), with Material 3.
const brandGreen = Brand.green; // app bar, drawer header, solid accent surfaces (white text on top)
const brandGold = Brand.iconRing; // the "+" button, favourites, tab indicator on green
const expenseColor = Color(0xFFC62828);
const incomeColor = Color(0xFF2E7D32);
const transferColor = Color(0xFF3F51B5); // transfer category
const warnColor = Color(0xFFF59E0B);

/// Accent for text and icons: brand green in the light theme, mint in the dark one
/// (the brand green is too dark to read on a dark background).
Color accentOf(BuildContext context) => Theme.of(context).colorScheme.primary;

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final line = dark ? const Color(0xFF283731) : const Color(0xFFE6E3DA);
  final scheme = ColorScheme.fromSeed(seedColor: Brand.green, brightness: b).copyWith(
    primary: dark ? Brand.mint : Brand.green,
    onPrimary: dark ? Brand.ink : Colors.white,
    secondary: brandGold,
    onSecondary: Brand.ink,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? const Color(0xFF0F1916) : Brand.paper,
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? Brand.ink : brandGreen,
      foregroundColor: Colors.white,
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: dark ? const Color(0xFF1A2823) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: line)),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(backgroundColor: brandGold, foregroundColor: Brand.ink),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? Brand.ink : Colors.white,
      indicatorColor: scheme.primary.withValues(alpha: dark ? 0.25 : 0.15),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF1F2E29) : const Color(0xFFEFEDE6),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: const Size(0, 50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
    ),
    dividerTheme: DividerThemeData(color: line, space: 1),
  );
}
