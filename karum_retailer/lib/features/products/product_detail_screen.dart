import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../constants/app_strings.dart';
import '../../theme/app_colors.dart';
import '../cart/cart_provider.dart';
import '../../core/models/local_cart_item.dart';
import '../../core/services/api_service.dart';
import 'product_model.dart';

// ─── Helpers ─────────────────────────────────────────────────────────────────

String _fmt(double v) => v
    .toStringAsFixed(0)
    .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');

// ─── Screen ───────────────────────────────────────────────────────────────────

class ProductDetailScreen extends ConsumerStatefulWidget {
  final Product product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  ConsumerState<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen>
    with TickerProviderStateMixin {
  late int _qty;
  bool _isFavorite = false;
  bool _addedFeedback = false;

  // tier-crossing toast
  bool _showSavingToast = false;
  double _savedAmount = 0;
  Timer? _toastTimer;

  // price slide animation
  late AnimationController _priceCtrl;
  late Animation<Offset> _priceSlide;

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

  @override
  void initState() {
    super.initState();
    _qty = p.minOrderQuantity > 0 ? p.minOrderQuantity : 1;

    _priceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _priceSlide = Tween<Offset>(
      begin: const Offset(0, -0.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _priceCtrl, curve: Curves.easeOut));
    _priceCtrl.value = 1.0;
  }

  @override
  void dispose() {
    _priceCtrl.dispose();
    _toastTimer?.cancel();
    super.dispose();
  }

  void _changeQty(int delta) {
    final prevTier = _activeTierIndex();
    final prevPrice = _currentPrice;

    setState(() {
      final next = _qty + delta;
      if (next < (p.minOrderQuantity > 0 ? p.minOrderQuantity : 1)) return;
      _qty = next;
    });

    // animate price slide
    _priceCtrl.forward(from: 0);

    // tier-crossing toast
    final newTier = _activeTierIndex();
    if (newTier > prevTier && newTier >= 0) {
      final saved = (prevPrice - _currentPrice) * _qty;
      if (saved > 0) {
        _savedAmount = saved;
        _showSavingToast = true;
        setState(() {});
        _toastTimer?.cancel();
        _toastTimer = Timer(const Duration(milliseconds: 2200), () {
          if (mounted) setState(() => _showSavingToast = false);
        });
      }
    }
  }

  Future<void> _toggleFavorite() async {
    HapticFeedback.lightImpact();
    final next = !_isFavorite;
    setState(() => _isFavorite = next);
    try {
      if (next) {
        await ApiService.post('/favorites', {'productId': p.id});
      } else {
        await ApiService.delete('/favorites/${p.id}');
      }
    } catch (_) {
      if (mounted) setState(() => _isFavorite = !next);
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
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    final heroH = screenH * 0.50;
    final isOutOfStock = p.stockQuantity == 0;
    final activeTier = _activeTierIndex();

    return Scaffold(
      backgroundColor: AppColors.warmWhite,
      body: Stack(
        children: [
          // ── Scrollable body ────────────────────────────────────────────────
          CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Stack(
                  children: [
                    // ── Hero image ───────────────────────────────────────────
                    _HeroImage(imageUrl: p.imageUrl, height: heroH),

                    // ── Floating card ────────────────────────────────────────
                    Padding(
                      padding: EdgeInsets.only(top: heroH - 24),
                      child: _InfoCard(
                        product: p,
                        qty: _qty,
                        currentPrice: _currentPrice,
                        subtotal: _subtotal,
                        activeTierIndex: activeTier,
                        priceSlide: _priceSlide,
                        isFavorite: _isFavorite,
                        onFavorite: _toggleFavorite,
                        onIncrement: isOutOfStock ? null : () => _changeQty(1),
                        onDecrement: _qty > (p.minOrderQuantity > 0 ? p.minOrderQuantity : 1)
                            ? () => _changeQty(-1)
                            : null,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // ── Frosted back button (top-right in RTL = physical left) ─────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // heart (top-left in RTL = physical right)
                  _GlassButton(
                    onTap: _toggleFavorite,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      child: Icon(
                        _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                        key: ValueKey(_isFavorite),
                        color: _isFavorite ? AppColors.copper : AppColors.inkMuted,
                        size: 22,
                      ),
                    ),
                  ),
                  // back (top-right in RTL = physical left)
                  _GlassButton(
                    onTap: () => Navigator.of(context).pop(),
                    child: const Icon(Icons.arrow_forward_ios_rounded,
                        color: AppColors.ink, size: 20),
                  ),
                ],
              ),
            ),
          ),

          // ── Tier-crossing savings toast ────────────────────────────────────
          Positioned(
            bottom: 90 + MediaQuery.of(context).padding.bottom,
            left: 0,
            right: 0,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 320),
              curve: Curves.easeOut,
              offset: _showSavingToast ? Offset.zero : const Offset(0, 1),
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 280),
                opacity: _showSavingToast ? 1.0 : 0.0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      borderRadius: BorderRadius.circular(50),
                      boxShadow: const [
                        BoxShadow(color: AppColors.shadowMid, blurRadius: 12, offset: Offset(0, 4)),
                      ],
                    ),
                    child: Text(
                      'وفرت ${_fmt(_savedAmount)} د.ع 🎉',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // ── Bottom bar ────────────────────────────────────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _BottomBar(
              subtotal: _subtotal,
              addedFeedback: _addedFeedback,
              isOutOfStock: isOutOfStock,
              onAddToCart: _addToCart,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Hero image ──────────────────────────────────────────────────────────────

class _HeroImage extends StatelessWidget {
  final String imageUrl;
  final double height;
  const _HeroImage({required this.imageUrl, required this.height});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: imageUrl.isNotEmpty
          ? Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (ctx, e, st) => Container(
                color: AppColors.bgGrey,
                child: const Icon(Icons.image_not_supported_outlined,
                    size: 72, color: AppColors.inkLight),
              ),
            )
          : Container(
              color: AppColors.bgGrey,
              child: const Icon(Icons.shopping_bag_outlined,
                  size: 72, color: AppColors.inkLight),
            ),
    );
  }
}

// ─── Frosted glass button ─────────────────────────────────────────────────────

class _GlassButton extends StatelessWidget {
  final VoidCallback onTap;
  final Widget child;
  const _GlassButton({required this.onTap, required this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Color.fromRGBO(255, 255, 255, 0.72),
              shape: BoxShape.circle,
              border: Border.all(color: Color.fromRGBO(255, 255, 255, 0.4)),
            ),
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

// ─── Floating info card ───────────────────────────────────────────────────────

class _InfoCard extends StatelessWidget {
  final Product product;
  final int qty;
  final double currentPrice;
  final double subtotal;
  final int activeTierIndex;
  final Animation<Offset> priceSlide;
  final bool isFavorite;
  final VoidCallback onFavorite;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  const _InfoCard({
    required this.product,
    required this.qty,
    required this.currentPrice,
    required this.subtotal,
    required this.activeTierIndex,
    required this.priceSlide,
    required this.isFavorite,
    required this.onFavorite,
    required this.onIncrement,
    required this.onDecrement,
  });

  Product get p => product;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.warmWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(20, 24, 20, 100 + MediaQuery.of(context).padding.bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Name ──────────────────────────────────────────────────────────
          Text(p.nameAr,
              style: tt.headlineMedium?.copyWith(height: 1.3)),

          const SizedBox(height: 8),

          // ── Merchant row ──────────────────────────────────────────────────
          if (p.merchantName.isNotEmpty)
            Row(
              children: [
                if (p.merchantLogoUrl.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: CircleAvatar(
                      radius: 14,
                      backgroundImage: NetworkImage(p.merchantLogoUrl),
                      backgroundColor: AppColors.bgGrey,
                    ),
                  ),
                Icon(Icons.storefront_outlined,
                    size: 15, color: AppColors.inkMuted),
                const SizedBox(width: 4),
                Text(p.merchantName,
                    style: tt.bodySmall),
              ],
            ),

          const SizedBox(height: 20),

          // ── Live price (animated slide) ────────────────────────────────────
          SlideTransition(
            position: priceSlide,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                '${_fmt(currentPrice)} د.ع / ${p.unit}',
                key: ValueKey(currentPrice),
                style: tt.displaySmall?.copyWith(
                  color: AppColors.copper,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),

          const SizedBox(height: 20),

          // ── Price tier table ───────────────────────────────────────────────
          if (p.priceTiers.isNotEmpty)
            _TierTable(
              product: p,
              qty: qty,
              activeTierIndex: activeTierIndex,
            ),

          if (p.priceTiers.isNotEmpty) const SizedBox(height: 20),

          // ── Stock badge ───────────────────────────────────────────────────
          _StockBadge(stockQuantity: p.stockQuantity),

          const SizedBox(height: 20),

          // ── Quantity stepper ──────────────────────────────────────────────
          _QuantityStepper(
            qty: qty,
            onIncrement: onIncrement,
            onDecrement: onDecrement,
          ),

          // ── "Add more for discount" hint ───────────────────────────────────
          if (p.priceTiers.length > 1 &&
              activeTierIndex < p.priceTiers.length - 1) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.successTint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'أضف ${p.priceTiers[activeTierIndex + 1].minQuantity - qty} أكثر وتوفر!',
                style: tt.labelMedium?.copyWith(color: AppColors.success),
              ),
            ),
          ],

          // ── Description ───────────────────────────────────────────────────
          if (p.description.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text('الوصف', style: tt.titleSmall),
            const SizedBox(height: 8),
            Text(p.description,
                style: tt.bodyMedium?.copyWith(color: AppColors.inkMuted)),
          ],
        ],
      ),
    );
  }
}

// ─── Tier table ───────────────────────────────────────────────────────────────

class _TierTable extends StatelessWidget {
  final Product product;
  final int qty;
  final int activeTierIndex;

  const _TierTable({
    required this.product,
    required this.qty,
    required this.activeTierIndex,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final p = product;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: AppColors.shadowLight, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Header row
          Container(
            color: AppColors.bgGrey,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text('الكمية',
                      textAlign: TextAlign.center,
                      style: tt.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
                ),
                Expanded(
                  child: Text('السعر',
                      textAlign: TextAlign.center,
                      style: tt.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
                ),
                Expanded(
                  child: Text('التوفير',
                      textAlign: TextAlign.center,
                      style: tt.labelSmall?.copyWith(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),

          // Tier rows
          ...List.generate(p.priceTiers.length, (i) {
            final tier = p.priceTiers[i];
            final nextMin = i + 1 < p.priceTiers.length
                ? p.priceTiers[i + 1].minQuantity - 1
                : null;
            final rangeLabel =
                nextMin != null ? '${tier.minQuantity}–$nextMin' : '${tier.minQuantity}+';
            final saving = p.basePriceIQD > 0 && tier.priceIQD < p.basePriceIQD
                ? ((p.basePriceIQD - tier.priceIQD) / p.basePriceIQD * 100).round()
                : 0;
            final isActive = i == activeTierIndex;
            final isBest = i == p.priceTiers.length - 1;

            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              decoration: BoxDecoration(
                color: isActive ? AppColors.copper : Colors.transparent,
                border: Border(
                  top: BorderSide(color: AppColors.bgGrey),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  // Quantity range
                  Expanded(
                    child: Text(rangeLabel,
                        textAlign: TextAlign.center,
                        style: tt.labelMedium?.copyWith(
                          color: isActive ? Colors.white : AppColors.ink,
                          fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                        )),
                  ),
                  // Price
                  Expanded(
                    child: Text('${_fmt(tier.priceIQD)} د.ع',
                        textAlign: TextAlign.center,
                        style: tt.labelMedium?.copyWith(
                          color: isActive ? Colors.white : AppColors.ink,
                          fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                        )),
                  ),
                  // Savings
                  Expanded(
                    child: Center(
                      child: isBest
                          ? Container(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: isActive
                                    ? Color.fromRGBO(255, 255, 255, 0.25)
                                    : AppColors.successTint,
                                borderRadius: BorderRadius.circular(50),
                              ),
                              child: Text('أفضل سعر',
                                  style: tt.labelSmall?.copyWith(
                                    color:
                                        isActive ? Colors.white : AppColors.success,
                                    fontWeight: FontWeight.w700,
                                  )),
                            )
                          : Text(
                              saving > 0 ? '$saving%' : '—',
                              textAlign: TextAlign.center,
                              style: tt.labelMedium?.copyWith(
                                color: isActive
                                    ? Colors.white
                                    : saving > 0
                                        ? AppColors.success
                                        : AppColors.inkLight,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

// ─── Stock badge ──────────────────────────────────────────────────────────────

class _StockBadge extends StatelessWidget {
  final int stockQuantity;
  const _StockBadge({required this.stockQuantity});

  (String, Color, Color) _info() {
    if (stockQuantity == 0) return (AppStrings.outOfStock, AppColors.danger, AppColors.dangerTint);
    if (stockQuantity < 5) return ('آخر $stockQuantity قطع', AppColors.danger, AppColors.dangerTint);
    if (stockQuantity <= 20) return ('${AppStrings.lowStock} ($stockQuantity متبقي)', AppColors.warning, AppColors.warningTint);
    return (AppStrings.inStock, AppColors.success, AppColors.successTint);
  }

  @override
  Widget build(BuildContext context) {
    final (label, fg, bg) = _info();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(50)),
      child: Text(label,
          style: TextStyle(
              color: fg, fontWeight: FontWeight.w700, fontSize: 13)),
    );
  }
}

// ─── Quantity stepper ─────────────────────────────────────────────────────────

class _QuantityStepper extends StatelessWidget {
  final int qty;
  final VoidCallback? onIncrement;
  final VoidCallback? onDecrement;

  const _QuantityStepper({
    required this.qty,
    required this.onIncrement,
    required this.onDecrement,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Row(
      children: [
        Text('الكمية', style: tt.titleSmall),
        const Spacer(),
        Container(
          decoration: BoxDecoration(
            color: AppColors.cardWhite,
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(color: AppColors.shadowLight, blurRadius: 8, offset: Offset(0, 2)),
            ],
          ),
          child: Row(
            children: [
              _StepBtn(icon: Icons.remove_rounded, onTap: onDecrement),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
                  child: Text('$qty',
                      key: ValueKey(qty),
                      style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                ),
              ),
              _StepBtn(icon: Icons.add_rounded, onTap: onIncrement),
            ],
          ),
        ),
      ],
    );
  }
}

class _StepBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  const _StepBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: enabled ? AppColors.copper : AppColors.bgGrey,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon,
            size: 22,
            color: enabled ? Colors.white : AppColors.inkLight),
      ),
    );
  }
}

// ─── Bottom bar ───────────────────────────────────────────────────────────────

class _BottomBar extends StatelessWidget {
  final double subtotal;
  final bool addedFeedback;
  final bool isOutOfStock;
  final VoidCallback onAddToCart;

  const _BottomBar({
    required this.subtotal,
    required this.addedFeedback,
    required this.isOutOfStock,
    required this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomPad + 14),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        boxShadow: const [
          BoxShadow(
              color: AppColors.shadowMid, blurRadius: 16, offset: Offset(0, -4)),
        ],
      ),
      child: Row(
        children: [
          // Subtotal
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(AppStrings.totalLabel,
                  style: tt.bodySmall),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text(
                  '${_fmt(subtotal)} د.ع',
                  key: ValueKey(subtotal),
                  style: tt.titleLarge?.copyWith(
                    color: AppColors.copper,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          // CTA
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: ElevatedButton(
                key: ValueKey(addedFeedback ? 'added' : isOutOfStock ? 'oos' : 'idle'),
                onPressed: isOutOfStock ? null : onAddToCart,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      addedFeedback ? AppColors.success : AppColors.copper,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.bgGrey,
                  disabledForegroundColor: AppColors.inkMuted,
                  minimumSize: const Size(0, 56),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                child: Text(
                  isOutOfStock
                      ? AppStrings.outOfStock
                      : addedFeedback
                          ? '✓ ${AppStrings.addedToCart}'
                          : AppStrings.addToCart,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
