import 'package:flutter/material.dart';

class AppTheme {
  static const Color primaryTeal = Color(0xFF00A884);
  static const Color primaryDarkTeal = Color(0xFF008069);
  static const Color backgroundLight = Color(0xFFF0F2F5);
  static const Color backgroundDark = Color(0xFF121B22);
  static const Color surfaceDark = Color(0xFF1F2C34);
  static const Color cardDark = Color(0xFF233138);
  static const Color outgoingBubbleDark = Color(0xFF005C4B);
  static const Color incomingBubbleDark = Color(0xFF202C33);
  static const Color outgoingBubbleLight = Color(0xFFD9FDD3);
  static const Color incomingBubbleLight = Colors.white;

  static const Color statusConnected = Color(0xFF25D366);
  static const Color statusConnecting = Color(0xFFFFB74D);
  static const Color statusDisconnected = Color(0xFF9E9E9E);
  static const Color statusFailed = Color(0xFFEF5350);

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: primaryTeal,
      scaffoldBackgroundColor: backgroundDark,
      colorScheme: const ColorScheme.dark(
        primary: primaryTeal,
        secondary: primaryDarkTeal,
        surface: surfaceDark,
        surfaceContainerHighest: cardDark,
        onPrimary: Colors.white,
        onSurface: Color(0xFFE9EDEF),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surfaceDark,
        foregroundColor: Color(0xFFE9EDEF),
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
          color: Color(0xFFE9EDEF),
        ),
      ),
      cardTheme: CardTheme(
        color: cardDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryTeal,
        foregroundColor: Colors.white,
        elevation: 3,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardDark,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
        hintStyle: const TextStyle(color: Color(0xFF8696A0), fontSize: 15),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      ),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: primaryDarkTeal,
      scaffoldBackgroundColor: backgroundLight,
      colorScheme: const ColorScheme.light(
        primary: primaryDarkTeal,
        secondary: primaryTeal,
        surface: Colors.white,
        surfaceContainerHighest: Color(0xFFEFEFEF),
        onPrimary: Colors.white,
        onSurface: Color(0xFF111B21),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryDarkTeal,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
          color: Colors.white,
        ),
      ),
      cardTheme: CardTheme(
        color: Colors.white,
        elevation: 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryDarkTeal,
        foregroundColor: Colors.white,
        elevation: 3,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide.none,
        ),
        hintStyle: const TextStyle(color: Color(0xFF667781), fontSize: 15),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      ),
    );
  }
}
