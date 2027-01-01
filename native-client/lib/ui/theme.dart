import 'package:flutter/material.dart';

class EotTheme {
  static const ink = Color(0xFF08070D);
  static const panel = Color(0xFF14101B);
  static const raised = Color(0xFF1D1727);
  static const purple = Color(0xFFB995FF);
  static const purpleDeep = Color(0xFF8755C9);
  static const silver = Color(0xFFE7E2ED);
  static const muted = Color(0xFF9B93A5);
  static const border = Color(0xFF393143);

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: purple,
      brightness: Brightness.dark,
    ).copyWith(
      primary: purple,
      secondary: Color(0xFFD0B6FF),
      surface: panel,
      onSurface: silver,
      outline: border,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: ink,
      dividerColor: border,
      cardColor: panel,
      splashColor: purple.withValues(alpha: .10),
      highlightColor: purple.withValues(alpha: .04),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: purple,
        selectionColor: Color(0x557F55B5),
        selectionHandleColor: purple,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: panel,
        hintStyle: const TextStyle(color: muted),
        labelStyle: const TextStyle(color: muted),
        prefixIconColor: muted,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: purple, width: 1.4),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: panel,
        selectedColor: purple,
        disabledColor: raised,
        side: const BorderSide(color: border),
        labelStyle: const TextStyle(color: silver, fontWeight: FontWeight.w600),
        secondaryLabelStyle: const TextStyle(color: ink, fontWeight: FontWeight.w700),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        shape: const StadiumBorder(),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: ink,
        foregroundColor: silver,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }
}
