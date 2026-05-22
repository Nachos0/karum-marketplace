import 'package:flutter/material.dart';
import '../data/models.dart';
import '../theme.dart';

class MerchantLogo extends StatelessWidget {
  final Merchant merchant;
  final double size;

  const MerchantLogo({super.key, required this.merchant, this.size = 48});

  @override
  Widget build(BuildContext context) {
    final radius = size * 0.22;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            merchant.color,
            merchant.color.withOpacity(0.8),
          ],
        ),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: merchant.color.withOpacity(0.4),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: Text(
          merchant.initial,
          style: AppTheme.cairo(
            fontSize: size * 0.42,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: -1,
          ),
        ),
      ),
    );
  }
}
