import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

// Colors taken from index.html
class NeshColors {
  static const marigold = Color(0xFFF2B705);
  static const header = Color(0xFFFFD21F);
  static const ink = Color(0xFF2B2410);
  static const leaf = Color(0xFF1BA672);
  static const chili = Color(0xFFC97F00);
  static const fieldBg = Color(0xFFFFF8DF);
  static const fieldBorder = Color(0xFFF2E2A6);
}

ThemeData neshTheme() => ThemeData(
      useMaterial3: true,
      fontFamily: GoogleFonts.inter().fontFamily,
      scaffoldBackgroundColor: Colors.white,
      colorScheme: ColorScheme.fromSeed(
        seedColor: NeshColors.marigold,
        primary: NeshColors.marigold,
        onPrimary: NeshColors.ink,
        surface: Colors.white,
        onSurface: NeshColors.ink,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: NeshColors.header,
        foregroundColor: NeshColors.ink,
      ),
    );
