import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'product_model.dart';
import '../cart/cart_provider.dart';
import '../../core/models/local_cart_item.dart';
import '../../core/providers/exchange_rate_provider.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int quantity = 1;

  @override
  Widget build(BuildContext context) {
    final rateAsync = ref.watch(exchangeRateProvider);
    final rate = rateAsync.maybeWhen(data: (r) => r, orElse: () => 1320.0);

// Use new parsed API vars or fallbacks
    final baseIqd = widget.product.basePriceUSD * rate;
    final isOutOfStock = widget.product.stockQuantity == 0;
    final stockStatusText = isOutOfStock ? 'نفدت الكمية' : 'متوفر';
    final stockStatusColor = isOutOfStock ? Colors.red : Colors.green;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(color: Colors.black),
        actions: [
          IconButton(icon: const Icon(Icons.favorite_border, color: Colors.grey), onPressed: () {}),
        ],
      ),
      extendBodyBehindAppBar: true,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Hero Image
            Hero(
              tag: 'product_image_${widget.product.id}',
              child: Container(
                height: 350,
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F6F8),
                  image: DecorationImage(
                    image: NetworkImage(widget.product.imageUrl.isNotEmpty ? widget.product.imageUrl : 'https://via.placeholder.com/350'),
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),

            // Content
            Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Categories & Status
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: stockStatusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
                        child: Text(stockStatusText, style: TextStyle(color: stockStatusColor, fontWeight: FontWeight.bold, fontSize: 12, fontFamily: 'Cairo')),
                      ),
                      Text(widget.product.category, style: const TextStyle(color: Colors.grey, fontSize: 14)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  // Title
                  Text(widget.product.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, fontFamily: 'Cairo', height: 1.2)),
                  const SizedBox(height: 8),
                  
                  // Price
                  Text('${baseIqd.toInt()} د.ع', style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFFB87333))),
                  const SizedBox(height: 24),
                  
                  // Tiers Table
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: const Color(0xFFF9FAFB), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('أسعار الجملة', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, fontFamily: 'Cairo')),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('1 - 10 قطع', style: TextStyle(fontFamily: 'Cairo')),
                            Text('${baseIqd.toInt()} د.ع / قطعة', style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                        const Divider(height: 24),
                         Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('+10 قطع', style: TextStyle(fontFamily: 'Cairo')),
                            Text('${(baseIqd * 0.95).toInt()} د.ع / قطعة', style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 120), // Bottom padding for FAB
                ],
              ),
            )
          ],
        ),
      ),
      
      // Floating Bottom Bar
      bottomSheet: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
        ),
        child: Row(
          children: [
            // Qty Selector
            Container(
              decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade300), borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  IconButton(icon: const Icon(Icons.remove), onPressed: () => setState(() => quantity = quantity > 1 ? quantity - 1 : 1)),
                  Text('$quantity', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  IconButton(icon: const Icon(Icons.add), onPressed: () => setState(() => quantity++)),
                ],
              ),
            ),
            const SizedBox(width: 16),
            // Add to Cart Button
            Expanded(
              child: ElevatedButton(
                onPressed: isOutOfStock ? null : () {
                  ref.read(cartProvider.notifier).addItem(
                    LocalCartItem(
                      productId: widget.product.id,
                      name: widget.product.name,
                      basePriceUSD: widget.product.basePriceUSD,
                      merchantId: widget.product.merchantId,
                      quantity: quantity,
                    ),
                  );
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تمت الإضافة بنجاح'), backgroundColor: const Color(0xFFB87333)));
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB87333),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text('أضف للسلة (${(baseIqd * quantity).toInt()} د.ع)', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white, fontFamily: 'Cairo')),
              ),
            )
          ],
        ),
      ),
    );
  }
}
