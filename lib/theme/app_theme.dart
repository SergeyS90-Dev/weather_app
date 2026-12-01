import 'package:flutter/material.dart';

class AppTheme {
  static const background = Color(0xFF101923);
  static const surface = Color(0xFF1B2937);
  static const amber = Color(0xFFFFC46B);

  static ThemeData get atmospheric {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: amber,
          brightness: Brightness.dark,
        ).copyWith(
          primary: amber,
          onPrimary: const Color(0xFF30210C),
          surface: surface,
          onSurface: const Color(0xFFF2F5F8),
          onSurfaceVariant: const Color(0xFFBCCAD7),
          outline: const Color(0xFF74889A),
        );
    return ThemeData(
      useMaterial3: true,
      textTheme: const TextTheme(
        headlineMedium: TextStyle(color: Color(0xFFF2F5F8), fontSize: 28),
        titleLarge: TextStyle(color: Color(0xFFF2F5F8), fontSize: 22),
        titleMedium: TextStyle(color: Color(0xFFF2F5F8), fontSize: 16),
      ),
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      focusColor: amber.withValues(alpha: 0.24),
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: Color(0xFFF2F5F8),
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF14212E),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: amber, width: 2),
        ),
        contentPadding: const EdgeInsets.all(16),
        errorMaxLines: 3,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: amber,
          side: BorderSide(color: scheme.outline),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: const Color(0xFF4D3E28),
      ),
      dialogTheme: const DialogThemeData(backgroundColor: surface),
    );
  }
}
