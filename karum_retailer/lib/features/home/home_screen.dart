import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/api_service.dart';
import '../../core/models/local_cart_item.dart';
import '../cart/cart_provider.dart';
import '../cart/cart_screen.dart';

final apiServiceProvider = Provider<ApiService>((ref) => ApiService());

final catalogProvider = FutureProvider<List<dynamic>>((ref) async {
  return ref.read(apiServiceProvider).fetchCatalog();
});

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalogAsync = ref.watch(catalogProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kārum Retailer'),
        backgroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.shopping_cart, color: Color(0xFFB87333)),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const CartScreen()),
              );
            },
          )
        ],
      ),
      body: catalogAsync.when(
        data: (products) {
          if (products.isEmpty) {
            return const Center(child: Text('No products available currently.'));
          }
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.65,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
            ),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              final basePriceUSD = (product['basePriceUSD'] as num?)?.toDouble() ?? 0.0;
              final iqdPrice = basePriceUSD * 1310;
              final productId = product['id'] as String? ?? '';
              final merchantId = product['merchantId'] as String? ?? '';
              final name = product['name'] as String? ?? 'Unknown Product';
              
              return Card(
                elevation: 4,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Color(0xFFFDE8D7), // Copper light tint
                          borderRadius: BorderRadius.vertical(top: Radius.circular(12)),
                        ),
                        child: const Icon(Icons.inventory, size: 50, color: Color(0xFFB87333)),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '\$${basePriceUSD.toStringAsFixed(2)}',
                            style: const TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${iqdPrice.toStringAsFixed(0)} IQD',
                            style: const TextStyle(
                              color: Color(0xFFB87333),
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFB87333),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            onPressed: () {
                              ref.read(cartProvider.notifier).addItem(
                                LocalCartItem(
                                  productId: productId,
                                  name: name,
                                  basePriceUSD: basePriceUSD,
                                  merchantId: merchantId,
                                  quantity: 1,
                                ),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('$name added to cart')),
                              );
                            },
                            child: const Text('Add to Cart'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator(color: Color(0xFFB87333))),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }
}
