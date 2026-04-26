import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/api_service.dart';
import '../../core/models/order_model.dart';
import '../../core/widgets/karum_widgets.dart';
import '../../constants/app_strings.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen> {
  String? _filter; // null = all
  List<OrderModel> _orders = [];
  bool _loading = true;
  String? _error;

  static const _statuses = ['Pending', 'Processing', 'Shipped', 'Delivered', 'Cancelled'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final raw = await ApiService.getMyOrders(status: _filter);
      setState(() {
        _orders = raw.map((j) => OrderModel.fromJson(j as Map<String, dynamic>)).toList();
        _loading = false;
      });
    } catch (e) {
      setState(() { _error = e.toString().replaceFirst('Exception: ', ''); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final s = (String k) => AppStrings.t(lang, k);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        title: Text(s('orders'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.textSec),
            onPressed: _load,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilterTabs(s),
          Expanded(child: _buildBody(lang, s)),
        ],
      ),
    );
  }

  Widget _buildFilterTabs(String Function(String) s) {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _TabChip(label: s('all'), active: _filter == null, onTap: () { setState(() => _filter = null); _load(); }),
          ..._statuses.map((st) => _TabChip(
            label: st,
            active: _filter == st,
            onTap: () { setState(() => _filter = st); _load(); },
          )),
        ],
      ),
    );
  }

  Widget _buildBody(String lang, String Function(String) s) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: AppColors.error, size: 40),
            const SizedBox(height: 12),
            Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSec)),
            const SizedBox(height: 16),
            TextButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      );
    }
    if (_orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('📦', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 16),
            Text(s('no_orders'), style: const TextStyle(fontSize: 15, color: AppColors.textSec)),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.primary,
      child: ListView.builder(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 100),
        itemCount: _orders.length,
        itemBuilder: (ctx, i) => _OrderCard(order: _orders[i], lang: lang, onReorder: _reorder),
      ),
    );
  }

  void _reorder(OrderModel order) {
    // Re-add all items to cart
    // Products in order don't have full ProductModel, just notify user
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Reorder: browse ${order.merchantName ?? 'merchant'} to add items'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.primary,
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final OrderModel order;
  final String lang;
  final void Function(OrderModel) onReorder;
  const _OrderCard({required this.order, required this.lang, required this.onReorder});

  @override
  Widget build(BuildContext context) {
    final s = (String k) => AppStrings.t(lang, k);
    final statusColor = _statusColor(order.status);
    final dateStr = '${order.orderDate.day}/${order.orderDate.month}/${order.orderDate.year}';

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.merchantName ?? 'Merchant',
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text),
                      ),
                      const SizedBox(height: 2),
                      Text('Order #${order.id.length > 8 ? order.id.substring(0, 8) : order.id}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSec)),
                      Text(dateStr, style: const TextStyle(fontSize: 12, color: AppColors.textTer)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        order.status,
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: statusColor),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      fmtIQD(order.finalTotalIQD),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppColors.primary),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (order.orderItems.isNotEmpty) ...[
            const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Text(
                order.orderItems.map((i) => '${i.quantity}× ${i.productName}').join(' · '),
                style: const TextStyle(fontSize: 12, color: AppColors.textSec),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          const Divider(height: 1, color: AppColors.border),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
            child: Row(
              children: [
                if (order.paymentDue != null && order.status != 'Delivered') ...[
                  const Icon(Icons.schedule, size: 14, color: AppColors.error),
                  const SizedBox(width: 4),
                  Text(
                    'Due: ${order.paymentDue!.day}/${order.paymentDue!.month}/${order.paymentDue!.year}',
                    style: const TextStyle(fontSize: 12, color: AppColors.error),
                  ),
                  const Spacer(),
                ],
                if (order.status == 'Delivered') ...[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => onReorder(order),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      child: Text(s('reorder'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
                if (order.status == 'Pending' || order.status == 'Processing') ...[
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.accentPale,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 10,
                          height: 10,
                          child: CircularProgressIndicator(color: AppColors.accentDark, strokeWidth: 2),
                        ),
                        const SizedBox(width: 6),
                        Text(order.status, style: const TextStyle(fontSize: 12, color: AppColors.accentDark, fontWeight: FontWeight.w600)),
                      ],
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

  Color _statusColor(String status) {
    switch (status) {
      case 'Delivered': return AppColors.success;
      case 'Shipped': return AppColors.accentDark;
      case 'Processing': return AppColors.primary;
      case 'Cancelled': return AppColors.error;
      default: return AppColors.textSec;
    }
  }
}

class _TabChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _TabChip({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 8, bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? AppColors.primary : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: active ? Colors.white : AppColors.textSec),
        ),
      ),
    );
  }
}
