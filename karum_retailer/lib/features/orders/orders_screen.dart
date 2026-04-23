import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/services/api_service.dart';
import '../../core/models/local_cart_item.dart';
import '../cart/cart_provider.dart';
import '../root/root_screen.dart';
import 'order_detail_screen.dart';

// Providers per status filter
final _ordersProvider = FutureProvider.family<List<dynamic>, String>((ref, filter) async {
  final res = await ApiService.get('/orders/me?status=$filter&pageSize=50');
  final data = res['data'];
  return data is List ? data : [];
});

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  static const _tabs = [
    ('active', 'الجارية'),
    ('Delivered', 'المكتملة'),
    ('Cancelled', 'الملغية'),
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
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text('طلباتي', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        bottom: TabBar(
          controller: _tabCtrl,
          labelColor: const Color(0xFFB87333),
          unselectedLabelColor: Colors.grey,
          indicatorColor: const Color(0xFFB87333),
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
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

class _OrdersList extends ConsumerWidget {
  final String filter;
  const _OrdersList({required this.filter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(_ordersProvider(filter));

    return ordersAsync.when(
      data: (orders) {
        if (orders.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.receipt_long_outlined, size: 72, color: Colors.grey),
                const SizedBox(height: 16),
                const Text('لا توجد طلبات', style: TextStyle(fontSize: 18, color: Colors.grey, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                if (filter == 'active' || filter == 'Delivered')
                  ElevatedButton(
                    onPressed: () => ref.read(rootNavProvider.notifier).state = 0,
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFB87333)),
                    child: const Text('ابدأ التسوق', style: TextStyle(color: Colors.white)),
                  ),
              ],
            ),
          );
        }
        return RefreshIndicator(
          color: const Color(0xFFB87333),
          onRefresh: () async => ref.invalidate(_ordersProvider(filter)),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (_, i) => _OrderCard(order: orders[i] as Map<String, dynamic>, filter: filter),
          ),
        );
      },
      loading: () => _OrdersSkeleton(),
      error: (e, _) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off, size: 60, color: Colors.grey),
            const SizedBox(height: 16),
            const Text('تعذر الاتصال', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => ref.invalidate(_ordersProvider(filter)),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFB87333)),
              child: const Text('إعادة المحاولة', style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderCard extends ConsumerWidget {
  final Map<String, dynamic> order;
  final String filter;
  const _OrderCard({required this.order, required this.filter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderId = order['id']?.toString() ?? '';
    final merchantName = order['merchantName'] ?? '';
    final merchantLogoUrl = order['merchantLogoUrl'] ?? '';
    final total = (order['finalTotalIQD'] as num?)?.toDouble() ?? 0;
    final status = order['status'] ?? '';
    final orderDate = DateTime.tryParse(order['orderDate'] ?? '');
    final dateStr = orderDate != null ? '${orderDate.day}/${orderDate.month}/${orderDate.year}' : '—';
    final itemCount = order['itemCount'] ?? (order['items'] as List?)?.length ?? 0;
    final isCompleted = status == 'Delivered';

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: orderId, initialData: order)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: const Color(0xFFFDE8D7),
                        backgroundImage: merchantLogoUrl.isNotEmpty ? NetworkImage(merchantLogoUrl) : null,
                        child: merchantLogoUrl.isEmpty
                            ? const Icon(Icons.store, color: Color(0xFFB87333), size: 18)
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(merchantName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            Text('$dateStr  •  $itemCount منتجات', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      ),
                      _StatusBadge(status: status),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${total.toStringAsFixed(0)} د.ع',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFFB87333))),
                      const Text('الإجمالي', style: TextStyle(color: Colors.grey)),
                    ],
                  ),
                ],
              ),
            ),
            if (isCompleted)
              Container(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: Color(0xFFF0F0F0))),
                ),
                child: TextButton.icon(
                  onPressed: () => _reorder(context, ref, order),
                  icon: const Icon(Icons.refresh, size: 16, color: Color(0xFFB87333)),
                  label: const Text('كرر الطلب', style: TextStyle(color: Color(0xFFB87333), fontWeight: FontWeight.bold)),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _reorder(BuildContext context, WidgetRef ref, Map<String, dynamic> order) async {
    final items = (order['items'] as List?) ?? [];
    if (items.isEmpty) return;

    int added = 0;
    for (final item in items) {
      final m = item as Map<String, dynamic>;
      ref.read(cartProvider.notifier).addItem(LocalCartItem(
        productId: m['productId']?.toString() ?? '',
        name: m['productName'] ?? '',
        basePriceUSD: (m['unitPriceIQD'] as num?)?.toDouble() ?? 0,
        merchantId: order['merchantId']?.toString() ?? '',
        merchantName: order['merchantName'] ?? '',
        unit: m['unit'] ?? 'حبة',
        quantity: (m['quantity'] as num?)?.toInt() ?? 1,
      ));
      added++;
    }

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('أضيف $added منتجات لسلتك'),
      backgroundColor: const Color(0xFFB87333),
      action: SnackBarAction(
        label: 'السلة',
        textColor: Colors.white,
        onPressed: () => ref.read(rootNavProvider.notifier).state = 2,
      ),
    ));
  }
}

// ── Status Badge ─────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final (label, color) = _info();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }

  (String, Color) _info() => switch (status) {
    'Pending' => ('قيد الانتظار', Colors.orange),
    'Accepted' => ('مقبول', Colors.blue),
    'Preparing' => ('جاري التحضير', Colors.purple),
    'OutForDelivery' => ('في الطريق', Colors.teal),
    'Delivered' => ('مكتمل', Colors.green),
    'Cancelled' => ('ملغي', Colors.red),
    'Disputed' => ('نزاع', Colors.deepOrange),
    _ => (status, Colors.grey),
  };
}

// ── Skeleton ─────────────────────────────────────────────────────────────────

class _OrdersSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 4,
        itemBuilder: (_, __) => Container(
          margin: const EdgeInsets.only(bottom: 14),
          height: 120,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}
