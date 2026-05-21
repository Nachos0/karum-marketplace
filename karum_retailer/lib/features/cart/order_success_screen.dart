import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/arabic.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/widgets/press_scale.dart';
import '../../core/widgets/fade_in_item.dart';

class OrderSuccessScreen extends ConsumerStatefulWidget {
  final String? orderId;
  final int orderCount;

  const OrderSuccessScreen({
    super.key,
    this.orderId,
    this.orderCount = 1,
  });

  @override
  ConsumerState<OrderSuccessScreen> createState() =>
      _OrderSuccessScreenState();
}

class _OrderSuccessScreenState extends ConsumerState<OrderSuccessScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;
  late final Animation<double> _opacity;
  late final Animation<double> _checkDraw;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _scale = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
    );

    _opacity = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.0, 0.4, curve: Curves.easeIn),
    );

    _checkDraw = CurvedAnimation(
      parent: _ctrl,
      curve: const Interval(0.35, 0.85, curve: Curves.easeOut),
    );

    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 2),

              // Animated check circle
              Center(
                child: AnimatedBuilder(
                  animation: _ctrl,
                  builder: (context, child) {
                    return Opacity(
                      opacity: _opacity.value,
                      child: Transform.scale(
                        scale: _scale.value,
                        child: _CheckCircle(progress: _checkDraw.value),
                      ),
                    );
                  },
                ),
              ),

              SizedBox(height: AppSpacing.xl),

              // Badge
              FadeInItem(
                index: 1,
                child: Center(
                  child: Container(
                    padding: EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
                    decoration: BoxDecoration(
                      color: AppColors.greenSoft,
                      borderRadius: AppRadius.allPill,
                    ),
                    child: Text(
                      Ar.successBadge,
                      style: AppTypography.metaSm
                          .copyWith(color: AppColors.green),
                    ),
                  ),
                ),
              ),

              SizedBox(height: AppSpacing.md),

              // Title
              FadeInItem(
                index: 2,
                child: Text(
                  Ar.successTitle,
                  style: AppTypography.displayLg,
                  textAlign: TextAlign.center,
                ),
              ),

              SizedBox(height: AppSpacing.sm),

              // Subtitle
              FadeInItem(
                index: 3,
                child: Text(
                  Ar.successSub,
                  style:
                      AppTypography.body.copyWith(color: AppColors.ink3),
                  textAlign: TextAlign.center,
                ),
              ),

              SizedBox(height: AppSpacing.xl),

              // Stats row
              FadeInItem(
                index: 4,
                child: Container(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.allCard,
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.ink.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      _StatCell(
                        label: Ar.ordersCount,
                        value: MoneyFormatter.arn(widget.orderCount),
                      ),
                      _VertDivider(),
                      _StatCell(
                        label: Ar.expectedDelivery,
                        value: '٢٤ ساعة',
                      ),
                      if (widget.orderId != null) ...[
                        _VertDivider(),
                        _StatCell(
                          label: Ar.firstOrderNum,
                          value: '#${widget.orderId!.length > 6 ? widget.orderId!.substring(0, 6).toUpperCase() : widget.orderId!.toUpperCase()}',
                          mono: true,
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const Spacer(flex: 2),

              // CTAs
              FadeInItem(
                index: 5,
                child: PressScale(
                  onTap: () {
                    // Go to orders tab (index 4 = profile, but orders is under profile)
                    // Navigate to orders screen
                    Navigator.of(context)
                        .pushReplacementNamed('/orders');
                  },
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.brand,
                      borderRadius: AppRadius.allBtn,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      Ar.trackOrders,
                      style: AppTypography.btnPrimary
                          .copyWith(color: Colors.white),
                    ),
                  ),
                ),
              ),

              SizedBox(height: AppSpacing.md),

              FadeInItem(
                index: 6,
                child: PressScale(
                  onTap: () {
                    // Pop back to main shell, home tab
                    ref.read(tabIndexProvider.notifier).state = 0;
                    Navigator.of(context)
                        .popUntil((r) => r.isFirst);
                  },
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppRadius.allBtn,
                      border: Border.all(color: AppColors.line, width: 1.5),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      Ar.shopNow,
                      style: AppTypography.btnSecondary,
                    ),
                  ),
                ),
              ),

              SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Check circle ──────────────────────────────────────────────────────────────

class _CheckCircle extends StatelessWidget {
  final double progress; // 0.0 → 1.0 draws the checkmark

  const _CheckCircle({required this.progress});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: AppColors.greenSoft,
        shape: BoxShape.circle,
      ),
      child: CustomPaint(
        painter: _CheckPainter(progress: progress),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  final double progress;
  const _CheckPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.green
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final cx = size.width / 2;
    final cy = size.height / 2;

    // Checkmark path: two segments
    // Segment 1: down-left stroke (40% of total progress)
    // Segment 2: up-right long stroke (60%)
    final p1 = Offset(cx - 16, cy + 2);
    final p2 = Offset(cx - 4, cy + 14);
    final p3 = Offset(cx + 18, cy - 12);

    if (progress <= 0) return;

    final seg1End = 0.45;
    final seg2End = 1.0;

    if (progress <= seg1End) {
      final t = progress / seg1End;
      final mid = Offset.lerp(p1, p2, t)!;
      canvas.drawLine(p1, mid, paint);
    } else {
      canvas.drawLine(p1, p2, paint);
      final t = (progress - seg1End) / (seg2End - seg1End);
      final mid = Offset.lerp(p2, p3, t)!;
      canvas.drawLine(p2, mid, paint);
    }
  }

  @override
  bool shouldRepaint(_CheckPainter old) => old.progress != progress;
}

// ── Stat cell ─────────────────────────────────────────────────────────────────

class _StatCell extends StatelessWidget {
  final String label;
  final String value;
  final bool mono;

  const _StatCell({
    required this.label,
    required this.value,
    this.mono = false,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: mono
                ? AppTypography.monoPrice.copyWith(color: AppColors.brand)
                : AppTypography.monoPriceLg,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: AppTypography.metaSm,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _VertDivider extends StatelessWidget {
  const _VertDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 32,
      color: AppColors.line,
    );
  }
}
