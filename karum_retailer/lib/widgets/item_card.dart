import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/models.dart';
import '../providers/cart_provider.dart';
import '../theme.dart';
import 'qty_stepper.dart';
import 'pressable.dart';

enum ItemCardVariant { grid, list }

class ItemCard extends ConsumerWidget {
  final Product product;
  final ItemCardVariant variant;
  final bool merchantTag;
  final Merchant? merchant;

  const ItemCard({
    super.key,
    required this.product,
    this.variant = ItemCardVariant.grid,
    this.merchantTag = false,
    this.merchant,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qty = ref.watch(cartProvider.select((s) => s.getQty(product.id)));

    if (variant == ItemCardVariant.list) {
      return _ListCard(
        product: product,
        qty: qty,
        merchant: merchant,
        merchantTag: merchantTag,
      );
    }
    return _GridCard(product: product, qty: qty, merchant: merchant);
  }
}

// ─── Grid card ───────────────────────────────────────────────────────────────

class _GridCard extends ConsumerStatefulWidget {
  final Product product;
  final int qty;
  final Merchant? merchant;
  const _GridCard({required this.product, required this.qty, this.merchant});
  @override
  ConsumerState<_GridCard> createState() => _GridCardState();
}

class _GridCardState extends ConsumerState<_GridCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _addCtrl;

  @override
  void initState() {
    super.initState();
    _addCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
  }

  @override
  void dispose() {
    _addCtrl.dispose();
    super.dispose();
  }

  void _onAdd() {
    final m = widget.merchant ?? _minimalMerchant(widget.product);
    ref.read(cartProvider.notifier).addProduct(widget.product, m);
    _addCtrl.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final qty = widget.qty;

    return Pressable(
      onTap: () => context.push('/product/${p.id}'),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppTheme.line),
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.max,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 118,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Center(
                      child: Text(
                        p.emoji,
                        style: const TextStyle(fontSize: 62),
                      ),
                    ),
                  ),
                  Positioned(
                    top: AppTheme.spaceSm,
                    left: AppTheme.spaceSm,
                    child: qty > 0
                        ? Transform.scale(
                            scale: 0.80,
                            alignment: Alignment.topLeft,
                            child: QtyStepper(
                              qty: qty,
                              onChange: (v) => ref
                                  .read(cartProvider.notifier)
                                  .setQty(p.id, v),
                            ),
                          )
                        : AnimatedBuilder(
                            animation: _addCtrl,
                            builder: (_, __) {
                              final bounce =
                                  1.0 +
                                  0.22 *
                                      (0.5 - (_addCtrl.value - 0.5).abs()) *
                                      2;
                              return GestureDetector(
                                onTap: _onAdd,
                                child: Transform.scale(
                                  scale: bounce.clamp(1.0, 1.22),
                                  child: Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.14,
                                          ),
                                          blurRadius: 6,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: const Icon(
                                      Icons.add,
                                      color: AppTheme.ink,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppTheme.spaceSm,
                  AppTheme.spaceSm,
                  AppTheme.spaceSm,
                  AppTheme.spaceSm,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.max,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: Text(
                            fmtIQD(p.price),
                            style: AppTheme.mono(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 3),
                        Text(
                          'د.ع',
                          style: AppTheme.cairo(
                            fontSize: 9,
                            color: AppTheme.ink3,
                          ),
                        ),
                        if (p.was != null) ...[
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              fmtIQD(p.was!),
                              overflow: TextOverflow.ellipsis,
                              style:
                                  AppTheme.mono(
                                    fontSize: 9.5,
                                    color: AppTheme.ink4,
                                  ).copyWith(
                                    decoration: TextDecoration.lineThrough,
                                  ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (p.discount != null) ...[
                      const SizedBox(height: 1),
                      Text(
                        'خصم ${arnFormat(p.discount!)}٪',
                        style: AppTheme.cairo(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.green,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Expanded(
                      child: Text(
                        p.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.cairo(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.ink,
                          height: 1.25,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      p.unit,
                      style: AppTheme.cairo(fontSize: 10, color: AppTheme.ink3),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── List card ────────────────────────────────────────────────────────────────

class _ListCard extends ConsumerWidget {
  final Product product;
  final int qty;
  final Merchant? merchant;
  final bool merchantTag;

  const _ListCard({
    required this.product,
    required this.qty,
    this.merchant,
    this.merchantTag = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mc = merchant?.color ?? AppTheme.brand;
    final p = product;

    return Pressable(
      onTap: () => context.push('/product/${p.id}'),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          border: Border.all(color: AppTheme.line),
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [mc.withValues(alpha: 0.1), Colors.white],
                ),
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: Center(
                child: Text(p.emoji, style: const TextStyle(fontSize: 30)),
              ),
            ),
            const SizedBox(width: AppTheme.spaceSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.cairo(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.ink,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text(
                        p.unit,
                        style: AppTheme.cairo(
                          fontSize: 10.5,
                          color: AppTheme.ink3,
                        ),
                      ),
                      if (merchantTag && merchant != null) ...[
                        Container(
                          width: 2,
                          height: 2,
                          margin: const EdgeInsets.symmetric(horizontal: 5),
                          decoration: const BoxDecoration(
                            color: AppTheme.ink4,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Text(
                          merchant!.short,
                          style: AppTheme.cairo(
                            fontSize: 10.5,
                            color: AppTheme.ink3,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        fmtIQD(p.price),
                        style: AppTheme.mono(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        'د.ع',
                        style: AppTheme.cairo(
                          fontSize: 10,
                          color: AppTheme.ink3,
                        ),
                      ),
                      if (p.was != null) ...[
                        const SizedBox(width: 6),
                        Text(
                          fmtIQD(p.was!),
                          style: AppTheme.mono(
                            fontSize: 10.5,
                            color: AppTheme.ink4,
                          ).copyWith(decoration: TextDecoration.lineThrough),
                        ),
                      ],
                      if (p.discount != null) ...[
                        const SizedBox(width: 6),
                        Text(
                          'خصم ${arnFormat(p.discount!)}٪',
                          style: AppTheme.cairo(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.green,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            qty > 0
                ? QtyStepper(
                    qty: qty,
                    onChange: (v) =>
                        ref.read(cartProvider.notifier).setQty(p.id, v),
                  )
                : GestureDetector(
                    onTap: () {
                      final m = merchant ?? _minimalMerchant(p);
                      ref.read(cartProvider.notifier).addProduct(p, m);
                    },
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                        color: AppTheme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.add,
                        color: Colors.white,
                        size: 15,
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

// Builds a minimal Merchant when we only have product data (no full merchant object).
Merchant _minimalMerchant(Product p) => Merchant(
  id: p.merchant,
  name: p.brand,
  short: p.brand,
  initial: p.brand.isNotEmpty ? p.brand.substring(0, 1) : '؟',
  city: '',
  rating: 0,
  reviews: 0,
  delivery: '',
  minOrder: 0,
  tags: [],
  verified: false,
  premier: false,
  deliveryFee: 0,
  freeDeliveryAt: 0,
  color: AppTheme.brand,
);
