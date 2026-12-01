import 'package:flutter/material.dart';

class Px {
  static const ink = Color(0xFF1B1B2F);
  static const purple = Color(0xFF6C4DF6);
  static const deepPurple = Color(0xFF3B2F6B);
  static const cream = Color(0xFFFFF8E7);
  static const night = Color(0xFF14121F);
  static const nightCard = Color(0xFF1F1B33);
  static const yellow = Color(0xFFFFD93D);

  // Status colors (consistent in light and dark)
  static const green = Color(0xFF2EAD5B);
  static const red = Color(0xFFE0453A);
  static const blue = Color(0xFF3D7BFF);
  static const orange = Color(0xFFF08A00);
  static const violet = Color(0xFF8E44EC);
  static const grey = Color(0xFF7D8298);
}

Color statusColor(String s) {
  switch (s) {
    case 'Selected':
      return Px.green;
    case 'Rejected':
      return Px.red;
    case 'Applied':
      return Px.blue;
    case 'Exam Scheduled':
      return Px.orange;
    case 'Interview':
      return Px.violet;
    default:
      return Px.grey; // Draft
  }
}

Color paymentColor(bool paid) => paid ? Px.green : Px.red;

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(seedColor: Px.purple, brightness: b);
  final borderColor = dark ? Colors.white24 : Px.ink;
  OutlineInputBorder ob(Color c, double w) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(6),
        borderSide: BorderSide(color: c, width: w),
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? Px.night : Px.cream,
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? Px.night : Px.cream,
      foregroundColor: dark ? Colors.white : Px.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'monospace',
        fontWeight: FontWeight.w800,
        fontSize: 18,
        color: dark ? Colors.white : Px.ink,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? Px.nightCard : Colors.white,
      border: ob(borderColor, 2),
      enabledBorder: ob(borderColor, 2),
      focusedBorder: ob(Px.purple, 2.5),
      errorBorder: ob(Px.red, 2),
      focusedErrorBorder: ob(Px.red, 2.5),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? Px.nightCard : Colors.white,
      indicatorColor: Px.purple.withAlpha(70),
      labelTextStyle: const WidgetStatePropertyAll(
        TextStyle(fontFamily: 'monospace', fontSize: 10, fontWeight: FontWeight.w700),
      ),
    ),
  );
}
