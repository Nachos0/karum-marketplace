import 'package:flutter/material.dart';

abstract final class AppColors {
  // Brand
  static const primary = Color(0xFF1B294B);
  static const secondary = Color(0xFFC68346);

  // Canvas / surfaces
  static const bg = Color(0xFFF8FAFC);
  static const surface = Color(0xFFFFFFFF);
  static const surface2 = Color(0xFFF1F5F9);
  static const surface3 = Color(0xFFE2E8F0);

  // Ink (text hierarchy)
  static const ink = Color(0xFF111827);
  static const ink2 = Color(0xFF334155);
  static const ink3 = Color(0xFF64748B);
  static const ink4 = Color(0xFF94A3B8);

  // Lines / dividers
  static const line = Color(0xFFE5E7EB);
  static const line2 = Color(0xFFF1F5F9);

  // Brand aliases for compatibility
  static const brand = secondary;
  static const brand2 = Color(0xFFAD6D34);
  static const brand3 = Color(0xFF8E5726);
  static const brandTint = Color(0xFFF8EFE5);
  static const brandSoft = Color(0xFFEDD9C4);

  // Semantic
  static const green = Color(0xFF16A34A);
  static const greenSoft = Color(0xFFDCFCE7);
  static const amber = Color(0xFFF59E0B);
  static const amberSoft = Color(0xFFFEF3C7);
  static const red = Color(0xFFDC2626);
  static const redSoft = Color(0xFFFEE2E2);
  static const blue = Color(0xFF1F5FCF);
  static const blueSoft = Color(0xFFDDE7FA);
  static const gold = Color(0xFFC28B2D);

  // Countdown coral (≤5s on confirm order screen)
  static const coral = Color(0xFFFF7A5C);
}
