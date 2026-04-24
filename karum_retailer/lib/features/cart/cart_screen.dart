import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/local_cart_item.dart';
import '../merchants/merchant_provider.dart';
import '../root/root_screen.dart';
import 'cart_provider.dart';
import 'multi_step_checkout_screen.dart';

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartState = ref.watch(cartProvider);
    final merchants = ref.watch(merchantsProvider).maybeWhen(
          data: (list) => list,
          orElse: () => <Merchant>[],
        );

    if (cartState.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFF4F6F8),
        appBar: AppBar(
          title: const Text('سلتك', style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          automaticallyImplyLeading: false,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.shopping_basket_outlined, size: 90, color: Colors.grey[300]),
              const SizedBox(height: 20),
              const Text('سلتك فارغة',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.grey)),
              const SizedBox(height: 8),
              const Text('تصفح المنتجات وأضف ما تريد',
                  style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => ref.read(rootNavProvider.notifier).state = 0,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB87333),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('ابدأ التسوق', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      );
    }

    final totalItems = cartState.values.expand((i) => i).fold(0, (s, i) => s + i.quantity);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: Text('سلتك ($totalItems منتجات)', style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: cartState.keys.length,
        itemBuilder: (ctx, index) {
          final merchantId = cartState.keys.elementAt(index);
          final items = cartState[merchantId]!;
          final subtotalIQD = items.fold(0.0, (s, i) => s + (i.priceIQD * i.quantity));
          final merchant = merchants.firstWhere(
            (m) => m.id == merchantId,
            orElse: () => Merchant(id: merchantId, businessName: 'تاجر'),
          );
          final minOrderIQD = merchant.minimumOrderValueIQD;
          final canCheckout = subtotalIQD >= minOrderIQD;
          final remaining = minOrderIQD - subtotalIQD;

          return _MerchantCartGroup(
            merchantId: merchantId,
            merchantName: merchant.businessName,
            merchantLogoUrl: merchant.logoUrl,
            items: items,
            subtotalIQD: subtotalIQD,
            minOrderIQD: minOrderIQD,
            canCheckout: canCheckout,
            remaining: remaining,
            ref: ref,
          );
        },
      ),
    );
  }
}

class _MerchantCartGroup extends StatelessWidget {
  final String merchantId;
  final String merchantName;
  final String merchantLogoUrl;
  final List<LocalCartItem> items;
  final double subtotalIQD;
  final double minOrderIQD;
  final bool canCheckout;
  final double remaining;
  final WidgetRef ref;

  const _MerchantCartGroup({
    required this.merchantId,
    required this.merchantName,
    required this.merchantLogoUrl,
    required this.items,
    required this.subtotalIQD,
    required this.minOrderIQD,
    required this.canCheckout,
    required this.remaining,
    required this.ref,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Merchant header ──────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: const Color(0xFFFDE8D7),
                  backgroundImage: merchantLogoUrl.isNotEmpty ? NetworkImage(merchantLogoUrl) : null,
                  child: merchantLogoUrl.isEmpty
                      ? const Icon(Icons.store, color: Color(0xFFB87333), size: 18)
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(merchantName,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFFB87333))),
                ),
                // Clear merchant
                GestureDetector(
                  onTap: () => ref.read(cartProvider.notifier).clearCartForMerchant(merchantId),
                  child: const Icon(Icons.delete_outline, color: Colors.grey, size: 20),
                ),
              ],
            ),
          ),

          const Divider(height: 1),

          // ── Items ────────────────────────────────────────────────────────
          ...items.map((item) => _CartItemRow(item: item, ref: ref)),

          const Divider(height: 1),

          // ── Min order bar ────────────────────────────────────────────────
          if (minOrderIQD > 0)
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: canCheckout ? Colors.green.shade50 : Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    canCheckout ? Icons.check_circle : Icons.info_outline,
                    color: canCheckout ? Colors.green : Colors.red,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      canCheckout
                          ? 'يمكنك إتمام الطلب ✓'
                          : 'تحتاج ${remaining.toStringAsFixed(0)} د.ع للوصول للحد الأدنى',
                      style: TextStyle(
                        color: canCheckout ? Colors.green.shade700 : Colors.red.shade700,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // ── Subtotal + Checkout ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('${subtotalIQD.toStringAsFixed(0)} د.ع',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFFB87333))),
                    const Text('إجمالي الطلب', style: TextStyle(color: Colors.grey)),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: canCheckout
                        ? () => Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => MultiStepCheckoutScreen(
                                merchantId: merchantId,
                                merchantName: merchantName,
                                items: items,
                              ),
                            ))
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFB87333),
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: Colors.grey.shade300,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: Text(
                      'إتمام الطلب مع $merchantName',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CartItemRow extends StatelessWidget {
  final LocalCartItem item;
  final WidgetRef ref;
  const _CartItemRow({required this.item, required this.ref});

  @override
  Widget build(BuildContext context) {
    final itemTotal = item.priceIQD * item.quantity;

    return Dismissible(
      key: Key('${item.merchantId}_${item.productId}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        color: Colors.red.shade50,
        child: const Icon(Icons.delete_outline, color: Colors.red),
      ),
      onDismissed: (_) => ref.read(cartProvider.notifier).removeItem(item.merchantId, item.productId),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            // Image
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: item.imageUrl.isNotEmpty
                  ? Image.network(item.imageUrl, width: 52, height: 52, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _imagePlaceholder)
                  : _imagePlaceholder,
            ),
            const SizedBox(width: 12),
            // Name + unit
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                  Text('${item.priceIQD.toStringAsFixed(0)} د.ع / ${item.unit}',
                      style: const TextStyle(color: Colors.grey, fontSize: 11)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Qty controls
            Row(
              children: [
                _qtyBtn(Icons.remove, () {
                  if (item.quantity <= 1) {
                    ref.read(cartProvider.notifier).removeItem(item.merchantId, item.productId);
                  } else {
                    ref.read(cartProvider.notifier).decrementItem(item.merchantId, item.productId);
                  }
                }),
                SizedBox(
                  width: 32,
                  child: Text('${item.quantity}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ),
                _qtyBtn(Icons.add, () => ref.read(cartProvider.notifier).addItem(LocalCartItem(
                  productId: item.productId,
                  name: item.name,
                  basePriceUSD: item.basePriceUSD,
                  merchantId: item.merchantId,
                  merchantName: item.merchantName,
                  imageUrl: item.imageUrl,
                  unit: item.unit,
                  quantity: 1,
                ))),
              ],
            ),
            const SizedBox(width: 8),
            // Subtotal
            Text('${itemTotal.toStringAsFixed(0)} د.ع',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Color(0xFFB87333))),
          ],
        ),
      ),
    );
  }

  Widget _qtyBtn(IconData icon, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 28, height: 28,
      decoration: BoxDecoration(
        color: const Color(0xFFF4F6F8),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 16, color: const Color(0xFFB87333)),
    ),
  );

  Widget get _imagePlaceholder => Container(
    width: 52, height: 52,
    decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
    child: const Icon(Icons.shopping_bag_outlined, color: Colors.grey, size: 24),
  );
}
