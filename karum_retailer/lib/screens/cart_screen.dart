import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/cart_provider.dart';
import '../theme.dart';
import '../widgets/merchant_logo.dart';
import '../widgets/qty_stepper.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final groups = cart.groups;

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              color: AppTheme.bg,
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        border: Border.all(color: AppTheme.line),
                        borderRadius: BorderRadius.circular(36 / 2.7),
                      ),
                      child: const Icon(Icons.arrow_forward, size: 16, color: AppTheme.ink),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('السلة', style: AppTheme.cairo(fontSize: 15.5, fontWeight: FontWeight.w700, letterSpacing: -0.2)),
                        if (groups.isNotEmpty)
                          Text(
                            '${arnFormat(groups.length)} موزّعون · ${arnFormat(cart.totalCount)} منتجات',
                            style: AppTheme.cairo(fontSize: 10.5, color: AppTheme.ink3),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            if (groups.isEmpty)
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('🛒', style: TextStyle(fontSize: 64)),
                    const SizedBox(height: 14),
                    Text('سلتك فارغة', style: AppTheme.cairo(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text(
                      'ابدأ بإضافة منتجات للسلة من الرئيسية أو الفئات.',
                      textAlign: TextAlign.center,
                      style: AppTheme.cairo(fontSize: 12, color: AppTheme.ink3),
                    ),
                    const SizedBox(height: 18),
                    GestureDetector(
                      onTap: () => context.go('/home'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                        decoration: BoxDecoration(
                          color: AppTheme.brand,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Text('تسوّق الآن', style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              )
            else
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                        decoration: BoxDecoration(
                          color: AppTheme.amberSoft,
                          border: Border.all(color: const Color(0xFFE8C788)),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.info_outline, size: 14, color: AppTheme.amber),
                            const SizedBox(width: 9),
                            Expanded(
                              child: RichText(
                                text: TextSpan(
                                  style: AppTheme.cairo(fontSize: 11, color: const Color(0xFF7A4A0E), height: 1.5),
                                  children: const [
                                    TextSpan(text: 'كل موزّع طلب مستقل.', style: TextStyle(fontWeight: FontWeight.bold)),
                                    TextSpan(text: ' راجع كل طلب وقدّمه بشكل منفصل — كل موزّع يجهّز ويوصّل بنفسه.'),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      ...groups.asMap().entries.map((entry) {
                        final i = entry.key;
                        final g = entry.value;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 14),
                          child: _CartGroup(group: g, index: i, total: groups.length),
                        );
                      }),

                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          border: Border.all(color: AppTheme.line),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('إجمالي جميع الطلبات', style: AppTheme.cairo(fontSize: 11.5, fontWeight: FontWeight.w700, color: AppTheme.ink3)),
                                  Text('${arnFormat(groups.length)} طلبات · ${arnFormat(cart.totalCount)} منتج', style: AppTheme.cairo(fontSize: 10.5, color: AppTheme.ink3)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(fmtIQD(cart.grandTotal), style: AppTheme.mono(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.5)),
                                const SizedBox(width: 4),
                                Text('د.ع', style: AppTheme.cairo(fontSize: 11, color: AppTheme.ink3)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CartGroup extends ConsumerWidget {
  final CartGroup group;
  final int index;
  final int total;

  const _CartGroup({required this.group, required this.index, required this.total});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = group.merchant;
    final minMet = group.subtotal >= group.minOrder;
    final freeAt = group.freeDeliveryAt;
    final freePct = freeAt > 0 ? (group.subtotal / freeAt * 100).clamp(0.0, 100.0) : 100.0;
    final toFree = freeAt > 0 ? (freeAt - group.subtotal).clamp(0, freeAt) : 0;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border.all(color: minMet ? AppTheme.line : AppTheme.amber, width: 1.5),
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            color: AppTheme.surface2,
            child: Row(
              children: [
                Container(
                  width: 26, height: 26,
                  decoration: BoxDecoration(color: AppTheme.ink, borderRadius: BorderRadius.circular(8)),
                  child: Center(child: Text(arnFormat(index + 1), style: AppTheme.mono(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white))),
                ),
                const SizedBox(width: 10),
                MerchantLogo(merchant: m, size: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(m.short, style: AppTheme.cairo(fontSize: 12.5, fontWeight: FontWeight.w800, height: 1.2)),
                      Row(
                        children: [
                          const Icon(Icons.local_shipping_outlined, size: 10, color: AppTheme.ink3),
                          const SizedBox(width: 3),
                          Flexible(child: Text(m.delivery, overflow: TextOverflow.ellipsis, style: AppTheme.cairo(fontSize: 10, color: AppTheme.ink3))),
                          Container(width: 2, height: 2, margin: const EdgeInsets.symmetric(horizontal: 5), decoration: const BoxDecoration(color: AppTheme.ink4, shape: BoxShape.circle)),
                          Flexible(child: Text('${arnFormat(group.lines.length)} منتجات', overflow: TextOverflow.ellipsis, style: AppTheme.mono(fontSize: 10, color: AppTheme.ink3))),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppTheme.line),

          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: group.lines.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _CartLine(product: item.toProduct(), qty: item.qty),
              )).toList(),
            ),
          ),

          if (toFree > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Container(
                padding: const EdgeInsets.fromLTRB(11, 8, 11, 8),
                decoration: BoxDecoration(color: AppTheme.brandTint, borderRadius: BorderRadius.circular(10)),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: RichText(
                            text: TextSpan(
                              style: AppTheme.cairo(fontSize: 10.5, color: AppTheme.brand2, fontWeight: FontWeight.w700),
                              children: [
                                const TextSpan(text: 'أضف '),
                                TextSpan(text: fmtIQD(toFree), style: AppTheme.mono(fontSize: 10.5, color: AppTheme.brand2, fontWeight: FontWeight.w700)),
                                const TextSpan(text: ' د.ع للتوصيل المجاني'),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('${arnFormat(freePct.round())}٪', style: AppTheme.mono(fontSize: 10.5, color: AppTheme.brand2, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: freePct / 100,
                        backgroundColor: Colors.black.withOpacity(0.06),
                        valueColor: const AlwaysStoppedAnimation(AppTheme.brand),
                        minHeight: 4,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Container(
                padding: const EdgeInsets.fromLTRB(11, 7, 11, 7),
                decoration: BoxDecoration(color: AppTheme.greenSoft, borderRadius: BorderRadius.circular(10)),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle_outline, size: 12, color: AppTheme.green),
                    const SizedBox(width: 6),
                    Text('تأهلت للتوصيل المجاني', style: AppTheme.cairo(fontSize: 11, color: AppTheme.green, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),

          if (!minMet)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
              child: Container(
                padding: const EdgeInsets.fromLTRB(11, 8, 11, 8),
                decoration: const BoxDecoration(color: Color(0xFFFBEBC8), borderRadius: BorderRadius.all(Radius.circular(10))),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, size: 12, color: AppTheme.amber),
                    const SizedBox(width: 6),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: AppTheme.cairo(fontSize: 11, color: AppTheme.amber, fontWeight: FontWeight.w700),
                          children: [
                            const TextSpan(text: 'أضف '),
                            TextSpan(text: fmtIQD(group.minOrder - group.subtotal), style: AppTheme.mono(fontSize: 11, color: AppTheme.amber, fontWeight: FontWeight.w700)),
                            const TextSpan(text: ' د.ع للوصول للحد الأدنى'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            decoration: const BoxDecoration(color: AppTheme.surface2, border: Border(top: BorderSide(color: AppTheme.line))),
            child: Column(
              children: [
                _Row(label: 'المجموع الفرعي', value: '${fmtIQD(group.subtotal)} د.ع'),
                const SizedBox(height: 4),
                _Row(label: 'التوصيل', value: group.deliveryCost == 0 ? 'مجاني' : '${fmtIQD(group.deliveryCost)} د.ع', valueColor: group.deliveryCost == 0 ? AppTheme.green : null),
                const SizedBox(height: 4),
                _Row(label: 'ضريبة (٥٪)', value: '${fmtIQD(group.tax)} د.ع'),
                const SizedBox(height: 8),
                const Divider(color: AppTheme.line, height: 1),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(child: Text('إجمالي هذا الطلب', style: AppTheme.cairo(fontSize: 12, fontWeight: FontWeight.w800))),
                    const SizedBox(width: 8),
                    Text('${fmtIQD(group.total)} د.ع', style: AppTheme.mono(fontSize: 16, fontWeight: FontWeight.w900)),
                  ],
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              children: [
                GestureDetector(
                  onTap: minMet ? () => context.push('/checkout/${m.id}') : null,
                  child: Container(
                    width: double.infinity,
                    height: 46,
                    decoration: BoxDecoration(
                      color: minMet ? m.color : AppTheme.surface3,
                      borderRadius: BorderRadius.circular(23),
                    ),
                    child: Center(
                      child: minMet
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.local_shipping_outlined, size: 15, color: Colors.white),
                                const SizedBox(width: 8),
                                Text('تقديم هذا الطلب', style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w800, color: Colors.white)),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), borderRadius: BorderRadius.circular(10)),
                                  child: Text('${fmtIQD(group.total)} د.ع', style: AppTheme.mono(fontSize: 12, color: Colors.white)),
                                ),
                              ],
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.info_outline, size: 14, color: AppTheme.ink4),
                                const SizedBox(width: 8),
                                RichText(
                                  text: TextSpan(
                                    style: AppTheme.cairo(fontSize: 12, color: AppTheme.ink4),
                                    children: [
                                      const TextSpan(text: 'أضف '),
                                      TextSpan(text: fmtIQD(group.minOrder - group.subtotal), style: AppTheme.mono(fontSize: 12, color: AppTheme.ink4)),
                                      const TextSpan(text: ' د.ع لتقديم الطلب'),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
                if (total > 1) ...[
                  const SizedBox(height: 8),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(color: AppTheme.surface2, borderRadius: BorderRadius.circular(5)),
                      child: Text('طلب ${arnFormat(index + 1)} من ${arnFormat(total)}', style: AppTheme.mono(fontSize: 9, fontWeight: FontWeight.w700, color: AppTheme.ink2)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartLine extends ConsumerWidget {
  final dynamic product;
  final int qty;
  const _CartLine({required this.product, required this.qty});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Row(
      children: [
        GestureDetector(
          onTap: () => context.push('/product/${product.id}'),
          child: Container(
            width: 54, height: 54,
            decoration: BoxDecoration(color: AppTheme.surface2, borderRadius: BorderRadius.circular(10)),
            child: Center(child: Text(product.emoji, style: const TextStyle(fontSize: 26))),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: AppTheme.cairo(fontSize: 12, fontWeight: FontWeight.w700, height: 1.3)),
              const SizedBox(height: 3),
              Text('${product.brand} · ${product.unit}', style: AppTheme.cairo(fontSize: 10, color: AppTheme.ink3)),
              const SizedBox(height: 3),
              Row(
                children: [
                  Text(fmtIQD(product.price * qty), style: AppTheme.mono(fontSize: 12, fontWeight: FontWeight.w800)),
                  const SizedBox(width: 3),
                  Text('د.ع', style: AppTheme.cairo(fontSize: 9, color: AppTheme.ink3)),
                ],
              ),
            ],
          ),
        ),
        QtyStepper(
          qty: qty,
          onChange: (v) => ref.read(cartProvider.notifier).setQty(product.id, v),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  const _Row({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(child: Text(label, style: AppTheme.cairo(fontSize: 11, color: AppTheme.ink3))),
        const SizedBox(width: 8),
        Text(value, style: AppTheme.mono(fontSize: 11, color: valueColor ?? AppTheme.ink2, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
