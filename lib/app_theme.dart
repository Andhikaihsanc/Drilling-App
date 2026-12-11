import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const primary = Color(0xFF214B60);
  static const background = Color(0xFFF5F7F9);
  static const ink = Color(0xFF192A38);
  static const muted = Color(0xFF526675);
  static const border = Color(0xFFD7DFE5);
  static const tint = Color(0xFFEAF1F5);
  static const success = Color(0xFF26734C);
  static const warning = Color(0xFF925A13);

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(seedColor: primary).copyWith(
      primary: primary,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: ink,
      onSurfaceVariant: muted,
      outline: border,
      secondaryContainer: tint,
      onSecondaryContainer: primary,
    );
    OutlineInputBorder outline(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: color, width: width),
        );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: ink,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: border),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 16,
        ),
        border: outline(border),
        enabledBorder: outline(border),
        focusedBorder: outline(primary, 1.5),
        errorBorder: outline(scheme.error),
        focusedErrorBorder: outline(scheme.error, 1.5),
        prefixIconColor: muted,
        labelStyle: const TextStyle(color: muted),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: shape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: shape,
          side: const BorderSide(color: border),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
      dividerTheme: const DividerThemeData(color: border, thickness: 1),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        showDragHandle: true,
      ),
    );
  }

  static ThemeData get dark {
    const darkBackground = Color(0xFF0D171D);
    const darkSurface = Color(0xFF17242B);
    const darkSurfaceVariant = Color(0xFF22343D);
    const darkOutline = Color(0xFF5A7480);
    const darkPrimary = Color(0xFF91D5F0);
    const darkOnSurface = Color(0xFFE7EEF2);
    const darkOnSurfaceVariant = Color(0xFFB8C9D1);
    final scheme =
        ColorScheme.fromSeed(
          seedColor: primary,
          brightness: Brightness.dark,
        ).copyWith(
          primary: darkPrimary,
          onPrimary: const Color(0xFF003548),
          surface: darkSurface,
          onSurface: darkOnSurface,
          onSurfaceVariant: darkOnSurfaceVariant,
          outline: darkOutline,
          secondaryContainer: const Color(0xFF285B6E),
          onSecondaryContainer: const Color(0xFFD5ECF7),
        );
    final darkTextTheme = light.textTheme.apply(
      bodyColor: darkOnSurface,
      displayColor: darkOnSurface,
    );
    return light.copyWith(
      brightness: Brightness.dark,
      colorScheme: scheme,
      textTheme: darkTextTheme,
      primaryTextTheme: darkTextTheme,
      scaffoldBackgroundColor: darkBackground,
      appBarTheme: const AppBarTheme(
        backgroundColor: darkSurface,
        foregroundColor: darkOnSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: darkOnSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: darkOutline),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: darkSurfaceVariant,
        disabledColor: darkSurfaceVariant.withValues(alpha: .45),
        selectedColor: scheme.secondaryContainer,
        secondarySelectedColor: scheme.secondaryContainer,
        labelStyle: const TextStyle(color: darkOnSurface),
        secondaryLabelStyle: const TextStyle(color: Color(0xFFD5ECF7)),
        side: BorderSide(color: darkOutline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? scheme.onSecondaryContainer
                : scheme.onSurface;
          }),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected)
                ? scheme.secondaryContainer
                : darkSurfaceVariant;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: darkOutline)),
        ),
      ),
      inputDecorationTheme: light.inputDecorationTheme.copyWith(
        fillColor: darkSurfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: darkOutline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: darkOutline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: darkPrimary, width: 1.5),
        ),
        prefixIconColor: darkOnSurfaceVariant,
        labelStyle: const TextStyle(color: darkOnSurfaceVariant),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: darkSurface,
        showDragHandle: true,
      ),
    );
  }
}
