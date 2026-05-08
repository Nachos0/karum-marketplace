import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../constants/app_strings.dart';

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

  void _startAnimation(double progress) {
    if (!_ringCtrl.isAnimating && _ringCtrl.value == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _ringCtrl.forward());
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final s = (String k) => AppStrings.t(lang, k);
    final pointsAsync = ref.watch(pointsProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        centerTitle: true,
        title: Text(
          s('your_points'),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppColors.text,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: AppColors.text, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: pointsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
        error: (_, __) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: AppColors.error, size: 40),
              const SizedBox(height: 12),
              Text(s('error_loading'), style: const TextStyle(color: AppColors.textSec)),
              TextButton(
                onPressed: () => ref.invalidate(pointsProvider),
                child: const Text('إعادة المحاولة'),
              ),
            ],
          ),
        ),
        data: (data) {
          final balance = (data['balance'] ?? 0) as int;
          final progressPct = ((data['progressPercentage'] ?? 0) as num).toDouble() / 100;
          final pointsToNext = (data['pointsToNext'] ?? 0) as int;
          final nextThreshold = (data['nextRewardThreshold'] ?? 500) as int;
          final history = (data['recentHistory'] as List? ?? []);
          final howToEarn = (data['howToEarn'] as List? ?? []);

          _startAnimation(progressPct);

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _RingHero(
                  balance: balance,
                  progressAnim: _ringAnim,
                  progress: progressPct,
                  pointsToNext: pointsToNext,
                  nextThreshold: nextThreshold,
                  s: s,
                ),
              ),
              if (howToEarn.isNotEmpty) ...[
                SliverToBoxAdapter(child: _SectionHeader(title: s('how_to_earn'))),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => _HowToEarnCard(item: howToEarn[i] as Map<String, dynamic>, s: s),
                    childCount: howToEarn.length,
                  ),
                ),
              ],
              if (history.isNotEmpty) ...[
                SliverToBoxAdapter(child: _SectionHeader(title: s('points_history'))),
                SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => _HistoryRow(item: history[i] as Map<String, dynamic>),
                    childCount: history.length,
                  ),
                ),
              ],
              const SliverPadding(padding: EdgeInsets.only(bottom: 40)),
            ],
          );
        },
      ),
    );
  }
}

class _RingHero extends StatelessWidget {
  final int balance;
  final Animation<double> progressAnim;
  final double progress;
  final int pointsToNext;
  final int nextThreshold;
  final String Function(String) s;

  const _RingHero({
    required this.balance,
    required this.progressAnim,
    required this.progress,
    required this.pointsToNext,
    required this.nextThreshold,
    required this.s,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: progressAnim,
            builder: (ctx, _) => CustomPaint(
              size: const Size(180, 180),
              painter: _RingPainter(progress: progressAnim.value * progress),
              child: SizedBox(
                width: 180,
                height: 180,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$balance',
                        style: const TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          height: 1,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'نقطة',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withOpacity(0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            '$pointsToNext نقطة للمكافأة التالية',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.9),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'المكافأة عند $nextThreshold نقطة',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withOpacity(0.8),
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

    // Background ring
    final bgPaint = Paint()
      ..color = Colors.white.withOpacity(0.2)
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, bgPaint);

    // Progress arc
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

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: AppColors.text,
        ),
      ),
    );
  }
}

class _HowToEarnCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final String Function(String) s;
  const _HowToEarnCard({required this.item, required this.s});

  @override
  Widget build(BuildContext context) {
    final title = item['title'] as String? ?? '';
    final description = item['description'] as String? ?? '';
    final points = item['points'] as int? ?? 0;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryPale,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.stars_rounded, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
                if (description.isNotEmpty)
                  Text(description, style: const TextStyle(fontSize: 12, color: AppColors.textSec)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primaryPale,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primary.withOpacity(0.3)),
            ),
            child: Text(
              '+$points',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final Map<String, dynamic> item;
  const _HistoryRow({required this.item});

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
        if (diff.inDays == 0) timeLabel = 'اليوم';
        else if (diff.inDays == 1) timeLabel = 'أمس';
        else if (diff.inDays < 7) timeLabel = 'منذ ${diff.inDays} أيام';
        else timeLabel = '${dt.day}/${dt.month}/${dt.year}';
      } catch (_) {}
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isEarned
                  ? const Color(0xFF22C55E).withOpacity(0.1)
                  : AppColors.primaryPale,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isEarned ? Icons.add_circle_outline : Icons.remove_circle_outline,
              color: isEarned ? const Color(0xFF22C55E) : AppColors.primary,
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
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text),
                ),
                if (timeLabel.isNotEmpty)
                  Text(timeLabel, style: const TextStyle(fontSize: 11, color: AppColors.textSec)),
              ],
            ),
          ),
          Text(
            isEarned ? '+$pts' : '-$pts',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: isEarned ? const Color(0xFF22C55E) : AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }
}
