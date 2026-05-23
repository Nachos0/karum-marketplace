import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/models.dart';
import '../data/api_models.dart';
import '../providers/cart_provider.dart';
import '../providers/api_providers.dart';
import '../theme.dart';
import '../widgets/pressable.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  String _tab = 'active';
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) ref.invalidate(ordersProvider);
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(ordersProvider);
    final allOrders = ordersAsync.valueOrNull ?? [];

    final active = allOrders.where((o) {
      final s = o.status.toLowerCase();
      return s == 'pending' || s == 'accepted' || s == 'preparing' || s == 'outfordelivery';
    }).toList();
    final done = allOrders.where((o) => o.status.toLowerCase() == 'delivered').toList();
    final cancelled = allOrders.where((o) => o.status.toLowerCase() == 'cancelled').toList();
    final list = _tab == 'active' ? active : _tab == 'done' ? done : cancelled;

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: AppTheme.bg,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('طلباتي', style: AppTheme.cairo(fontSize: 18, fontWeight: FontWeight.w900)),
                  Container(
                    width: 36, height: 36,
                    decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
                    child: const Icon(Icons.search_rounded, size: 17, color: AppTheme.ink2),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
                child: Row(
                  children: [
                    _Tab('active', 'جارية · ${arnFormat(active.length)}', _tab, () => setState(() => _tab = 'active')),
                    _Tab('done',   'مكتملة · ${arnFormat(done.length)}',  _tab, () => setState(() => _tab = 'done')),
                    _Tab('cancel', 'ملغاة',                                _tab, () => setState(() => _tab = 'cancel')),
                  ],
                ),
              ),
            ),

            Expanded(
              child: ordersAsync.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : list.isEmpty
                      ? Center(
                          child: Container(
                            margin: const EdgeInsets.all(16),
                            padding: const EdgeInsets.fromLTRB(16, 30, 16, 30),
                            decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.line)),
                            child: Center(child: Text('لا توجد طلبات في هذه القائمة.', style: AppTheme.cairo(fontSize: 12, color: AppTheme.ink3))),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: list.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (_, i) => _OrderCard(order: list[i]),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  final String key2;
  final String label;
  final String current;
  final VoidCallback onTap;
  const _Tab(this.key2, this.label, this.current, this.onTap);

  @override
  Widget build(BuildContext context) {
    final active = current == key2;
    return Expanded(
      child: Pressable(
        onTap: onTap,
        child: Container(
          height: 34,
          decoration: BoxDecoration(
            color: active ? AppTheme.ink : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Center(
            child: Text(label, style: AppTheme.cairo(fontSize: 11.5, fontWeight: FontWeight.w700, color: active ? Colors.white : AppTheme.ink3)),
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends ConsumerWidget {
  final ApiOrder order;
  const _OrderCard({required this.order});

  ({Color bg, Color fg}) get _tone => switch (order.orderStatus) {
    OrderStatus.ontheway  => (bg: AppTheme.blueSoft,  fg: AppTheme.blue),
    OrderStatus.preparing => (bg: AppTheme.amberSoft, fg: AppTheme.amber),
    OrderStatus.pending   => (bg: AppTheme.surface3,  fg: AppTheme.ink2),
    OrderStatus.delivered => (bg: AppTheme.greenSoft, fg: AppTheme.green),
    OrderStatus.cancelled => (bg: AppTheme.redSoft,   fg: AppTheme.red),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tone = _tone;
    final dateStr = order.orderDate.length >= 10 ? order.orderDate.substring(0, 10) : order.orderDate;

    return Pressable(
      onTap: () => context.push('/order/${order.id}'),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: AppTheme.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.line)),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(color: AppTheme.surface2, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppTheme.line)),
                  child: Center(child: Text(
                    order.merchantName.isNotEmpty ? order.merchantName.substring(0, 1) : 'م',
                    style: AppTheme.cairo(fontSize: 16, fontWeight: FontWeight.w900),
                  )),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text('#${order.orderNumber}', style: AppTheme.mono(fontSize: 10.5, color: AppTheme.ink3, fontWeight: FontWeight.w700)),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.fromLTRB(7, 2, 7, 2),
                            decoration: BoxDecoration(color: tone.bg, borderRadius: BorderRadius.circular(5)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(width: 5, height: 5, decoration: BoxDecoration(color: tone.fg, shape: BoxShape.circle)),
                                const SizedBox(width: 4),
                                Text(order.statusLabel, style: AppTheme.cairo(fontSize: 9.5, fontWeight: FontWeight.w700, color: tone.fg)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(order.merchantName, style: AppTheme.cairo(fontSize: 12, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 1),
                      Text('${arnFormat(order.itemCount)} منتجات · $dateStr', style: AppTheme.cairo(fontSize: 10.5, color: AppTheme.ink3)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(fmtIQD(order.finalTotalIQD), style: AppTheme.mono(fontSize: 14, fontWeight: FontWeight.w900)),
                    Text('د.ع', style: AppTheme.cairo(fontSize: 9.5, color: AppTheme.ink3)),
                  ],
                ),
              ],
            ),

            if (order.orderStatus == OrderStatus.ontheway) ...[
              const SizedBox(height: 10),
              _OrderStepper(status: order.orderStatus),
            ],

            if (order.orderStatus == OrderStatus.delivered) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Pressable(
                      onTap: () {
                        for (final item in order.items) {
                          ref.read(cartProvider.notifier).setQty(item.productId, item.quantity);
                        }
                        context.go('/cart');
                      },
                      child: Container(
                        height: 30,
                        decoration: BoxDecoration(color: AppTheme.surface2, borderRadius: BorderRadius.circular(8), border: Border.all(color: AppTheme.line)),
                        child: Center(child: Text('إعادة الطلب', style: AppTheme.cairo(fontSize: 11, fontWeight: FontWeight.w700))),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Pressable(
                      onTap: () {},
                      child: Container(
                        height: 30,
                        decoration: BoxDecoration(color: AppTheme.surface2, borderRadius: BorderRadius.circular(8), border: Border.all(color: AppTheme.line)),
                        child: Center(child: Text('الفاتورة', style: AppTheme.cairo(fontSize: 11, fontWeight: FontWeight.w700))),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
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

    return Row(
      children: [
        for (int i = 0; i < stages.length; i++) ...[
          Column(
            children: [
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
              Text(
                stages[i].l,
                style: AppTheme.cairo(
                  fontSize: 8.5,
                  fontWeight: i == idx ? FontWeight.w700 : FontWeight.w600,
                  color: i < idx ? AppTheme.green : i == idx ? AppTheme.brand : AppTheme.ink3,
                ),
              ),
            ],
          ),
          if (i < stages.length - 1)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.only(bottom: 14),
                color: i < idx ? AppTheme.green : AppTheme.line,
              ),
            ),
        ],
      ],
    );
  }
}
