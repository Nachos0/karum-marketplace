import 'package:flutter/material.dart';

abstract final class AppRadius {
  // Cards
  static const double card  = 14;
  static const double cardLg = 16;
  static const double cardXl = 18;

  // Buttons
  static const double pill  = 24;    // fully-pill CTA
  static const double btn   = 12;

  // Inputs
  static const double input = 14;

  // Small elements
  static const double chip  = 18;
  static const double badge = 5;
  static const double tag   = 8;

  // Convenience BorderRadius objects
  static const allCard   = BorderRadius.all(Radius.circular(card));
  static const allCardLg = BorderRadius.all(Radius.circular(cardLg));
  static const allCardXl = BorderRadius.all(Radius.circular(cardXl));
  static const allPill   = BorderRadius.all(Radius.circular(pill));
  static const allBtn    = BorderRadius.all(Radius.circular(btn));
  static const allInput  = BorderRadius.all(Radius.circular(input));
  static const allChip   = BorderRadius.all(Radius.circular(chip));
}
