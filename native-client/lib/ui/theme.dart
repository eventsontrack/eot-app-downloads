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

  static ThemeData dark({bool glassChrome = false}) {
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
    final inputFill = glassChrome ? const Color(0x66524F5B) : panel;
    final inputBorder = glassChrome ? const Color(0x66FFFFFF) : border;
    final chipFill = glassChrome ? const Color(0x553E3B47) : panel;
    final chipSelected = glassChrome ? const Color(0x664F3A70) : purple;
    final sheetSurface = glassChrome ? const Color(0xF21B1822) : panel;
    final glassBorder = glassChrome ? const Color(0x66FFFFFF) : border;
    final filledActionStyle = glassChrome
        ? FilledButton.styleFrom(
            backgroundColor: const Color(0x663E3B47),
            foregroundColor: silver,
            disabledBackgroundColor: const Color(0x332C2932),
            disabledForegroundColor: muted,
            padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: glassBorder),
            ),
          )
        : null;
    final outlinedActionStyle = glassChrome
        ? OutlinedButton.styleFrom(
            backgroundColor: const Color(0x223E3B47),
            foregroundColor: silver,
            side: BorderSide(color: glassBorder),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          )
        : null;
    final textActionStyle = glassChrome
        ? TextButton.styleFrom(
            foregroundColor: purple,
            overlayColor: purple.withValues(alpha: .12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          )
        : null;
    final glassIconStyle = glassChrome
        ? IconButton.styleFrom(
            foregroundColor: silver,
            backgroundColor: const Color(0x22FFFFFF),
            side: BorderSide(color: glassBorder),
          )
        : null;
    final segmentedActionStyle = glassChrome
        ? ButtonStyle(
            backgroundColor: WidgetStateProperty.resolveWith((states) =>
                states.contains(WidgetState.selected)
                    ? const Color(0x664F3A70)
                    : const Color(0x223E3B47)),
            foregroundColor: WidgetStateProperty.resolveWith((states) =>
                states.contains(WidgetState.selected) ? silver : muted),
            side: WidgetStateProperty.resolveWith((states) => BorderSide(
                  color: states.contains(WidgetState.selected)
                      ? purple.withValues(alpha: .65)
                      : glassBorder,
                )),
            shape: WidgetStateProperty.all(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          )
        : null;

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: ink,
      dividerColor: border,
      cardColor: panel,
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: sheetSurface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(style: filledActionStyle),
      outlinedButtonTheme: OutlinedButtonThemeData(style: outlinedActionStyle),
      textButtonTheme: TextButtonThemeData(style: textActionStyle),
      iconButtonTheme: IconButtonThemeData(style: glassIconStyle),
      segmentedButtonTheme: SegmentedButtonThemeData(style: segmentedActionStyle),
      popupMenuTheme: PopupMenuThemeData(
        color: sheetSurface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: inputBorder),
        ),
        textStyle: const TextStyle(color: silver),
      ),
      splashColor: purple.withValues(alpha: .10),
      highlightColor: purple.withValues(alpha: .04),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: purple,
        selectionColor: Color(0x557F55B5),
        selectionHandleColor: purple,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        hintStyle: const TextStyle(color: muted),
        labelStyle: const TextStyle(color: muted),
        prefixIconColor: muted,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: purple, width: 1.4),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: chipFill,
        selectedColor: chipSelected,
        disabledColor: raised,
        side: BorderSide(color: inputBorder),
        labelStyle: const TextStyle(color: silver, fontWeight: FontWeight.w600),
        secondaryLabelStyle: TextStyle(color: glassChrome ? silver : ink, fontWeight: FontWeight.w700),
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
