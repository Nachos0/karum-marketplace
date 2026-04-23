import 'package:flutter/material.dart';
import '../../core/models/local_cart_item.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/cart/cart_provider.dart';
import '../../features/products/product_model.dart';
import '../../features/products/product_detail_screen.dart';
import '../providers/exchange_rate_provider.dart';

class ProductCard extends ConsumerWidget {
  final Product product;

  const ProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rateAsync = ref.watch(exchangeRateProvider);
    final rate = rateAsync.maybeWhen(data: (r) => r, orElse: () => 1320.0);

    final iqdPrice = product.basePriceUSD * rate;
    final isOutOfStock = product.stockQuantity == 0;
    final isLowStock = product.stockQuantity > 0 && product.stockQuantity <= 10;

    return Container(
      width: 150,
      margin: const EdgeInsets.only(left: 16, bottom: 8, top: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Product Image
              Expanded(
                child: Hero(
                  tag: 'product_image_${product.id}',
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: ColorFiltered(
                      colorFilter: isOutOfStock
                          ? const ColorFilter.matrix([
                              0.2126, 0.7152, 0.0722, 0, 0,
                              0.2126, 0.7152, 0.0722, 0, 0,
                              0.2126, 0.7152, 0.0722, 0, 0,
                              0,      0,      0,      1, 0,
                            ])
                          : const ColorFilter.mode(
                              Colors.transparent, BlendMode.multiply),
                      child: Image.network(
                        product.imageUrl.isNotEmpty
                            ? product.imageUrl
                            : 'https://via.placeholder.com/300x400/FFFFFF/CCCCCC?text=Product',
                        fit: BoxFit.contain,
                        errorBuilder: (c, e, s) =>
                            const Icon(Icons.fastfood, color: Colors.grey, size: 40),
                      ),
                    ),
                  ),
                ),
              ),
              // Text Content
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // IQD Price (live rate)
                    Text(
                      '${iqdPrice.toStringAsFixed(0)} د.ع',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: isOutOfStock ? Colors.grey : const Color(0xFF1A1A2E),
                      ),
                      textDirection: TextDirection.rtl,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.name,
                      style: TextStyle(
                          fontSize: 12,
                          height: 1.2,
                          color: isOutOfStock ? Colors.grey : Colors.black87),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                    ),
                    const SizedBox(height: 6),
                    // Stock indicator
                    if (isOutOfStock)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text('نفد المخزون',
                            style: TextStyle(
                                color: Colors.red,
                                fontSize: 11,
                                fontWeight: FontWeight.bold)),
                      )
                    else if (isLowStock)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text('متبقي ${product.stockQuantity} فقط',
                            style: const TextStyle(
                                color: Colors.orange,
                                fontSize: 11,
                                fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
              ),
            ],
          ),
          // Click handler over the whole card
          Positioned.fill(
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ProductDetailScreen(product: product),
                    ),
                  );
                },
              ),
            ),
          ),

          // Add to cart button (hidden when out of stock)
          if (!isOutOfStock)
            Positioned(
              top: 10,
              left: 10,
              child: GestureDetector(
                onTap: () {
                  ref.read(cartProvider.notifier).addItem(
                        LocalCartItem(
                          productId: product.id,
                          name: product.name,
                          basePriceUSD: product.basePriceUSD,
                          merchantId: product.merchantId,
                          quantity: 1,
                        ),
                      );
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('تم إضافة ${product.name} إلى السلة'),
                      duration: const Duration(seconds: 1),
                      backgroundColor: const Color(0xFFB87333),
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
                  child: const Icon(Icons.add,
                      color: Color(0xFFB87333), size: 20),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
