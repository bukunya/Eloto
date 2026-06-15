import 'package:flutter/material.dart';

class AppTheme {
  static const Color lightBackground = Color(0xFFFFFFFF);
  static const Color lightForeground = Color(0xFF09090B);
  static const Color lightMuted = Color(0xFFF4F4F5);
  static const Color lightMutedForeground = Color(0xFF71717A);
  static const Color lightBorder = Color(0xFFE4E4E7);
  static const Color lightPrimary = Color(0xFF18181B);
  static const Color lightPrimaryForeground = Color(0xFFFAFAFA);
  static const Color lightDestructive = Color(0xFFEF4444);

  static const Color darkBackground = Color(0xFF09090B);
  static const Color darkForeground = Color(0xFFFAFAFA);
  static const Color darkMuted = Color(0xFF27272A);
  static const Color darkMutedForeground = Color(0xFFA1A1AA);
  static const Color darkBorder = Color(0xFF27272A);
  static const Color darkPrimary = Color(0xFFFAFAFA);
  static const Color darkPrimaryForeground = Color(0xFF18181B);
  static const Color darkDestructive = Color(0xFF7F1D1D);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: lightBackground,
      colorScheme: const ColorScheme.light(
        primary: lightPrimary,
        onPrimary: lightPrimaryForeground,
        surface: lightBackground,
        onSurface: lightForeground,
        error: lightDestructive,
        outline: lightBorder,
        surfaceContainerHighest: lightMuted,
        onSurfaceVariant: lightMutedForeground,
      ),
      textTheme: _textTheme(lightForeground, lightMutedForeground),
      appBarTheme: const AppBarTheme(
        backgroundColor: lightBackground,
        foregroundColor: lightForeground,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: lightBackground,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: lightBorder),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: lightPrimary,
          foregroundColor: lightPrimaryForeground,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: lightPrimary),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: darkPrimary,
        onPrimary: darkPrimaryForeground,
        surface: darkBackground,
        onSurface: darkForeground,
        error: darkDestructive,
        outline: darkBorder,
        surfaceContainerHighest: darkMuted,
        onSurfaceVariant: darkMutedForeground,
      ),
      textTheme: _textTheme(darkForeground, darkMutedForeground),
      appBarTheme: const AppBarTheme(
        backgroundColor: darkBackground,
        foregroundColor: darkForeground,
        elevation: 0,
        centerTitle: false,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: darkBackground,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: darkBorder),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: darkPrimary,
          foregroundColor: darkPrimaryForeground,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: darkPrimary),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
    );
  }

  static TextTheme _textTheme(Color fg, Color mutedFg) {
    return TextTheme(
      displayLarge: TextStyle(
        color: fg,
        fontWeight: FontWeight.bold,
        letterSpacing: -0.02,
      ),
      displayMedium: TextStyle(
        color: fg,
        fontWeight: FontWeight.bold,
        letterSpacing: -0.02,
      ),
      displaySmall: TextStyle(color: fg, fontWeight: FontWeight.w600),
      headlineLarge: TextStyle(color: fg, fontWeight: FontWeight.w600),
      headlineMedium: TextStyle(color: fg, fontWeight: FontWeight.w600),
      headlineSmall: TextStyle(color: fg, fontWeight: FontWeight.w600),
      titleLarge: TextStyle(color: fg, fontWeight: FontWeight.w600),
      titleMedium: TextStyle(color: fg, fontWeight: FontWeight.w600),
      titleSmall: TextStyle(color: fg, fontWeight: FontWeight.w500),
      bodyLarge: TextStyle(color: fg),
      bodyMedium: TextStyle(color: fg),
      bodySmall: TextStyle(color: mutedFg),
      labelLarge: TextStyle(color: fg, fontWeight: FontWeight.w500),
      labelMedium: TextStyle(color: fg, fontWeight: FontWeight.w500),
      labelSmall: TextStyle(color: mutedFg, fontWeight: FontWeight.w500),
    );
  }
}
