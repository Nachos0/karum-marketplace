import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/api_providers.dart';
import '../theme.dart' show arnFormat;
import '../theme.dart';
import '../widgets/pressable.dart';

class SuccessScreen extends ConsumerStatefulWidget {
  final String orderId;
  const SuccessScreen({super.key, required this.orderId});

  @override
  ConsumerState<SuccessScreen> createState() => _SuccessScreenState();
}

class _SuccessScreenState extends ConsumerState<SuccessScreen> with TickerProviderStateMixin {
  late final AnimationController _scale;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _scale = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))..repeat();
    _scale.forward();
  }

  @override
  void dispose() {
    _scale.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 20),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Checkmark with pulsing dashed ring
                      SizedBox(
                        width: 132, height: 132,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            AnimatedBuilder(
                              animation: _pulse,
                              builder: (_, __) => Opacity(
                                opacity: (1 - _pulse.value) * 0.4,
                                child: Container(
                                  width: 108 + _pulse.value * 24,
                                  height: 108 + _pulse.value * 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: AppTheme.green, width: 2),
                                  ),
                                ),
                              ),
                            ),
                            ScaleTransition(
                              scale: CurvedAnimation(parent: _scale, curve: Curves.elasticOut),
                              child: Container(
                                width: 108, height: 108,
                                decoration: const BoxDecoration(color: AppTheme.greenSoft, shape: BoxShape.circle),
                                child: const Icon(Icons.check_rounded, size: 48, color: AppTheme.green),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      Text('تم بنجاح', style: AppTheme.mono(fontSize: 10.5, color: AppTheme.green, fontWeight: FontWeight.w700, letterSpacing: 0.18)),
                      const SizedBox(height: 6),
                      Text('طلباتك في الطريق', style: AppTheme.cairo(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.4)),
                      const SizedBox(height: 6),
                      Text(
                        'سيتواصل معك كل موزّع لتأكيد التوصيل خلال ٣٠ دقيقة.',
                        textAlign: TextAlign.center,
                        style: AppTheme.cairo(fontSize: 12.5, color: AppTheme.ink3, height: 1.6),
                      ),
                      const SizedBox(height: 20),

                      // Order info card
                      Consumer(
                        builder: (context, ref, _) {
                          final orderAsync = ref.watch(orderDetailApiProvider(widget.orderId));
                          final order = orderAsync.valueOrNull;
                          final itemCount = order?.itemCount ?? 1;
                          final delivery = order != null ? '٢٤–٤٨ ساعة' : '—';
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.line)),
                            child: Column(
                              children: [
                                _InfoRow('رقم الطلب', '#${widget.orderId}'),
                                const SizedBox(height: 6),
                                _InfoRow('عدد المنتجات', '${arnFormat(itemCount)} منتج'),
                                const SizedBox(height: 6),
                                _InfoRow('مدة التوصيل المتوقعة', delivery),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // CTA buttons
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Pressable(
                    onTap: () => context.go('/orders'),
                    child: Container(
                      height: 46,
                      decoration: BoxDecoration(color: AppTheme.brand, borderRadius: BorderRadius.circular(23)),
                      child: Center(child: Text('تتبّع الطلبات', style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white))),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Pressable(
                    onTap: () => context.go('/home'),
                    child: Container(
                      height: 42,
                      decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(21), border: Border.all(color: AppTheme.line)),
                      child: Center(child: Text('العودة للرئيسية', style: AppTheme.cairo(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.ink2))),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTheme.cairo(fontSize: 11.5, color: AppTheme.ink3)),
        Text(value, style: AppTheme.mono(fontSize: 11.5, color: AppTheme.ink, fontWeight: FontWeight.w700)),
      ],
    );
  }
}
