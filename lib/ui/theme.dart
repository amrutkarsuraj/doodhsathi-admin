import 'package:flutter/material.dart';

/// DoodhSathi's own colours, copied across so the two look like one family.
///
/// Copied and not shared on purpose. The licence format is shared because two
/// copies drifting apart would one day leave a paying dairy holding a key its
/// machine refuses. A colour drifting apart harms nobody, and sharing it would
/// mean refactoring a working app for the sake of a tool only its author sees.
class Brand {
  /// The app's default palette, 'doodh'.
  static const primary = Color(0xFF1E88E5);
  static const secondary = Color(0xFF43A047);

  static const background = Color(0xFFF4F7FA);
  static const card = Colors.white;
  static const ink = Color(0xFF1F2933);

  /// Dimmer ink, for labels and second lines.
  static const inkSoft = Color(0xFF5B6B7B);

  /// Lines between rows, and the sidebar's edge.
  static const line = Color(0xFFE2E8F0);

  /// Said the same way in both programs: green is in hand, red is wrong,
  /// amber is a warning that nothing has stopped yet.
  static const success = Color(0xFF2E7D32);
  static const danger = Color(0xFFC62828);
  static const warning = Color(0xFFE65100);

  static const sidebar = Color(0xFF13293D);
  static const sidebarInk = Color(0xFFD7E3EE);
}

/// Spacing, named rather than typed in. The app leaves these to each screen;
/// here they are fixed, because a register read every morning should not have
/// a different rhythm on every page.
class Gap {
  static const xs = 4.0;
  static const s = 8.0;
  static const m = 16.0;
  static const l = 24.0;
  static const xl = 32.0;
}

/// The narrowest the window is allowed to be, enforced on the window itself.
/// Below this a sidebar and a table of seven columns stop being readable.
const minimumWindow = Size(980, 660);

ThemeData adminTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.primary,
    primary: Brand.primary,
    secondary: Brand.secondary,
    error: Brand.danger,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Brand.background,
    cardColor: Brand.card,
    dividerColor: Brand.line,
    visualDensity: VisualDensity.standard,
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        fontSize: 24,
        fontWeight: FontWeight.w600,
        color: Brand.ink,
      ),
      titleLarge: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w600,
        color: Brand.ink,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Brand.ink,
      ),
      titleSmall: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
        color: Brand.inkSoft,
      ),
      bodyLarge: TextStyle(fontSize: 15, color: Brand.ink),
      bodyMedium: TextStyle(fontSize: 14, color: Brand.ink),
      bodySmall: TextStyle(fontSize: 12.5, color: Brand.inkSoft),
    ),
    cardTheme: CardThemeData(
      color: Brand.card,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: Brand.line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Brand.card,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Brand.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Brand.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: Brand.primary, width: 1.6),
      ),
      labelStyle: const TextStyle(color: Brand.inkSoft),
      helperStyle: const TextStyle(color: Brand.inkSoft, fontSize: 12),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 44),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 44),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        side: const BorderSide(color: Brand.line),
        foregroundColor: Brand.ink,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(64, 44),
        foregroundColor: Brand.inkSoft,
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Brand.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Brand.ink,
    ),
  );
}
