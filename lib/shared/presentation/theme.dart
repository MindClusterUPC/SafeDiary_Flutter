import 'package:flutter/material.dart';

abstract final class ClinicalColors {
  static const background = Color(0xFFF9F9FF),
      navy = Color(0xFF01284B),
      teal = Color(0xFF005E53),
      mint = Color(0xFFDFF5EF),
      soft = Color(0xFFF0F3FF),
      blue = Color(0xFFE3ECFF),
      text = Color(0xFF0D2142),
      secondary = Color(0xFF64748B),
      border = Color(0xFFDCE3EE),
      error = Color(0xFFC92327),
      amber = Color(0xFF8A5A10),
      amberBg = Color(0xFFFFF3D7);
}

ThemeData clinicalTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: ClinicalColors.teal,
    primary: ClinicalColors.navy,
    secondary: ClinicalColors.teal,
    surface: Colors.white,
    error: ClinicalColors.error,
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'RobotoFlex',
    scaffoldBackgroundColor: ClinicalColors.background,
  );
  final rounded = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(18),
  );
  return base.copyWith(
    textTheme: base.textTheme
        .apply(
          bodyColor: ClinicalColors.text,
          displayColor: ClinicalColors.navy,
        )
        .copyWith(
          headlineMedium: const TextStyle(
            fontFamily: 'RobotoFlex',
            fontSize: 26,
            height: 1.2,
            fontWeight: FontWeight.w700,
            color: ClinicalColors.navy,
          ),
          titleLarge: const TextStyle(
            fontFamily: 'RobotoFlex',
            fontSize: 19,
            height: 1.3,
            fontWeight: FontWeight.w700,
            color: ClinicalColors.navy,
          ),
          titleMedium: const TextStyle(
            fontFamily: 'RobotoFlex',
            fontSize: 16,
            height: 1.3,
            fontWeight: FontWeight.w600,
            color: ClinicalColors.navy,
          ),
          bodyMedium: const TextStyle(
            fontFamily: 'RobotoFlex',
            fontSize: 14,
            height: 1.45,
            color: ClinicalColors.text,
          ),
          bodySmall: const TextStyle(
            fontFamily: 'RobotoFlex',
            fontSize: 12,
            height: 1.4,
            color: ClinicalColors.secondary,
          ),
        ),
    appBarTheme: const AppBarTheme(
      backgroundColor: ClinicalColors.background,
      foregroundColor: ClinicalColors.navy,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.all(16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: ClinicalColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: ClinicalColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: ClinicalColors.teal, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 50),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(
          fontFamily: 'RobotoFlex',
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: const StadiumBorder(),
        side: const BorderSide(color: ClinicalColors.border),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      margin: EdgeInsets.zero,
      shape: rounded.copyWith(
        side: const BorderSide(color: ClinicalColors.border),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: ClinicalColors.border,
      thickness: 1,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: ClinicalColors.mint,
      height: 76,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: 'RobotoFlex',
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected)
              ? ClinicalColors.teal
              : ClinicalColors.secondary,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: ClinicalColors.navy,
      shape: rounded,
    ),
  );
}
