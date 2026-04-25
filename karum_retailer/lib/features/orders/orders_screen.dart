import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';

import '../../constants/app_strings.dart';
import '../../theme/app_colors.dart';
import '../../core/models/local_cart_item.dart';
import '../../core/services/api_service.dart';
import '../cart/cart_provider.dart';
import '../root/root_screen.dart';
import 'order_detail_screen.dart';

// ─── Helpers ─────────────────────────────────────────────────────────────────

String _fmt(double v) => v
    .toStringAsFixed(0)
    .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

// ─── Provider ─────────────────────────────────────────────────────────────────

final _ordersProvider =
    FutureProvider.family<List<dynamic>, String>((ref, filter) async {
  final res = await ApiService.get('/orders/me?status=$filter&pageSize=50');
  final data = res['data'];
  return data is List ? data : [];
});

// ─── Status helpers ───────────────────────────────────────────────────────────

(String, Color, Color) _statusInfo(String status) => switch (status) {
      'Pending' => (AppStrings.statusPending, AppColors.warning, AppColors.warningTint),
      'Accepted' => (AppStrings.statusAccepted, AppColors.info, const Color(0xFFE3F2FD)),
      'Preparing' => (AppStrings.statusPreparing, const Color(0xFF7B1FA2), const Color(0xFFF3E5F5)),
      'OutForDelivery' => (AppStrings.statusOutForDelivery, const Color(0xFF00796B), const Color(0xFFE0F2F1)),
      'Delivered' => (AppStrings.statusDelivered, AppColors.success, AppColors.successTint),
      'Cancelled' => (AppStrings.statusCancelled, AppColors.danger, AppColors.dangerTint),
      'Disputed' => (AppStrings.statusDisputed, const Color(0xFFBF360C), const Color(0xFFFBE9E7)),
      _ => (status, AppColors.inkMuted, AppColors.bgGrey),
    };

// ─── Status step index (for progress timeline) ────────────────────────────────

int _stepIndex(String status) => switch (status) {
      'Pending' => 0,
      'Accepted' => 1,
      'Preparing' => 2,
      'OutForDelivery' => 3,
      'Delivered' => 4,
      _ => -1, // cancelled/disputed — no progress
    };

const _activeSteps = [
  ('قيد الانتظار', Icons.hourglass_top_rounded),
  ('مقبول', Icons.check_circle_outline_rounded),
  ('جاري التحضير', Icons.inventory_2_outlined),
  ('في الطريق', Icons.local_shipping_outlined),
  ('مكتمل', Icons.verified_rounded),
];

// ─── Screen ───────────────────────────────────────────────────────────────────

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  static const _tabs = [
    ('active', AppStrings.activeOrders),
    ('Delivered', AppStrings.completedOrders),
    ('Cancelled', AppStrings.cancelledOrders),
  ];

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgGrey,
      appBar: AppBar(
        backgroundColor: AppColors.warmWhite,
        title: Text(AppStrings.myOrders,
            style: Theme.of(context).textTheme.titleLarge),
        automaticallyImplyLeading: false,
        centerTitle: true,
        bottom: TabBar(
          controller: _tabCtrl,
          tabs: _tabs.map((t) => Tab(text: t.$2)).toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabCtrl,
        children: _tabs.map((t) => _OrdersList(filter: t.$1)).toList(),
      ),
    );
  }
}

// ─── Orders list ──────────────────────────────────────────────────────────────

class _OrdersList extends ConsumerWidget {
  final String filter;
  const _OrdersList({required this.filter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(_ordersProvider(filter));

    return ordersAsync.when(
      data: (orders) {
        if (orders.isEmpty) return _EmptyOrders(filter: filter);
        return RefreshIndicator(
          color: AppColors.copper,
          onRefresh: () async => ref.invalidate(_ordersProvider(filter)),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            itemCount: orders.length,
            itemBuilder: (_, i) => _OrderCard(
              order: orders[i] as Map<String, dynamic>,
            ),
          ),
        );
      },
      loading: () => const _OrdersSkeleton(),
      error: (e, _) => _ErrorState(onRetry: () => ref.invalidate(_ordersProvider(filter))),
    );
  }
}

// ─── Empty state ──────────────────────────────────────────────────────────────

class _EmptyOrders extends ConsumerWidget {
  final String filter;
  const _EmptyOrders({required this.filter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: const BoxDecoration(
                  color: AppColors.copperTint, shape: BoxShape.circle),
              child: const Icon(Icons.receipt_long_outlined,
                  size: 48, color: AppColors.copper),
            ),
            const SizedBox(height: 24),
            Text(AppStrings.noOrders,
                style: tt.headlineSmall?.copyWith(color: AppColors.ink)),
            const SizedBox(height: 8),
            Text('تصفح المنتجات وابدأ طلبك الأول',
                style: tt.bodyMedium?.copyWith(color: AppColors.inkMuted),
                textAlign: TextAlign.center),
            if (filter != 'Cancelled') ...[
              const SizedBox(height: 28),
              ElevatedButton(
                onPressed: () =>
                    ref.read(rootNavProvider.notifier).state = 0,
                child: Text(AppStrings.startShopping),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Error state ──────────────────────────────────────────────────────────────

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.wifi_off_rounded, size: 60, color: AppColors.inkLight),
          const SizedBox(height: 16),
          Text(AppStrings.networkError,
              style: tt.bodyMedium?.copyWith(color: AppColors.inkMuted),
              textAlign: TextAlign.center),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(AppStrings.retry),
          ),
        ],
      ),
    );
  }
}

// ─── Order card ───────────────────────────────────────────────────────────────

class _OrderCard extends ConsumerWidget {
  final Map<String, dynamic> order;
  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tt = Theme.of(context).textTheme;
    final orderId = order['id']?.toString() ?? '';
    final merchantName = (order['merchantName'] ?? '') as String;
    final merchantLogoUrl = (order['merchantLogoUrl'] ?? '') as String;
    final total = (order['finalTotalIQD'] as num?)?.toDouble() ?? 0;
    final status = (order['status'] ?? '') as String;
    final orderDate = DateTime.tryParse((order['orderDate'] ?? '') as String);
    final dateStr = orderDate != null
        ? '${orderDate.day}/${orderDate.month}/${orderDate.year}'
        : '—';
    final itemCount =
        (order['itemCount'] as num?)?.toInt() ??
        (order['items'] as List?)?.length ??
        0;
    final isDelivered = status == 'Delivered';
    final stepIndex = _stepIndex(status);
    final (statusLabel, statusFg, statusBg) = _statusInfo(status);

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        Navigator.of(context).push(MaterialPageRoute(
          builder: (_) =>
              OrderDetailScreen(orderId: orderId, initialData: order),
        ));
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(
                color: AppColors.shadowLight,
                blurRadius: 12,
                offset: Offset(0, 4)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Header row ──────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.copperTint,
                    backgroundImage: merchantLogoUrl.isNotEmpty
                        ? NetworkImage(merchantLogoUrl)
                        : null,
                    child: merchantLogoUrl.isEmpty
                        ? const Icon(Icons.storefront_outlined,
                            color: AppColors.copper, size: 20)
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(merchantName,
                            style: tt.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(
                          '$dateStr  •  $itemCount ${itemCount == 1 ? 'منتج' : 'منتجات'}',
                          style:
                              tt.bodySmall?.copyWith(color: AppColors.inkMuted),
                        ),
                      ],
                    ),
                  ),
                  // Status badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: Text(statusLabel,
                        style: tt.labelSmall?.copyWith(
                            color: statusFg,
                            fontWeight: FontWeight.w700,
                            fontSize: 11)),
                  ),
                ],
              ),
            ),

            // ── Progress timeline (active orders only) ─────────────────
            if (stepIndex >= 0) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: 16, vertical: 12),
                child: _StatusTimeline(currentStep: stepIndex),
              ),
            ],

            const Divider(height: 1),

            // ── Total row ───────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(AppStrings.totalLabel,
                      style:
                          tt.bodySmall?.copyWith(color: AppColors.inkMuted)),
                  Text('${_fmt(total)} د.ع',
                      style: tt.titleMedium?.copyWith(
                          color: AppColors.copper,
                          fontWeight: FontWeight.w800)),
                ],
              ),
            ),

            // ── Reorder button (completed orders) ───────────────────────
            if (isDelivered) ...[
              const Divider(height: 1),
              TextButton.icon(
                onPressed: () => _reorder(context, ref, order),
                icon: const Icon(Icons.refresh_rounded,
                    size: 16, color: AppColors.copper),
                label: Text(AppStrings.repeatOrder,
                    style: tt.labelMedium
                        ?.copyWith(color: AppColors.copper)),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  foregroundColor: AppColors.copper,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _reorder(
      BuildContext context, WidgetRef ref, Map<String, dynamic> order) async {
    final items = (order['items'] as List?) ?? [];
    if (items.isEmpty) return;
    HapticFeedback.mediumImpact();

    int added = 0;
    for (final item in items) {
      final m = item as Map<String, dynamic>;
      ref.read(cartProvider.notifier).addItem(LocalCartItem(
            productId: m['productId']?.toString() ?? '',
            name: (m['productName'] ?? '') as String,
            basePriceUSD:
                (m['unitPriceIQD'] as num?)?.toDouble() ?? 0,
            merchantId: (order['merchantId'] ?? '').toString(),
            merchantName: (order['merchantName'] ?? '') as String,
            unit: (m['unit'] ?? 'حبة') as String,
            quantity: (m['quantity'] as num?)?.toInt() ?? 1,
          ));
      added++;
    }

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('$added ${AppStrings.itemsToCart}'),
      action: SnackBarAction(
        label: AppStrings.goToCart,
        textColor: AppColors.copperLight,
        onPressed: () => ref.read(rootNavProvider.notifier).state = 2,
      ),
    ));
  }
}

// ─── Status timeline ──────────────────────────────────────────────────────────

class _StatusTimeline extends StatelessWidget {
  final int currentStep;
  const _StatusTimeline({required this.currentStep});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(_activeSteps.length * 2 - 1, (i) {
        // Connector line
        if (i.isOdd) {
          final stepBefore = i ~/ 2;
          final filled = stepBefore < currentStep;
          return Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              height: 2,
              color: filled ? AppColors.copper : AppColors.bgGrey,
            ),
          );
        }

        // Step dot
        final step = i ~/ 2;
        final done = step < currentStep;
        final active = step == currentStep;
        final (label, icon) = _activeSteps[step];

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: active ? 28 : 22,
              height: active ? 28 : 22,
              decoration: BoxDecoration(
                color: done || active ? AppColors.copper : AppColors.bgGrey,
                shape: BoxShape.circle,
                boxShadow: active
                    ? [
                        BoxShadow(
                          color: Color.fromRGBO(184, 115, 51, 0.4),
                          blurRadius: 8,
                          spreadRadius: 2,
                        )
                      ]
                    : [],
              ),
              child: Icon(
                done ? Icons.check_rounded : icon,
                color: done || active ? Colors.white : AppColors.inkLight,
                size: active ? 15 : 12,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                color: done || active ? AppColors.copper : AppColors.inkLight,
                fontWeight:
                    active ? FontWeight.w700 : FontWeight.w400,
              ),
            ),
          ],
        );
      }),
    );
  }
}

// ─── Skeleton ─────────────────────────────────────────────────────────────────

class _OrdersSkeleton extends StatelessWidget {
  const _OrdersSkeleton();

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.bgGrey,
      highlightColor: AppColors.cardWhite,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        itemCount: 4,
        itemBuilder: (ctx, i) => Container(
          margin: const EdgeInsets.only(bottom: 14),
          height: 140,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    );
  }
}
