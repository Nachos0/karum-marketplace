import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  // ── Base text theme ───────────────────────────────────────────────────────
  // Cairo  → headings, titles, prices, hero numbers (700+)
  // Tajawal → body text, labels, descriptions (400/500/600)

  static TextTheme _buildTextTheme() {
    return TextTheme(
      // Display — Cairo heavy (hero numbers, splash)
      displayLarge:  GoogleFonts.cairo(fontSize: 36, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.2),
      displayMedium: GoogleFonts.cairo(fontSize: 30, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.2),
      displaySmall:  GoogleFonts.cairo(fontSize: 26, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.3),

      // Headlines — Cairo bold (section titles, screen headings)
      headlineLarge:  GoogleFonts.cairo(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.3),
      headlineMedium: GoogleFonts.cairo(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.3),
      headlineSmall:  GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.4),

      // Titles — Cairo semibold (card titles, AppBar)
      titleLarge:  GoogleFonts.cairo(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink, height: 1.4),
      titleMedium: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink, height: 1.4),
      titleSmall:  GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink, height: 1.4),

      // Body — Tajawal regular (descriptions, content)
      bodyLarge:   GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w400, color: AppColors.ink,      height: 1.6),
      bodyMedium:  GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w400, color: AppColors.ink,      height: 1.6),
      bodySmall:   GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w400, color: AppColors.inkMuted, height: 1.5),

      // Labels — Tajawal medium (buttons, chips, nav)
      labelLarge:  GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.ink, height: 1.4),
      labelMedium: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.ink, height: 1.4),
      labelSmall:  GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.inkMuted, height: 1.4),
    );
  }

  // ── Main theme ────────────────────────────────────────────────────────────
  static ThemeData light() {
    final textTheme = _buildTextTheme();

    return ThemeData(
      useMaterial3: true,

      // Colour scheme
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary:         AppColors.copper,
        onPrimary:       AppColors.inkOnCopper,
        primaryContainer:AppColors.copperTint,
        onPrimaryContainer: AppColors.copperDark,
        secondary:       AppColors.copperLight,
        onSecondary:     AppColors.inkOnCopper,
        secondaryContainer: AppColors.copperTint,
        onSecondaryContainer: AppColors.copperDark,
        surface:         AppColors.warmWhite,
        onSurface:       AppColors.ink,
        error:           AppColors.danger,
        onError:         AppColors.inkOnCopper,
      ),

      scaffoldBackgroundColor: AppColors.warmWhite,
      primaryColor: AppColors.copper,
      textTheme: textTheme,

      // ── AppBar ──────────────────────────────────────────────────────────
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.warmWhite,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.copper),
        actionsIconTheme: const IconThemeData(color: AppColors.copper),
        titleTextStyle: GoogleFonts.cairo(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
      ),

      // ── Bottom nav ──────────────────────────────────────────────────────
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.cardWhite,
        selectedItemColor: AppColors.copper,
        unselectedItemColor: AppColors.inkMuted,
        selectedLabelStyle: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle: GoogleFonts.tajawal(fontSize: 11, fontWeight: FontWeight.w400),
        elevation: 12,
        type: BottomNavigationBarType.fixed,
      ),

      // ── Elevated button ─────────────────────────────────────────────────
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.copper,
          foregroundColor: AppColors.inkOnCopper,
          disabledBackgroundColor: AppColors.copperLight,
          disabledForegroundColor: AppColors.inkOnCopper,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          textStyle: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w700),
          minimumSize: const Size(0, 48),
        ),
      ),

      // ── Outlined button ─────────────────────────────────────────────────
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.copper,
          side: const BorderSide(color: AppColors.copper, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          textStyle: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w700),
          minimumSize: const Size(0, 48),
        ),
      ),

      // ── Text button ─────────────────────────────────────────────────────
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.copper,
          textStyle: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.w700),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        ),
      ),

      // ── Input decoration ────────────────────────────────────────────────
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.bgGrey,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.copper, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.danger, width: 2),
        ),
        hintStyle: GoogleFonts.tajawal(color: AppColors.inkLight, fontSize: 14),
        labelStyle: GoogleFonts.tajawal(color: AppColors.inkMuted, fontSize: 14),
        errorStyle: GoogleFonts.tajawal(color: AppColors.danger, fontSize: 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),

      // ── Card ────────────────────────────────────────────────────────────
      cardTheme: CardThemeData(
        color: AppColors.cardWhite,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        margin: EdgeInsets.zero,
        shadowColor: AppColors.shadowLight,
      ),

      // ── Chip ────────────────────────────────────────────────────────────
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.bgGrey,
        selectedColor: AppColors.copper,
        disabledColor: AppColors.bgGrey,
        labelStyle: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w500),
        secondaryLabelStyle: GoogleFonts.tajawal(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.inkOnCopper),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(50),
          side: BorderSide.none,
        ),
        showCheckmark: false,
      ),

      // ── Divider ─────────────────────────────────────────────────────────
      dividerTheme: const DividerThemeData(
        color: Color(0xFFEEEEEE),
        thickness: 1,
        space: 0,
      ),

      // ── Tab bar ─────────────────────────────────────────────────────────
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.copper,
        unselectedLabelColor: AppColors.inkMuted,
        indicatorColor: AppColors.copper,
        labelStyle: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.w700),
        unselectedLabelStyle: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w400),
        indicatorSize: TabBarIndicatorSize.label,
      ),

      // ── SnackBar ────────────────────────────────────────────────────────
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: GoogleFonts.tajawal(color: AppColors.inkOnCopper, fontSize: 14),
        actionTextColor: AppColors.copperLight,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),

      // ── Progress indicator ───────────────────────────────────────────────
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.copper,
      ),

      // ── Icon ────────────────────────────────────────────────────────────
      iconTheme: const IconThemeData(
        color: AppColors.inkMuted,
        size: 24,
      ),

      // ── List tile ───────────────────────────────────────────────────────
      listTileTheme: ListTileThemeData(
        titleTextStyle: GoogleFonts.tajawal(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.ink),
        subtitleTextStyle: GoogleFonts.tajawal(fontSize: 13, color: AppColors.inkMuted),
        iconColor: AppColors.copper,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
    );
  }
}
