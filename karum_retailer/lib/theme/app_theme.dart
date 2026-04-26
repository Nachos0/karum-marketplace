import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  static TextTheme _textTheme(bool isArabic) {
    if (isArabic) {
      return GoogleFonts.cairoTextTheme().copyWith(
        displayLarge: GoogleFonts.cairo(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.text, letterSpacing: -1),
        displayMedium: GoogleFonts.cairo(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.text, letterSpacing: -0.5),
        headlineLarge: GoogleFonts.cairo(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text),
        headlineMedium: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text),
        titleLarge: GoogleFonts.cairo(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.text),
        titleMedium: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text),
        bodyLarge: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.text),
        bodyMedium: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.text),
        labelLarge: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.surface),
        labelMedium: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSec),
        labelSmall: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textTer),
      );
    }
    return GoogleFonts.dmSansTextTheme().copyWith(
      displayLarge: GoogleFonts.dmSans(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.text, letterSpacing: -1),
      displayMedium: GoogleFonts.dmSans(fontSize: 26, fontWeight: FontWeight.w900, color: AppColors.text, letterSpacing: -0.5),
      headlineLarge: GoogleFonts.dmSans(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text),
      headlineMedium: GoogleFonts.dmSans(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text),
      titleLarge: GoogleFonts.dmSans(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.text),
      titleMedium: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text),
      bodyLarge: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.text),
      bodyMedium: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.text),
      labelLarge: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.surface),
      labelMedium: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSec),
      labelSmall: GoogleFonts.dmSans(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textTer),
    );
  }

  static ThemeData build({bool isArabic = false}) {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.accent,
        surface: AppColors.surface,
        error: AppColors.error,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: AppColors.text,
      ),
      scaffoldBackgroundColor: AppColors.bg,
      textTheme: _textTheme(isArabic),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.text,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: isArabic
            ? GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text)
            : GoogleFonts.dmSans(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.primary, width: 1.5)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          padding: const EdgeInsets.symmetric(vertical: 16),
          textStyle: isArabic
              ? GoogleFonts.cairo(fontSize: 17, fontWeight: FontWeight.w700)
              : GoogleFonts.dmSans(fontSize: 17, fontWeight: FontWeight.w700),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: Colors.white,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textTer,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
    );
  }
}
