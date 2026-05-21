import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';
import '../utils/money_formatter.dart';

enum QtyStepperSize { sm, md, lg }

/// Quantity stepper — brand-copper background, white circular buttons.
/// Matches design exactly: sm=30h/90w, md=40h/118w, lg=46h/138w.
class QtyStepper extends StatelessWidget {
  const QtyStepper({
    super.key,
    required this.qty,
    required this.onDecrement,
    required this.onIncrement,
    this.size = QtyStepperSize.sm,
    this.min = 0,
    this.max = 999,
  });

  final int qty;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final QtyStepperSize size;
  final int min;
  final int max;

  @override
  Widget build(BuildContext context) {
    final (h, btnSize, fs, w) = switch (size) {
      QtyStepperSize.sm => (30.0, 26.0, 13.0, 90.0),
      QtyStepperSize.md => (40.0, 34.0, 15.0, 118.0),
      QtyStepperSize.lg => (46.0, 40.0, 17.0, 138.0),
    };

    return Container(
      height: h,
      width: w,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppColors.brand,
        borderRadius: BorderRadius.circular(h / 2),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _CircleBtn(
            label: '−',
            size: btnSize,
            opacity: 0.18,
            enabled: qty > min,
            onTap: () {
              HapticFeedback.selectionClick();
              onDecrement();
            },
          ),
          Text(
            MoneyFormatter.arn(qty),
            style: GoogleFonts.ibmPlexMono(
              fontSize: fs,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1,
            ),
          ),
          _CircleBtn(
            label: '+',
            size: btnSize,
            opacity: 0.22,
            enabled: qty < max,
            onTap: () {
              HapticFeedback.selectionClick();
              onIncrement();
            },
          ),
        ],
      ),
    );
  }
}

class _CircleBtn extends StatelessWidget {
  const _CircleBtn({
    required this.label,
    required this.size,
    required this.opacity,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final double size;
  final double opacity;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: enabled ? opacity : 0.08),
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: size * 0.52,
              fontWeight: FontWeight.w300,
              color: Colors.white.withValues(alpha: enabled ? 1.0 : 0.4),
              height: 1,
            ),
          ),
        ),
      ),
    );
  }
}
