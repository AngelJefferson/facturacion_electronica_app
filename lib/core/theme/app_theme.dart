import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData _build(Brightness b) {
    final cs = ColorScheme.fromSeed(
        seedColor: const Color(0xFF1B5E9E), brightness: b);
    return ThemeData(
      useMaterial3: true,
      colorScheme: cs,
      appBarTheme: const AppBarTheme(centerTitle: false),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        isDense: true,
      ),
    );
  }

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);
}
