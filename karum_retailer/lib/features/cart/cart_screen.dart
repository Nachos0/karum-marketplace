import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/local_cart_item.dart';
import '../../core/services/api_service.dart';
import 'cart_provider.dart';

final apiServiceProvider = Provider<ApiService>((ref) => ApiService());

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartState = ref.watch(cartProvider);

    if (cartState.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('سلة المشتريات'), backgroundColor: Colors.white),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Icon(Icons.remove_shopping_cart, size: 80, color: Colors.grey),
              SizedBox(height: 16),
              Text('سلتك فارغة', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('سلة المشتريات'),
        backgroundColor: Colors.white,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: cartState.keys.length,
        itemBuilder: (context, index) {
          final merchantId = cartState.keys.elementAt(index);
          final items = cartState[merchantId]!;
          
          final subtotalUSD = items.fold(0.0, (sum, item) => sum + (item.basePriceUSD * item.quantity));
          final subtotalIQD = subtotalUSD * 1310;
          final canCheckout = subtotalIQD >= 50000;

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
                  Row(
                    children: [
                      const Icon(Icons.storefront, color: Color(0xFFB87333)),
                      const SizedBox(width: 8),
                      Text(
                        'تاجر #$merchantId',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFB87333)),
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  ...items.map((item) {
                    final itemIqd = (item.basePriceUSD * 1310).toStringAsFixed(0);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 60, height: 60,
                            decoration: BoxDecoration(color: const Color(0xFFF4F6F8), borderRadius: BorderRadius.circular(8)),
                            child: const Icon(Icons.inventory_2, color: Colors.grey),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start, // RTL -> right
                              children: [
                                Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                Text('$itemIqd د.ع', style: const TextStyle(color: Color(0xFFB87333))),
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
                                  icon: const Icon(Icons.remove, color: Color(0xFFB87333)),
                                  onPressed: () {
                                    ref.read(cartProvider.notifier).removeItem(item.merchantId, item.productId);
                                  },
                                ),
                                Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                IconButton(
                                  icon: const Icon(Icons.add, color: Color(0xFFB87333)),
                                  onPressed: () {
                                    ref.read(cartProvider.notifier).addItem(
                                      LocalCartItem(
                                        productId: item.productId,
                                        name: item.name,
                                        basePriceUSD: item.basePriceUSD,
                                        merchantId: item.merchantId,
                                        quantity: 1,
                                      )
                                    );
                                  },
                                ),
                              ],
                            ),
                          )
                        ],
                      ),
                    );
                  }),
                  const Divider(height: 32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('المجموع:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text('${subtotalIQD.toStringAsFixed(0)} د.ع', 
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFFB87333))),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (!canCheckout)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 12.0),
                      child: Text(
                        'الحد الأدنى للطلب هو 50,000 دينار',
                        style: TextStyle(color: Colors.red, fontSize: 12, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: canCheckout
                          ? () async {
                              final success = await ref.read(apiServiceProvider).checkout(merchantId, items);
                              if (success) {
                                ref.read(cartProvider.notifier).clearCartForMerchant(merchantId);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('تم إرسال الطلب بنجاح!')),
                                  );
                                }
                              } else {
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('فشل الطلب، حاول مرة أخرى')),
                                  );
                                }
                              }
                            }
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFB87333),
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: Colors.grey.shade300,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('إرسال طلب التاجر', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ),
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
