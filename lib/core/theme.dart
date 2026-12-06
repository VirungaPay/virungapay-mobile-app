import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class VpColors {
  static const cream = Color(0xFFF6F1E7);
  static const ink = Color(0xFF1C2416);
  static const forest = Color(0xFF1F4D3A);
  static const gold = Color(0xFFE2B15A);
  static const inkMuted = Color(0x661C2416);
}

ThemeData buildVirungaTheme() {
  final sans = GoogleFonts.openSansTextTheme();
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: VpColors.cream,
    colorScheme: const ColorScheme.light(
      primary: VpColors.forest,
      secondary: VpColors.gold,
      surface: Colors.white,
      onPrimary: Colors.white,
      onSecondary: VpColors.ink,
      onSurface: VpColors.ink,
      outline: VpColors.ink,
    ),
    textTheme: sans.apply(
      bodyColor: VpColors.ink,
      displayColor: VpColors.ink,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: VpColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: const BorderSide(color: VpColors.ink, width: 2),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: const BorderSide(color: VpColors.ink, width: 2),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.zero,
        borderSide: const BorderSide(color: VpColors.ink, width: 2),
      ),
    ),
  );

  return base.copyWith(
    textTheme: base.textTheme.copyWith(
      bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 16),
      bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 14),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.bold,
        fontSize: 24,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.bold,
        fontSize: 18,
      ),
      labelSmall: base.textTheme.labelSmall?.copyWith(
        fontWeight: FontWeight.bold,
        letterSpacing: 0.8,
        fontSize: 11,
      ),
    ),
  );
}

TextStyle monoStyle({
  double fontSize = 14,
  FontWeight weight = FontWeight.w500,
  Color color = VpColors.ink,
}) {
  return GoogleFonts.robotoMono(
    fontSize: fontSize,
    fontWeight: weight,
    color: color,
  );
}
