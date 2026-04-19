import 'package:flutter/material.dart';
import '../../core/models/local_cart_item.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/cart/cart_provider.dart';
import '../../features/products/product_model.dart';

class ProductCard extends ConsumerWidget {
  final Product product;

  const ProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final basePriceUSD = product.basePriceUSD;
    final iqdPrice = basePriceUSD * 1310;
    final productId = product.id;
    final merchantId = product.merchantId;
    final name = product.name;
    final imageUrl = product.imageUrl;

    return Container(
      width: 150,
      margin: const EdgeInsets.only(left: 16, bottom: 8, top: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Product Image
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Image.network(
                    imageUrl.isNotEmpty ? imageUrl : 'https://via.placeholder.com/300x400/FFFFFF/CCCCCC?text=Snack',
                    fit: BoxFit.contain,
                    errorBuilder: (c, e, s) => const Icon(Icons.fastfood, color: Colors.grey, size: 40),
                  ),
                ),
              ),
              // Text Content
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${iqdPrice.toStringAsFixed(0)} د.ع.',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      textDirection: TextDirection.rtl,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      name,
                      style: const TextStyle(fontSize: 13, height: 1.2),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      '65 غم',
                      style: TextStyle(color: Colors.grey, fontSize: 12),
                      textAlign: TextAlign.right,
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ],
          ),
          // Floating Add Button
          Positioned(
            top: 12,
            left: 12,
            child: GestureDetector(
              onTap: () {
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
                  SnackBar(
                    content: Text('تم إضافة $name إلى السلة'),
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.1),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.add,
                  color: Color(0xFFB87333),
                  size: 20,
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}
