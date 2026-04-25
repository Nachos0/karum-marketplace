import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ── Primary palette ───────────────────────────────────────────────────────
  static const Color copper      = Color(0xFFB87333);
  static const Color copperLight = Color(0xFFD4956A);
  static const Color copperDark  = Color(0xFF8B5A2B);

  // ── Surfaces ──────────────────────────────────────────────────────────────
  static const Color warmWhite   = Color(0xFFFDF6EC); // scaffold background
  static const Color cardWhite   = Color(0xFFFFFFFF); // card interiors only
  static const Color bgGrey      = Color(0xFFF4F6F8); // input fields, shimmer

  // ── Ink ───────────────────────────────────────────────────────────────────
  static const Color ink         = Color(0xFF1C1C1E);
  static const Color inkMuted    = Color(0xFF6B6B6B);
  static const Color inkLight    = Color(0xFFAAAAAA);
  static const Color inkOnCopper = Color(0xFFFFFFFF);

  // ── Semantic ──────────────────────────────────────────────────────────────
  static const Color success     = Color(0xFF3A7D44);
  static const Color warning     = Color(0xFFD4860B);
  static const Color danger      = Color(0xFFC0392B);
  static const Color info        = Color(0xFF1565C0);

  // ── Semantic tints (10% opacity fills for badges/chips) ───────────────────
  static const Color successTint = Color(0xFFEAF4EB);
  static const Color warningTint = Color(0xFFFDF3E3);
  static const Color dangerTint  = Color(0xFFFBEAE8);
  static const Color copperTint  = Color(0xFFFDE8D7);

  // ── Shadows ───────────────────────────────────────────────────────────────
  static const Color shadowLight = Color(0x0F000000); // 6% black
  static const Color shadowMid   = Color(0x1A000000); // 10% black

  // ── Gradients ─────────────────────────────────────────────────────────────
  static const LinearGradient copperGradient = LinearGradient(
    colors: [copper, copperDark],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
  );

  static const LinearGradient copperGradientHoriz = LinearGradient(
    colors: [copper, copperLight],
    begin: Alignment.centerRight,
    end: Alignment.centerLeft,
  );

  static const LinearGradient copperGradientBanner = LinearGradient(
    colors: [copperDark, copper, copperLight],
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    stops: [0.0, 0.5, 1.0],
  );
}
