import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/api_service.dart';

final _retailerOrdersProvider = FutureProvider<List<dynamic>>((ref) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final retailerId = prefs.getString('user_id') ?? '';
    if (retailerId.isEmpty) return [];
    final res = await http
        .get(Uri.parse('${ApiService.baseUrl}/orders/retailer/$retailerId'));
    if (res.statusCode == 200) return jsonDecode(res.body) as List<dynamic>;
    return [];
  } catch (e) {
    return [];
  }
});

class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(_retailerOrdersProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text('طلباتي', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFFB87333)),
            onPressed: () => ref.refresh(_retailerOrdersProvider),
          )
        ],
      ),
      body: ordersAsync.when(
        data: (orders) {
          if (orders.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long_outlined, size: 80, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('لا توجد طلبات بعد',
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey)),
                  SizedBox(height: 8),
                  Text('ابدأ بتسوق من صفحة المنتجات',
                      style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index];
              final date = DateTime.tryParse(order['orderDate'] ?? '');
              final dateStr = date != null
                  ? '${date.day}/${date.month}/${date.year}'
                  : '—';
              final total = (order['finalTotalIQD'] as num?)?.toDouble() ?? 0;
              final status = _statusLabel(order['status'] ?? '');
              final merchantName = order['merchantName'] ?? '';
              final itemCount = order['itemCount'] ?? 0;

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 4))
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            merchantName.isNotEmpty ? merchantName : 'تاجر',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Color(0xFFB87333)),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: status.$2.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(status.$1,
                                style: TextStyle(
                                    color: status.$2,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Divider(height: 1),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.calendar_today,
                              size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text(dateStr,
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 13)),
                          const SizedBox(width: 16),
                          const Icon(Icons.inventory_2_outlined,
                              size: 14, color: Colors.grey),
                          const SizedBox(width: 4),
                          Text('$itemCount منتجات',
                              style: const TextStyle(
                                  color: Colors.grey, fontSize: 13)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('الإجمالي:',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                          Text(
                            '${total.toStringAsFixed(0)} د.ع',
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Color(0xFFB87333)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, s) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.wifi_off, size: 60, color: Colors.grey),
              const SizedBox(height: 16),
              const Text('تعذر الاتصال بالخادم',
                  style: TextStyle(
                      fontSize: 18, color: Colors.grey, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.refresh(_retailerOrdersProvider),
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFB87333)),
                child: const Text('إعادة المحاولة',
                    style: TextStyle(color: Colors.white)),
              )
            ],
          ),
        ),
      ),
    );
  }

  (String, Color) _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return ('قيد الانتظار', Colors.orange);
      case 'processing':
        return ('جاري التجهيز', Colors.blue);
      case 'completed':
        return ('مكتمل', Colors.green);
      case 'cancelled':
        return ('ملغي', Colors.red);
      default:
        return (status, Colors.grey);
    }
  }
}
