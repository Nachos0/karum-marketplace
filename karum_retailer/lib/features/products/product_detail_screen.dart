import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'product_model.dart';
import '../cart/cart_provider.dart';
import '../../core/models/local_cart_item.dart';
import '../../core/services/api_service.dart';

class ProductDetailScreen extends ConsumerStatefulWidget {
  final Product product;

  const ProductDetailScreen({super.key, required this.product});

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  int _qty = 1;
  bool _isFavorite = false;
  bool _addedFeedback = false;

  Product get p => widget.product;

  double get _currentPrice => p.priceForQuantity(_qty);
  double get _subtotal => _currentPrice * _qty;

  int _activeTierIndex() {
    if (p.priceTiers.isEmpty) return -1;
    int active = 0;
    for (int i = 0; i < p.priceTiers.length; i++) {
      if (_qty >= p.priceTiers[i].minQuantity) active = i;
    }
    return active;
  }

  void _increment() => setState(() => _qty++);
  void _decrement() => setState(() { if (_qty > p.minOrderQuantity) _qty--; });

  Future<void> _toggleFavorite() async {
    HapticFeedback.lightImpact();
    final newState = !_isFavorite;
    setState(() => _isFavorite = newState);
    try {
      if (newState) {
        await ApiService.post('/favorites', {'productId': p.id});
      } else {
        await ApiService.delete('/favorites/${p.id}');
      }
    } catch (_) {
      setState(() => _isFavorite = !newState);
    }
  }

  void _addToCart() {
    if (p.stockQuantity == 0) return;
    HapticFeedback.mediumImpact();
    ref.read(cartProvider.notifier).addItem(LocalCartItem(
      productId: p.id,
      name: p.nameAr,
      basePriceUSD: _currentPrice,
      merchantId: p.merchantId,
      merchantName: p.merchantName,
      imageUrl: p.imageUrl,
      unit: p.unit,
      quantity: _qty,
    ));
    setState(() => _addedFeedback = true);
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) setState(() => _addedFeedback = false);
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('تم إضافة ${p.nameAr} للسلة'),
      backgroundColor: const Color(0xFFB87333),
      duration: const Duration(seconds: 1),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isOutOfStock = p.stockQuantity == 0;
    final activeTier = _activeTierIndex();

    return Scaffold(
      backgroundColor: Colors.white,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.85),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.arrow_back, color: Colors.black87),
          ),
        ),
        actions: [
          GestureDetector(
            onTap: _toggleFavorite,
            child: Container(
              margin: const EdgeInsets.all(8),
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.85),
                shape: BoxShape.circle,
              ),
              child: Icon(
                _isFavorite ? Icons.favorite : Icons.favorite_border,
                color: _isFavorite ? Colors.red : Colors.grey,
                size: 20,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ── Hero image ───────────────────────────────────────────
                  Container(
                    height: MediaQuery.of(context).size.height * 0.42,
                    color: const Color(0xFFF4F6F8),
                    child: p.imageUrl.isNotEmpty
                        ? Image.network(p.imageUrl, fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported, size: 80, color: Colors.grey))
                        : const Icon(Icons.shopping_bag_outlined, size: 80, color: Colors.grey),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Name ─────────────────────────────────────────────
                        Text(p.nameAr,
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, height: 1.3)),

                        const SizedBox(height: 8),

                        // ── Merchant ──────────────────────────────────────────
                        if (p.merchantName.isNotEmpty)
                          Row(
                            children: [
                              const Icon(Icons.store, size: 14, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(p.merchantName, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                            ],
                          ),

                        const SizedBox(height: 16),

                        // ── Price display ─────────────────────────────────────
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: Text(
                            '${_currentPrice.toStringAsFixed(0)} د.ع / ${p.unit}',
                            key: ValueKey(_currentPrice),
                            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: Color(0xFFB87333)),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // ── Tier pricing table ────────────────────────────────
                        if (p.priceTiers.isNotEmpty) ...[
                          Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade200),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              children: [
                                // Header
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade50,
                                    borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                                  ),
                                  child: const Row(
                                    children: [
                                      Expanded(child: Text('التوفير', textAlign: TextAlign.center,
                                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey))),
                                      Expanded(child: Text('السعر', textAlign: TextAlign.center,
                                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey))),
                                      Expanded(child: Text('الكمية', textAlign: TextAlign.center,
                                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey))),
                                    ],
                                  ),
                                ),
                                ...List.generate(p.priceTiers.length, (i) {
                                  final tier = p.priceTiers[i];
                                  final nextMin = i + 1 < p.priceTiers.length
                                      ? p.priceTiers[i + 1].minQuantity - 1
                                      : null;
                                  final rangeLabel = nextMin != null
                                      ? '${tier.minQuantity}–$nextMin'
                                      : '${tier.minQuantity}+';
                                  final saving = p.basePriceIQD > 0
                                      ? ((p.basePriceIQD - tier.priceIQD) / p.basePriceIQD * 100).round()
                                      : 0;
                                  final isActive = i == activeTier;

                                  return AnimatedContainer(
                                    duration: const Duration(milliseconds: 200),
                                    decoration: BoxDecoration(
                                      color: isActive ? const Color(0xFFB87333).withOpacity(0.08) : Colors.transparent,
                                      border: Border(
                                        top: BorderSide(color: Colors.grey.shade200),
                                        right: isActive ? const BorderSide(color: Color(0xFFB87333), width: 3) : BorderSide.none,
                                      ),
                                    ),
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            saving > 0 ? '$saving%' : '—',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              color: saving > 0 ? Colors.green : Colors.grey,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            '${tier.priceIQD.toStringAsFixed(0)} د.ع',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                                              color: isActive ? const Color(0xFFB87333) : Colors.black87,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(rangeLabel,
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                                                fontSize: 13,
                                              )),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // ── Stock status ──────────────────────────────────────
                        _StockBadge(stockQuantity: p.stockQuantity),

                        const SizedBox(height: 16),

                        // ── Quantity selector ─────────────────────────────────
                        Row(
                          children: [
                            const Text('الكمية', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            const Spacer(),
                            Container(
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  _qtyBtn(Icons.remove, _qty > p.minOrderQuantity ? _decrement : null),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 16),
                                    child: Text('$_qty',
                                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                                  ),
                                  _qtyBtn(Icons.add, isOutOfStock ? null : _increment),
                                ],
                              ),
                            ),
                          ],
                        ),

                        // ── Tier savings hint ─────────────────────────────────
                        if (p.priceTiers.length > 1 && activeTier < p.priceTiers.length - 1) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: Colors.green.shade50,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'أضف ${p.priceTiers[activeTier + 1].minQuantity - _qty} أكثر وتوفر!',
                              style: TextStyle(color: Colors.green.shade700, fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ),
                        ],

                        if (p.description.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          const Text('الوصف', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          const SizedBox(height: 6),
                          Text(p.description, style: const TextStyle(color: Colors.grey, height: 1.6)),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Bottom bar ───────────────────────────────────────────────────
          Container(
            padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).padding.bottom + 16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 12, offset: const Offset(0, -4))],
            ),
            child: Row(
              children: [
                // Subtotal
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('الإجمالي', style: TextStyle(color: Colors.grey, fontSize: 12)),
                    Text('${_subtotal.toStringAsFixed(0)} د.ع',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Color(0xFFB87333))),
                  ],
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: ElevatedButton(
                      key: ValueKey(_addedFeedback),
                      onPressed: isOutOfStock ? null : _addToCart,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _addedFeedback ? Colors.green : const Color(0xFFB87333),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                      child: Text(
                        isOutOfStock
                            ? 'نفذت الكمية'
                            : (_addedFeedback ? '✓ أضيف للسلة' : 'أضف للسلة'),
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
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

  Widget _qtyBtn(IconData icon, VoidCallback? onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(10),
      child: Icon(icon, size: 20, color: onTap == null ? Colors.grey.shade300 : const Color(0xFFB87333)),
    ),
  );
}

class _StockBadge extends StatelessWidget {
  final int stockQuantity;
  const _StockBadge({required this.stockQuantity});

  @override
  Widget build(BuildContext context) {
    final (label, color) = _info();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
    );
  }

  (String, Color) _info() {
    if (stockQuantity == 0) return ('نفذت الكمية', Colors.red);
    if (stockQuantity < 5) return ('آخر $stockQuantity قطع', Colors.orange);
    if (stockQuantity <= 20) return ('كمية محدودة ($stockQuantity متبقي)', Colors.amber.shade700);
    return ('متوفر', Colors.green);
  }
}
