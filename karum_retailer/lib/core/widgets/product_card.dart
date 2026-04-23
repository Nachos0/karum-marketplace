import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/local_cart_item.dart';
import '../../features/cart/cart_provider.dart';
import '../../features/products/product_model.dart';
import '../../features/products/product_detail_screen.dart';

class ProductCard extends ConsumerWidget {
  final Product product;

  const ProductCard({super.key, required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOutOfStock = product.stockQuantity == 0;
    final isLowStock = product.stockQuantity > 0 && product.stockQuantity <= 20;
    final isVeryLow = product.stockQuantity > 0 && product.stockQuantity < 5;

    return GestureDetector(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ProductDetailScreen(product: product)),
      ),
      child: Container(
        width: 160,
        margin: const EdgeInsets.only(left: 12, bottom: 4, top: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 2)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Product image
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              child: ColorFiltered(
                colorFilter: isOutOfStock
                    ? const ColorFilter.matrix([
                        0.2126, 0.7152, 0.0722, 0, 0,
                        0.2126, 0.7152, 0.0722, 0, 0,
                        0.2126, 0.7152, 0.0722, 0, 0,
                        0, 0, 0, 1, 0,
                      ])
                    : const ColorFilter.mode(Colors.transparent, BlendMode.multiply),
                child: product.imageUrl.isNotEmpty
                    ? Image.network(
                        product.imageUrl,
                        height: 110,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          height: 110,
                          color: Colors.grey[100],
                          child: const Icon(Icons.image_not_supported, color: Colors.grey, size: 36),
                        ),
                      )
                    : Container(
                        height: 110,
                        color: Colors.grey[100],
                        child: const Icon(Icons.shopping_bag_outlined, color: Colors.grey, size: 36),
                      ),
              ),
            ),

            // Content
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.nameAr,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isOutOfStock ? Colors.grey : Colors.black87,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${product.basePriceIQD.toStringAsFixed(0)} د.ع / ${product.unit}',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: isOutOfStock ? Colors.grey : const Color(0xFFB87333),
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Stock status
                  if (isOutOfStock)
                    _stockBadge('نفذت الكمية', Colors.red)
                  else if (isVeryLow)
                    _stockBadge('آخر ${product.stockQuantity} قطع', Colors.orange)
                  else if (isLowStock)
                    _stockBadge('كمية محدودة', Colors.amber)
                  else
                    _stockBadge('متوفر', Colors.green),

                  if (!isOutOfStock) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      height: 30,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          ref.read(cartProvider.notifier).addItem(LocalCartItem(
                            productId: product.id,
                            name: product.nameAr,
                            basePriceUSD: product.basePriceIQD,
                            merchantId: product.merchantId,
                            merchantName: product.merchantName,
                            imageUrl: product.imageUrl,
                            unit: product.unit,
                            quantity: product.minOrderQuantity,
                          ));
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                            content: Text('تم إضافة ${product.nameAr}'),
                            backgroundColor: const Color(0xFFB87333),
                            duration: const Duration(seconds: 1),
                          ));
                        },
                        icon: const Icon(Icons.add, size: 14),
                        label: const Text('أضف', style: TextStyle(fontSize: 12)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFB87333),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stockBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}
