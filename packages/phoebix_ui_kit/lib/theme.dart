/// Colours and the Material theme, taken from the Python desktop app's look.
library;

import 'package:flutter/material.dart';

abstract final class Palette {
  static const ink = Color(0xFF202B35);
  static const muted = Color(0xFF636D78); // 4.7:1 or better on every background (WCAG AA)
  static const line = Color(0xFFE9EDF0);
  static const green = Color(0xFF287B68);
  static const greenDark = Color(0xFF216A59);
  static const greenLight = Color(0xFFE9F4F0);
  static const coral = Color(0xFFBC4428); // warnings in text: 4.7:1 or better
  static const orange = Color(0xFF946128);
  static const bad = Color(0xFFC0392B);
  static const background = Color(0xFFF7F8FA);
  static const card = Color(0xFFFFFFFF);
  static const side = Color(0xFFFDFDFD);
}

/// Windows and tablets in landscape get the sidebar; narrower screens get a drawer.
const wideBreakpoint = 840.0;

/// Below this height (a phone turned to landscape) the screen keeps the phone layout however wide it is: the
/// sidebar and the wide page layouts need more height than a phone has on its side.
const wideMinHeight = 480.0;

bool isWide(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  return size.width >= wideBreakpoint && size.height >= wideMinHeight;
}

/// Whether the compact (phone) theme is in use: pages and cards then use smaller gaps too.
bool isCompact(BuildContext context) => Theme.of(context).visualDensity.vertical < 0;

/// A vertical gap of [height], about half as tall in the compact (phone) theme.
Widget gap(BuildContext context, [double height = 10]) =>
    SizedBox(height: isCompact(context) ? (height / 2).roundToDouble() : height);

/// Fonts for letters Segoe UI lacks: Telugu, bundled so it looks the same on Windows and Android.
const fontFallback = ['packages/phoebix_ui_kit/NotoSansTelugu'];

/// [compact] is the phone and tablet look: shorter fields, buttons, rows and top bar and smaller text, so that
/// more of a bill or a list fits on a small screen. The PC keeps the roomier look.
ThemeData phoebixTheme({bool compact = false}) {
  final scheme = ColorScheme.fromSeed(seedColor: Palette.green, primary: Palette.green, surface: Palette.card,
      error: Palette.bad);
  final border = OutlineInputBorder(borderRadius: BorderRadius.circular(6), borderSide: const BorderSide(color: Palette.line));
  final buttonPadding = compact
      ? const EdgeInsets.symmetric(horizontal: 14, vertical: 10)
      : const EdgeInsets.symmetric(horizontal: 18, vertical: 16);
  final base = ThemeData(colorScheme: scheme, fontFamily: 'Segoe UI', fontFamilyFallback: fontFallback);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Palette.background,
    fontFamily: 'Segoe UI',
    fontFamilyFallback: fontFallback,
    // Compact only sideways: a vertical density below 0 also shrinks every tap target under 48 dp, the
    // accessibility minimum (buttons, chips and checkboxes keep their padded 48 x 48 dp target).
    visualDensity: compact ? const VisualDensity(horizontal: -2, vertical: 0) : VisualDensity.standard,
    // Typed text, list rows and menus use bodyLarge (16 by default); 14 on a phone.
    textTheme: compact
        ? base.textTheme.copyWith(
            bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 14),
            titleMedium: base.textTheme.titleMedium?.copyWith(fontSize: 14))
        : null,
    appBarTheme: compact
        ? const AppBarTheme(toolbarHeight: 48, titleTextStyle: TextStyle(fontFamily: 'Segoe UI', fontFamilyFallback: fontFallback, fontSize: 18,
            fontWeight: FontWeight.w600, color: Palette.ink))
        : null,
    // List rows: dense text (13 / 12), less side padding, and at least 48 dp tall so each row is easy to tap.
    listTileTheme: compact
        ? const ListTileThemeData(dense: true, contentPadding: EdgeInsets.symmetric(horizontal: 12),
            minVerticalPadding: 4, minTileHeight: 48, horizontalTitleGap: 12, minLeadingWidth: 24)
        : null,
    // The quick choices above lists (Today, 7 days, …).
    chipTheme: compact
        ? const ChipThemeData(padding: EdgeInsets.symmetric(horizontal: 2), labelPadding: EdgeInsets.symmetric(horizontal: 6))
        : null,
    // The keyboard focus on rows and buttons: a clear green tint instead of the faint default grey.
    focusColor: Palette.green.withValues(alpha: 0.22),
    dividerColor: Palette.line,
    cardTheme: const CardThemeData(color: Palette.card, elevation: 0, margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(10)),
            side: BorderSide(color: Palette.line))),
    inputDecorationTheme: InputDecorationTheme(isDense: true, filled: true, fillColor: Palette.card, border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(borderSide: const BorderSide(color: Palette.green, width: 1.5)),
        contentPadding: compact
            ? const EdgeInsets.symmetric(horizontal: 10, vertical: 14)
            : const EdgeInsets.symmetric(horizontal: 12, vertical: 12)),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: Palette.green,
        padding: buttonPadding, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(foregroundColor: Palette.ink,
        side: const BorderSide(color: Palette.line), padding: buttonPadding,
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
