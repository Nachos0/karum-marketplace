import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
        appBar: AppBar(title: const Text('Cart')),
        body: const Center(child: Text('Your cart is empty.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Grouped Checkouts'),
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

          return Card(
            margin: const EdgeInsets.only(bottom: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 3,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Merchant #$merchantId',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFFB87333)),
                  ),
                  const Divider(),
                  ...items.map((item) {
                    final itemIqd = (item.basePriceUSD * 1310).toStringAsFixed(0);
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(item.name),
                      subtitle: Text('Qty: ${item.quantity}  |  \$${item.basePriceUSD.toStringAsFixed(2)}'),
                      trailing: Text('$itemIqd IQD', style: const TextStyle(fontWeight: FontWeight.bold)),
                    );
                  }),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Subtotal:', style: TextStyle(fontWeight: FontWeight.bold)),
                      Text('${subtotalIQD.toStringAsFixed(0)} IQD', 
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (!canCheckout)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8.0),
                      child: Text(
                        'Add more items to reach minimum order (50,000 IQD).',
                        style: TextStyle(color: Colors.red, fontSize: 12),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ElevatedButton(
                    onPressed: canCheckout
                        ? () async {
                            final success = await ref.read(apiServiceProvider).checkout(merchantId, items);
                            if (success) {
                              ref.read(cartProvider.notifier).clearCartForMerchant(merchantId);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Checkout successful for Merchant #$merchantId')),
                                );
                              }
                            } else {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Checkout failed')),
                                );
                              }
                            }
                          }
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFB87333),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade300,
                    ),
                    child: Text('Checkout Merchant $merchantId'),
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
