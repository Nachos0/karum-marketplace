import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../core/constants/arabic.dart';
import '../../core/providers/app_providers.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/widgets/soon_badge.dart';

class PointsScreen extends ConsumerStatefulWidget {
  const PointsScreen({super.key});

  @override
  ConsumerState<PointsScreen> createState() => _PointsScreenState();
}

class _PointsScreenState extends ConsumerState<PointsScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ringCtrl;
  late final Animation<double> _ringAnim;

  @override
  void initState() {
    super.initState();
    _ringCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
    _ringAnim = CurvedAnimation(parent: _ringCtrl, curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    _ringCtrl.dispose();
    super.dispose();
  }

  void _startAnimation() {
    if (!_ringCtrl.isAnimating && _ringCtrl.value == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _ringCtrl.forward());
    }
  }

  @override
  Widget build(BuildContext context) {
    final pointsAsync = ref.watch(pointsProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        centerTitle: true,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(Ar.loyaltyPoints, style: AppTypography.h1),
            const SizedBox(width: 8),
            const SoonBadge(),
          ],
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_forward_ios_rounded, color: AppColors.ink, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: pointsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.brand)),
        error: (err, st) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: AppColors.red, size: 40),
              const SizedBox(height: 12),
              Text(Ar.networkError, style: AppTypography.body.copyWith(color: AppColors.ink3)),
              TextButton(
                onPressed: () => ref.invalidate(pointsProvider),
                child: Text(Ar.retry, style: AppTypography.body.copyWith(color: AppColors.brand)),
              ),
            ],
          ),
        ),
        data: (data) {
          final balance = (data['balance'] ?? 0) as int;
          final progressPct = ((data['progressPercentage'] ?? 0) as num).toDouble();
          final pointsToNext = (data['pointsToNext'] ?? 0) as int;
          final nextThreshold = (data['nextRewardThreshold'] ?? 500) as int;
          final history = (data['recentHistory'] as List? ?? []);
          final howToEarn = (data['howToEarn'] as List? ?? []);

          _startAnimation();

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _RingHero(
                  balance: balance,
                  progressAnim: _ringAnim,
                  progress: progressPct,
                  pointsToNext: pointsToNext,
                  nextThreshold: nextThreshold,
                ),
              ),
              if (howToEarn.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: _SectionLabel(title: 'كيف تكسب النقاط'),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => _HowToEarnCard(item: howToEarn[i] as Map<String, dynamic>),
                    childCount: howToEarn.length,
                  ),
                ),
              ],
              if (history.isNotEmpty) ...[
                SliverToBoxAdapter(
                  child: _SectionLabel(title: 'سجل النقاط'),
                ),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => _HistoryRow(item: history[i] as Map<String, dynamic>),
                    childCount: history.length,
                  ),
                ),
              ],
              const SliverPadding(padding: EdgeInsets.only(bottom: 60)),
            ],
          );
        },
      ),
    );
  }
}

class _RingHero extends StatelessWidget {
  const _RingHero({
    required this.balance,
    required this.progressAnim,
    required this.progress,
    required this.pointsToNext,
    required this.nextThreshold,
  });

  final int balance;
  final Animation<double> progressAnim;
  final double progress;
  final int pointsToNext;
  final int nextThreshold;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(AppSpacing.screenH),
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.brand, AppColors.brand3],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppRadius.cardLg),
        boxShadow: [
          BoxShadow(
            color: AppColors.brand.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: progressAnim,
            builder: (ctx, child) => CustomPaint(
              size: const Size(180, 180),
              painter: _RingPainter(progress: progressAnim.value * (progress / 100)),
              child: child,
            ),
            child: SizedBox(
              width: 180,
              height: 180,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      MoneyFormatter.arn(balance),
                      style: GoogleFonts.ibmPlexMono(
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'نقطة',
                      style: GoogleFonts.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            '${MoneyFormatter.arn(pointsToNext)} نقطة للمكافأة التالية',
            style: GoogleFonts.cairo(
              fontSize: 14,
              color: Colors.white.withValues(alpha: 0.9),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'المكافأة عند ${MoneyFormatter.arn(nextThreshold)} نقطة',
              style: GoogleFonts.cairo(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.8),
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double progress;
  const _RingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.44;
    const strokeWidth = 10.0;

    final bgPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.2)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, bgPaint);

    if (progress > 0) {
      final fgPaint = Paint()
        ..color = Colors.white
        ..strokeWidth = strokeWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        fgPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.screenH, 20, AppSpacing.screenH, 8),
      child: Text(title, style: AppTypography.h2),
    );
  }
}

class _HowToEarnCard extends StatelessWidget {
  const _HowToEarnCard({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final description = item['description'] as String? ?? '';
    final points = (item['pointsValue'] as int?) ?? (item['points'] as int? ?? 0);
    final icon = item['icon'] as String? ?? '⭐';

    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.screenH, 0, AppSpacing.screenH, 8),
      padding: const EdgeInsets.all(AppSpacing.md14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.allCard,
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.brandSoft,
              borderRadius: BorderRadius.circular(AppRadius.tag),
            ),
            child: Center(child: Text(icon, style: const TextStyle(fontSize: 22))),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              description,
              style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.brandSoft,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.brand.withValues(alpha: 0.3)),
            ),
            child: Text(
              '+${MoneyFormatter.arn(points)}',
              style: GoogleFonts.ibmPlexMono(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.brand,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.item});
  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final type = item['type'] as String? ?? 'Earned';
    final pts = (item['points'] as int? ?? 0);
    final desc = item['description'] as String? ?? '';
    final createdAt = item['createdAt'] as String? ?? '';
    final isEarned = type == 'Earned';

    String timeLabel = '';
    if (createdAt.isNotEmpty) {
      try {
        final dt = DateTime.parse(createdAt).toLocal();
        final now = DateTime.now();
        final diff = now.difference(dt);
        if (diff.inDays == 0) {
          timeLabel = 'اليوم';
        } else if (diff.inDays == 1) {
          timeLabel = 'أمس';
        } else if (diff.inDays < 7) {
          timeLabel = 'منذ ${MoneyFormatter.arn(diff.inDays)} أيام';
        } else {
          timeLabel = '${dt.day}/${dt.month}/${dt.year}';
        }
      } catch (_) {}
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(AppSpacing.screenH, 0, AppSpacing.screenH, 8),
      padding: const EdgeInsets.all(AppSpacing.md12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isEarned ? AppColors.greenSoft : AppColors.brandSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isEarned ? Icons.add_circle_outline : Icons.remove_circle_outline,
              color: isEarned ? AppColors.green : AppColors.brand,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  desc.isNotEmpty ? desc : (isEarned ? 'نقاط مكتسبة' : 'نقاط مستخدمة'),
                  style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.ink),
                ),
                if (timeLabel.isNotEmpty)
                  Text(timeLabel, style: AppTypography.metaXs),
              ],
            ),
          ),
          Text(
            isEarned ? '+${MoneyFormatter.arn(pts)}' : '-${MoneyFormatter.arn(pts)}',
            style: GoogleFonts.ibmPlexMono(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: isEarned ? AppColors.green : AppColors.brand,
            ),
          ),
        ],
      ),
    );
  }
}
