import 'package:flutter/material.dart';

abstract final class AppRadius {
  // Core radius scale
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;

  // Backward-compatible aliases
  static const double card = lg;
  static const double cardLg = 16;
  static const double cardXl = xl;

  // Buttons
  static const double pill = 24;
  static const double btn = md;

  // Inputs
  static const double input = md;

  // Small elements
  static const double chip = md;
  static const double badge = sm;
  static const double tag = sm;

  // Convenience BorderRadius objects
  static const allCard = BorderRadius.all(Radius.circular(lg));
  static const allCardLg = BorderRadius.all(Radius.circular(cardLg));
  static const allCardXl = BorderRadius.all(Radius.circular(cardXl));
  static const allPill = BorderRadius.all(Radius.circular(pill));
  static const allBtn = BorderRadius.all(Radius.circular(btn));
  static const allInput = BorderRadius.all(Radius.circular(input));
  static const allChip = BorderRadius.all(Radius.circular(chip));
}
