/// Colours and the Material theme, taken from the desktop app's look (phx/ui/theme.py).
library;

import 'package:flutter/material.dart';

abstract final class Palette {
  static const ink = Color(0xFF202B35);
  static const muted = Color(0xFF87919C);
  static const line = Color(0xFFE9EDF0);
  static const green = Color(0xFF287B68);
  static const greenDark = Color(0xFF216A59);
  static const greenLight = Color(0xFFE9F4F0);
  static const coral = Color(0xFFDF7F69);
  static const orange = Color(0xFFCE904A);
  static const bad = Color(0xFFC0392B);
  static const background = Color(0xFFF7F8FA);
  static const card = Color(0xFFFFFFFF);
  static const side = Color(0xFFFDFDFD);
}

/// Windows and tablets in landscape get the sidebar; narrower screens get a drawer.
const wideBreakpoint = 840.0;

bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= wideBreakpoint;

ThemeData phoebixTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: Palette.green, primary: Palette.green, surface: Palette.card,
      error: Palette.bad);
  final border = OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: Palette.line));
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Palette.background,
    fontFamily: 'Segoe UI',
    visualDensity: VisualDensity.standard,
    dividerColor: Palette.line,
    cardTheme: const CardThemeData(color: Palette.card, elevation: 0, margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10)),
            side: BorderSide(color: Palette.line))),
    inputDecorationTheme: InputDecorationTheme(isDense: true, filled: true, fillColor: Palette.card, border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(borderSide: const BorderSide(color: Palette.green, width: 1.5)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12)),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: Palette.green,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(foregroundColor: Palette.ink,
        side: const BorderSide(color: Palette.line), padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)))),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    dataTableTheme: const DataTableThemeData(headingTextStyle: TextStyle(color: Palette.muted, fontWeight: FontWeight.w600,
        fontSize: 12)),
  );
}

abstract final class TextStyles {
  static const h1 = TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Palette.ink);
  static const h2 = TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Palette.ink);
  static const stat = TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Palette.ink);
  static const muted = TextStyle(color: Palette.muted);
  static const small = TextStyle(color: Palette.muted, fontSize: 12);
  static const error = TextStyle(color: Palette.bad);
}
