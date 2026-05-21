import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_colors.dart';

/// "قريباً" badge — shown on deferred features (Karum Pay, Loyalty, etc.)
class SoonBadge extends StatelessWidget {
  const SoonBadge({super.key, this.small = false});
  final bool small;

  @override
  Widget build(BuildContext context) {
    final fs = small ? 7.5 : 8.5;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: small ? 5 : 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 4,
            height: 4,
            decoration: const BoxDecoration(
              color: AppColors.brand,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 3),
          Text(
            'قريباً',
            style: GoogleFonts.cairo(
              fontSize: fs,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              letterSpacing: 0.3,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Discount / NEW / HOT badge for product cards.
class ProductBadge extends StatelessWidget {
  const ProductBadge.discount({super.key, required int percent})
      : _type = _BadgeType.discount,
        _percent = percent;
  const ProductBadge.isNew({super.key})
      : _type = _BadgeType.isNew,
        _percent = 0;
  const ProductBadge.hot({super.key})
      : _type = _BadgeType.hot,
        _percent = 0;

  final _BadgeType _type;
  final int _percent;

  @override
  Widget build(BuildContext context) {
    switch (_type) {
      case _BadgeType.discount:
        return _pill(
          color: AppColors.brand,
          textColor: Colors.white,
          text: '−$_percent٪',
        );
      case _BadgeType.isNew:
        return _pill(
          color: AppColors.ink,
          textColor: Colors.white,
          text: 'جديد',
        );
      case _BadgeType.hot:
        return _pill(
          color: Colors.white,
          textColor: AppColors.red,
          text: 'الأكثر طلباً',
          border: Border.all(color: AppColors.redSoft),
        );
    }
  }

  Widget _pill({
    required Color color,
    required Color textColor,
    required String text,
    BoxBorder? border,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(5),
        border: border,
      ),
      child: Text(
        text,
        style: GoogleFonts.ibmPlexMono(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: textColor,
          height: 1.2,
        ),
      ),
    );
  }
}

enum _BadgeType { discount, isNew, hot }

/// Status badge for orders — colored pill matching order status tone.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, required this.status});

  final String label;
  final String status; // 'pending'|'preparing'|'ontheway'|'delivered'|'cancelled'|'disputed'

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = _tone(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(5)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PulseDot(color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: fg,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }

  static (Color, Color) _tone(String s) => switch (s) {
        'ontheway'  => (AppColors.blueSoft,  AppColors.blue),
        'preparing' => (AppColors.amberSoft, AppColors.amber),
        'pending'   => (AppColors.surface3,  AppColors.ink2),
        'delivered' => (AppColors.greenSoft, AppColors.green),
        'cancelled' => (AppColors.redSoft,   AppColors.red),
        'disputed'  => (AppColors.redSoft,   AppColors.red),
        _           => (AppColors.surface3,  AppColors.ink3),
      };
}

class _PulseDot extends StatefulWidget {
  const _PulseDot({required this.color});
  final Color color;

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _opacity = Tween<double>(begin: 0.55, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _opacity,
      builder: (context, child) => Opacity(
        opacity: _opacity.value,
        child: Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
