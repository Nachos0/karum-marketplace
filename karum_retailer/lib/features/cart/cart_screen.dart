import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../../core/models/local_cart_item.dart';
import '../../core/services/api_service.dart';
import '../../core/providers/exchange_rate_provider.dart';
import '../merchants/merchant_provider.dart';
import 'cart_provider.dart';
import 'multi_step_checkout_screen.dart';

final apiServiceProvider = Provider<ApiService>((ref) => ApiService());

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartState = ref.watch(cartProvider);
    final rate = ref.watch(exchangeRateProvider).maybeWhen(
          data: (r) => r,
          orElse: () => 1320.0,
        );
    final merchants = ref.watch(merchantsProvider).maybeWhen(
          data: (list) => list,
          orElse: () => [],
        );

    if (cartState.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('سلة المشتريات'),
          backgroundColor: Colors.white,
          elevation: 0,
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.remove_shopping_cart, size: 80, color: Colors.grey),
              SizedBox(height: 16),
              Text('سلتك فارغة',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey)),
              SizedBox(height: 8),
              Text('أضف منتجات من صفحة التجار',
                  style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text('سلة المشتريات',
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: cartState.keys.length,
        itemBuilder: (context, index) {
          final merchantId = cartState.keys.elementAt(index);
          final items = cartState[merchantId]!;

          final subtotalUSD =
              items.fold(0.0, (sum, item) => sum + (item.basePriceUSD * item.quantity));
          final subtotalIQD = subtotalUSD * rate;

          // Find merchant's real minimum order value
          final merchant = merchants.firstWhere(
            (m) => m.id == merchantId,
            orElse: () => Merchant(id: merchantId, businessName: merchantId),
          );
          final minOrderIQD = merchant.minimumOrderValueIQD;
          final canCheckout = subtotalIQD >= minOrderIQD;
          final remaining = minOrderIQD - subtotalIQD;

          return Container(
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Merchant header
                  Row(
                    children: [
                      const Icon(Icons.storefront, color: Color(0xFFB87333)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          merchant.businessName,
                          style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFB87333)),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),

                  // Min order banner
                  if (minOrderIQD > 0)
                    Container(
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: canCheckout
                            ? Colors.green.shade50
                            : Colors.orange.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            canCheckout
                                ? Icons.check_circle
                                : Icons.info_outline,
                            size: 16,
                            color: canCheckout ? Colors.green : Colors.orange,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              canCheckout
                                  ? 'وصلت للحد الأدنى للطلب ✓'
                                  : 'الحد الأدنى ${minOrderIQD.toStringAsFixed(0)} د.ع — أضف ${remaining.toStringAsFixed(0)} د.ع أكثر',
                              style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: canCheckout
                                      ? Colors.green.shade700
                                      : Colors.orange.shade800),
                            ),
                          ),
                        ],
                      ),
                    ),

                  const Divider(height: 28),

                  // Cart items
                  ...items.map((item) {
                    final itemIqd = (item.basePriceUSD * rate).toStringAsFixed(0);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                                color: const Color(0xFFF4F6F8),
                                borderRadius: BorderRadius.circular(8)),
                            child: const Icon(Icons.inventory_2,
                                color: Colors.grey),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14)),
                                Text('$itemIqd د.ع × ${item.quantity}',
                                    style: const TextStyle(
                                        color: Color(0xFFB87333),
                                        fontSize: 13)),
                              ],
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFFF4F6F8),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove,
                                      color: Color(0xFFB87333), size: 18),
                                  onPressed: () => ref
                                      .read(cartProvider.notifier)
                                      .removeItem(
                                          item.merchantId, item.productId),
                                ),
                                Text('${item.quantity}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16)),
                                IconButton(
                                  icon: const Icon(Icons.add,
                                      color: Color(0xFFB87333), size: 18),
                                  onPressed: () => ref
                                      .read(cartProvider.notifier)
                                      .addItem(LocalCartItem(
                                        productId: item.productId,
                                        name: item.name,
                                        basePriceUSD: item.basePriceUSD,
                                        merchantId: item.merchantId,
                                        quantity: 1,
                                      )),
                                ),
                              ],
                            ),
                          )
                        ],
                      ),
                    );
                  }),

                  const Divider(height: 24),

                  // Total
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('المجموع:',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('${subtotalIQD.toStringAsFixed(0)} د.ع',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 20,
                              color: Color(0xFFB87333))),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Checkout button
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: canCheckout
                          ? () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => MultiStepCheckoutScreen(
                                    merchantId: merchantId,
                                    merchantName: merchant.businessName,
                                    items: items,
                                  ),
                                ),
                              );
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFB87333),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: Colors.grey.shade300,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('متابعة الدفع',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'Cairo')),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _checkout(BuildContext context, WidgetRef ref,
      String merchantId, List<LocalCartItem> items) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final success = await ref.read(apiServiceProvider).checkout(merchantId, items);
      if (success) {
        ref.read(cartProvider.notifier).clearCartForMerchant(merchantId);
        messenger.showSnackBar(const SnackBar(
          content: Text('✅ تم إرسال الطلب بنجاح!'),
          backgroundColor: Color(0xFFB87333),
        ));
      } else {
        messenger.showSnackBar(const SnackBar(
          content: Text('فشل الطلب، حاول مرة أخرى'),
          backgroundColor: Colors.red,
        ));
      }
    } catch (e) {
      // Parse server error for below_minimum code
      try {
        final body = e.toString();
        if (body.contains('below_minimum')) {
          final json = jsonDecode(body.split('body: ').last);
          messenger.showSnackBar(SnackBar(
            content: Text(json['message'] ?? 'الطلب أقل من الحد الأدنى'),
            backgroundColor: Colors.orange,
            duration: const Duration(seconds: 4),
          ));
          return;
        }
      } catch (_) {}
      messenger.showSnackBar(SnackBar(
        content: Text('خطأ: $e'),
        backgroundColor: Colors.red,
      ));
    }
  }
}
