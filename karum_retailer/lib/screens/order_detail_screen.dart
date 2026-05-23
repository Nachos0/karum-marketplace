import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/models.dart';
import '../providers/api_providers.dart';
import '../providers/cart_provider.dart';
import '../theme.dart';
import '../widgets/pressable.dart';

class OrderDetailScreen extends ConsumerWidget {
  final String orderId;
  const OrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderDetailApiProvider(orderId));

    return orderAsync.when(
      loading: () => const Scaffold(
        backgroundColor: AppTheme.bg,
        body: Center(child: CircularProgressIndicator(color: AppTheme.brand)),
      ),
      error: (e, _) => Scaffold(
        backgroundColor: AppTheme.bg,
        body: SafeArea(
          child: Column(children: [
            _header(context, '#$orderId'),
            Expanded(child: Center(child: Text('تعذّر تحميل الطلب', style: AppTheme.cairo(fontSize: 13, color: AppTheme.ink3)))),
          ]),
        ),
      ),
      data: (order) {
        final isOntheway = order.orderStatus == OrderStatus.ontheway;
        final isDelivered = order.orderStatus == OrderStatus.delivered;

        return Scaffold(
          backgroundColor: AppTheme.bg,
          body: SafeArea(
            child: Column(
              children: [
                _header(context, 'طلب #${order.orderNumber}'),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (isOntheway) ...[
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(color: AppTheme.ink, borderRadius: BorderRadius.circular(18)),
                            child: Column(
                              children: [
                                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                  Container(width: 6, height: 6, decoration: const BoxDecoration(color: AppTheme.green, shape: BoxShape.circle)),
                                  const SizedBox(width: 6),
                                  Text('حالة الطلب', style: AppTheme.mono(fontSize: 10, color: Colors.white70, letterSpacing: 0.18, fontWeight: FontWeight.w700)),
                                ]),
                                const SizedBox(height: 8),
                                Text('في الطريق إليك', style: AppTheme.cairo(fontSize: 22, fontWeight: FontWeight.w900, letterSpacing: -0.4, color: Colors.white)),
                                const SizedBox(height: 8),
                                Text(
                                  'سيتم التواصل معك هاتفياً من قِبل الموزّع عند الاقتراب من المحل.',
                                  textAlign: TextAlign.center,
                                  style: AppTheme.cairo(fontSize: 11.5, color: Colors.white70, height: 1.55),
                                ),
                                const SizedBox(height: 14),
                                Pressable(
                                  onTap: () => context.push('/help?orderId=${order.id}&orderNumber=${Uri.encodeComponent(order.orderNumber)}'),
                                  child: Container(
                                    height: 40,
                                    padding: const EdgeInsets.symmetric(horizontal: 22),
                                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                                      const Icon(Icons.chat_bubble_outline, size: 14, color: AppTheme.ink),
                                      const SizedBox(width: 6),
                                      Text('مراسلة الدعم', style: AppTheme.cairo(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppTheme.ink)),
                                    ]),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],

                        _Card(
                          title: 'حالة الطلب',
                          child: _OrderStepper(status: order.orderStatus),
                        ),
                        const SizedBox(height: 14),

                        Container(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                          decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
                          child: Row(children: [
                            Container(
                              width: 40, height: 40,
                              decoration: BoxDecoration(color: AppTheme.brandTint, borderRadius: BorderRadius.circular(11)),
                              child: Center(child: Text(
                                order.merchantName.isNotEmpty ? order.merchantName.substring(0, 1) : '؟',
                                style: AppTheme.cairo(fontSize: 16, fontWeight: FontWeight.w900, color: AppTheme.brand),
                              )),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(order.merchantName, style: AppTheme.cairo(fontSize: 12.5, fontWeight: FontWeight.w800)),
                                Text(order.statusLabel, style: AppTheme.cairo(fontSize: 10.5, color: AppTheme.ink3)),
                              ],
                            )),
                          ]),
                        ),
                        const SizedBox(height: 14),

                        _Card(
                          title: '${arnFormat(order.items.length)} منتجات',
                          child: Column(
                            children: [
                              ...order.items.map((item) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Row(children: [
                                  Container(
                                    width: 42, height: 42,
                                    decoration: BoxDecoration(color: AppTheme.surface2, borderRadius: BorderRadius.circular(9)),
                                    child: const Center(child: Text('📦', style: TextStyle(fontSize: 20))),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(item.productName, maxLines: 1, overflow: TextOverflow.ellipsis, style: AppTheme.cairo(fontSize: 11.5, fontWeight: FontWeight.w700, height: 1.3)),
                                      const SizedBox(height: 2),
                                      Text('${item.unit} · ×${arnFormat(item.quantity)}', style: AppTheme.cairo(fontSize: 10, color: AppTheme.ink3)),
                                    ],
                                  )),
                                  Text(fmtIQD(item.subtotalIQD.round()), style: AppTheme.mono(fontSize: 12.5, fontWeight: FontWeight.w800)),
                                ]),
                              )),
                              const Divider(color: AppTheme.line2, height: 20),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text('الإجمالي المدفوع', style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w800)),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Text(fmtIQD(order.finalTotalIQD.round()), style: AppTheme.mono(fontSize: 17, fontWeight: FontWeight.w900)),
                                      const SizedBox(width: 4),
                                      Text('د.ع', style: AppTheme.cairo(fontSize: 10, color: AppTheme.ink3)),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        Row(children: [
                          Expanded(child: Pressable(
                            onTap: () {},
                            child: Container(
                              height: 42,
                              decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
                              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                const Icon(Icons.receipt_outlined, size: 14, color: AppTheme.ink2),
                                const SizedBox(width: 6),
                                Text('الفاتورة', style: AppTheme.cairo(fontSize: 12, fontWeight: FontWeight.w700)),
                              ]),
                            ),
                          )),
                          if (isDelivered) ...[
                            const SizedBox(width: 8),
                            Expanded(child: Pressable(
                              onTap: () {
                                for (final item in order.items) {
                                  ref.read(cartProvider.notifier).addFromOrderItem(
                                    productId: item.productId,
                                    productName: item.productName,
                                    unit: item.unit,
                                    unitPrice: item.unitPriceIQD.round(),
                                    qty: item.quantity,
                                    merchantId: order.id,
                                    merchantName: order.merchantName,
                                  );
                                }
                                context.go('/cart');
                              },
                              child: Container(
                                height: 42,
                                decoration: BoxDecoration(color: AppTheme.brand, borderRadius: BorderRadius.circular(12)),
                                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                  const Icon(Icons.refresh_rounded, size: 14, color: Colors.white),
                                  const SizedBox(width: 6),
                                  Text('إعادة الطلب', style: AppTheme.cairo(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                                ]),
                              ),
                            )),
                          ],
                          const SizedBox(width: 8),
                          Expanded(child: Pressable(
                            onTap: () => context.push('/help?orderId=${order.id}&orderNumber=${Uri.encodeComponent(order.orderNumber)}'),
                            child: Container(
                              height: 42,
                              decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
                              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                                const Icon(Icons.chat_bubble_outline, size: 14, color: AppTheme.ink2),
                                const SizedBox(width: 6),
                                Text('مراسلة الدعم', style: AppTheme.cairo(fontSize: 12, fontWeight: FontWeight.w700, color: AppTheme.ink2)),
                              ]),
                            ),
                          )),
                        ]),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _header(BuildContext context, String title) {
    return Container(
      color: AppTheme.bg,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Row(children: [
        Pressable(
          onTap: () => context.pop(),
          child: Container(
            width: 36, height: 36,
            decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
            child: const Icon(Icons.arrow_forward, size: 16, color: AppTheme.ink),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(title, style: AppTheme.cairo(fontSize: 16, fontWeight: FontWeight.w900))),
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
          child: const Icon(Icons.more_horiz, size: 18, color: AppTheme.ink2),
        ),
      ]),
    );
  }
}

class _Card extends StatelessWidget {
  final String title;
  final Widget child;
  const _Card({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTheme.cairo(fontSize: 12.5, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.line)),
          child: child,
        ),
      ],
    );
  }
}

class _OrderStepper extends StatelessWidget {
  final OrderStatus status;
  const _OrderStepper({required this.status});

  @override
  Widget build(BuildContext context) {
    const stages = [
      (k: OrderStatus.pending,   l: 'أُكِّد'),
      (k: OrderStatus.preparing, l: 'جُهِّز'),
      (k: OrderStatus.ontheway,  l: 'في الطريق'),
      (k: OrderStatus.delivered, l: 'سُلِّم'),
    ];
    final idx = stages.indexWhere((s) => s.k == status);

    return Row(children: [
      for (int i = 0; i < stages.length; i++) ...[
        Column(children: [
          Container(
            width: 16, height: 16,
            decoration: BoxDecoration(
              color: i < idx ? AppTheme.green : i == idx ? AppTheme.brand : AppTheme.surface3,
              shape: BoxShape.circle,
            ),
            child: i < idx
                ? const Icon(Icons.check_rounded, size: 9, color: Colors.white)
                : Center(child: Container(width: 5, height: 5, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle))),
          ),
          const SizedBox(height: 3),
          Text(stages[i].l, style: AppTheme.cairo(
            fontSize: 8.5,
            fontWeight: i == idx ? FontWeight.w700 : FontWeight.w600,
            color: i < idx ? AppTheme.green : i == idx ? AppTheme.brand : AppTheme.ink3,
          )),
        ]),
        if (i < stages.length - 1)
          Expanded(child: Container(
            height: 2, margin: const EdgeInsets.only(bottom: 14),
            color: i < idx ? AppTheme.green : AppTheme.line,
          )),
      ],
    ]);
  }
}
