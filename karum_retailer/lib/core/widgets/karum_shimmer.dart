import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';

/// Warm copper shimmer skeleton — matches design spec 1.6s linear gradient.
class KarumShimmer extends StatefulWidget {
  const KarumShimmer({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = AppRadius.card,
  });

  final double width;
  final double height;
  final double borderRadius;

  @override
  State<KarumShimmer> createState() => _KarumShimmerState();
}

class _KarumShimmerState extends State<KarumShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
    _anim = Tween<double>(begin: -1.5, end: 2.5).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.linear),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, child) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          gradient: LinearGradient(
            begin: Alignment(_anim.value - 1, 0),
            end: Alignment(_anim.value, 0),
            colors: const [
              AppColors.surface3,
              Color(0xFFF8F2E8), // warm highlight
              AppColors.surface3,
            ],
          ),
        ),
      ),
    );
  }
}

/// Row of shimmer skeletons for product card grid loading.
class ShimmerGrid extends StatelessWidget {
  const ShimmerGrid({super.key, this.count = 4});
  final int count;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.72,
      ),
      itemCount: count,
      itemBuilder: (context, index) => const _ShimmerCard(),
    );
  }
}

class _ShimmerCard extends StatelessWidget {
  const _ShimmerCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const KarumShimmer(width: double.infinity, height: 108, borderRadius: 0),
          const SizedBox(height: 1),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KarumShimmer(width: double.infinity, height: 12, borderRadius: 4),
                const SizedBox(height: 6),
                KarumShimmer(width: 80, height: 10, borderRadius: 4),
                const SizedBox(height: 8),
                KarumShimmer(width: 60, height: 14, borderRadius: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Single shimmer row for list-variant loading.
class ShimmerListItem extends StatelessWidget {
  const ShimmerListItem({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          const KarumShimmer(width: 64, height: 64, borderRadius: 10),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KarumShimmer(width: double.infinity, height: 12, borderRadius: 4),
                const SizedBox(height: 6),
                KarumShimmer(width: 100, height: 10, borderRadius: 4),
                const SizedBox(height: 8),
                KarumShimmer(width: 70, height: 14, borderRadius: 4),
              ],
            ),
          ),
          const SizedBox(width: 10),
          const KarumShimmer(width: 30, height: 30, borderRadius: 15),
        ],
      ),
    );
  }
}
