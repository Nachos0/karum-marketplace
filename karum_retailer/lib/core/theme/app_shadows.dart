import 'package:flutter/material.dart';

abstract final class AppShadows {
  // Soft warm card shadow
  static const card = [
    BoxShadow(color: Color(0x0A1B294B), blurRadius: 12, offset: Offset(0, 4)),
  ];

  // Bottom nav lift
  static const navBar = [
    BoxShadow(
      color: Color(0x141B294B),
      blurRadius: 20,
      spreadRadius: -12,
      offset: Offset(0, -8),
    ),
  ];

  // Merchant logo colored glow — generated per-merchant at runtime
  static List<BoxShadow> merchantLogo(Color color) => [
    BoxShadow(
      color: color.withValues(alpha: 0.4),
      blurRadius: 12,
      spreadRadius: -4,
      offset: const Offset(0, 4),
    ),
  ];

  // Pressed / active icon button
  static const iconBtn = [
    BoxShadow(color: Color(0x081B294B), blurRadius: 8, offset: Offset(0, 2)),
  ];

  // Toast
  static const toast = [
    BoxShadow(
      color: Color(0x661B294B),
      blurRadius: 30,
      spreadRadius: -8,
      offset: Offset(0, 12),
    ),
  ];
}
