import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

// Cairo  → all Arabic UI text
// IBM Plex Mono → all numerals, SKUs, IDs, eyebrows
abstract final class AppTypography {
  static TextStyle cairo({
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w400,
    Color color = AppColors.ink,
    double? letterSpacing,
    double? height,
  }) =>
      GoogleFonts.cairo(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
      );

  static TextStyle mono({
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.w600,
    Color color = AppColors.ink,
    double? letterSpacing,
  }) =>
      GoogleFonts.ibmPlexMono(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: letterSpacing,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  // ── Named tokens ──────────────────────────────────────────────

  // Display — hero numbers, login title
  static TextStyle get displayXl => cairo(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -0.6);
  static TextStyle get displayLg => cairo(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: -0.4);

  // Headings
  static TextStyle get h1 => cairo(fontSize: 15.5, fontWeight: FontWeight.w800, letterSpacing: -0.2);
  static TextStyle get h2 => cairo(fontSize: 14,   fontWeight: FontWeight.w800, letterSpacing: -0.2);
  static TextStyle get h3 => cairo(fontSize: 12.5, fontWeight: FontWeight.w800);

  // Body
  static TextStyle get body  => cairo(fontSize: 13, fontWeight: FontWeight.w400, height: 1.6);
  static TextStyle get bodyMd => cairo(fontSize: 12, fontWeight: FontWeight.w500, height: 1.55);
  static TextStyle get bodySm => cairo(fontSize: 11, fontWeight: FontWeight.w500, height: 1.55);

  // Meta / captions
  static TextStyle get meta   => cairo(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.ink3);
  static TextStyle get metaSm => cairo(fontSize: 10,   fontWeight: FontWeight.w600, color: AppColors.ink3);
  static TextStyle get metaXs => cairo(fontSize: 9.5,  fontWeight: FontWeight.w600, color: AppColors.ink3);

  // Mono tokens
  static TextStyle get monoPrice => mono(fontSize: 14, fontWeight: FontWeight.w800);
  static TextStyle get monoPriceLg => mono(fontSize: 24, fontWeight: FontWeight.w900, letterSpacing: -0.5);
  static TextStyle get monoCountdown => mono(fontSize: 54, fontWeight: FontWeight.w900, letterSpacing: -2);
  static TextStyle get monoEyebrow => mono(
    fontSize: 10,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.18 * 10, // 0.18em at 10px
    color: AppColors.ink3,
  );
  static TextStyle get monoBadge => mono(fontSize: 9.5, fontWeight: FontWeight.w700);
  static TextStyle get monoSku   => mono(fontSize: 11,  fontWeight: FontWeight.w500, color: AppColors.ink3);

  // Card title
  static TextStyle get cardTitle => cairo(fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: -0.2);
  static TextStyle get sectionTitle => cairo(fontSize: 15, fontWeight: FontWeight.w800, letterSpacing: -0.2);

  // Button
  static TextStyle get btnPrimary => cairo(fontSize: 14, fontWeight: FontWeight.w800);
  static TextStyle get btnSecondary => cairo(fontSize: 12.5, fontWeight: FontWeight.w700);
  static TextStyle get btnSm => cairo(fontSize: 11, fontWeight: FontWeight.w700);

  // Nav label
  static TextStyle get navLabel => cairo(fontSize: 10, fontWeight: FontWeight.w500);
  static TextStyle get navLabelActive => cairo(fontSize: 10, fontWeight: FontWeight.w700);
}
