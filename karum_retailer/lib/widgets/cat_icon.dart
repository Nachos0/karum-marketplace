import 'package:flutter/material.dart';

class CatIcon extends StatelessWidget {
  final String catId;
  final double size;
  final Color fg;
  final bool onDark;

  const CatIcon({
    super.key,
    required this.catId,
    required this.size,
    required this.fg,
    this.onDark = false,
  });

  String get _emoji {
    const map = {
      'rice': '🍚',
      'oil': '🫒',
      'cans': '🥫',
      'dairy': '🥛',
      'tea': '☕',
      'sugar': '🧂',
      'clean': '🧴',
      'drinks': '🥤',
      'snacks': '🍫',
      'baby': '🍼',
      'spice': '🌶️',
      'paper': '🧻',
    };
    return map[catId] ?? '📦';
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _emoji,
      style: TextStyle(fontSize: size * 0.82),
    );
  }
}
