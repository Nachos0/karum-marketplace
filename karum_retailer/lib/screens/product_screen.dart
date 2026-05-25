import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/config/runtime_config.dart';
import '../data/repository.dart';
import '../data/models.dart';
import '../data/api_models.dart';
import '../providers/cart_provider.dart';
import '../providers/api_providers.dart';
import '../theme.dart';
import '../widgets/item_card.dart';
import '../widgets/merchant_logo.dart';
import '../widgets/qty_stepper.dart';

class ProductScreen extends ConsumerWidget {
  final String productId;
  const ProductScreen({super.key, required this.productId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apiProductAsync = ref.watch(productDetailProvider(productId));
    final apiProduct = apiProductAsync.valueOrNull;
    final p =
        apiProduct?.toProduct() ??
        (RuntimeConfig.isDemoMode ? productById(productId) : null);
    if (apiProductAsync.isLoading && p == null) {
      return Scaffold(
        backgroundColor: AppTheme.bg,
        body: const Center(
          child: CircularProgressIndicator(color: AppTheme.brand),
        ),
      );
    }
    if (apiProductAsync.hasError && p == null) {
      return Scaffold(
        backgroundColor: AppTheme.bg,
        body: SafeArea(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'تعذّر تحميل المنتج',
                  style: AppTheme.cairo(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: () => ref.invalidate(productDetailProvider(productId)),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.line),
                    ),
                    child: Text(
                      'إعادة المحاولة',
                      style: AppTheme.cairo(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (p == null) {
      return Scaffold(
        backgroundColor: AppTheme.bg,
        body: const Center(
          child: CircularProgressIndicator(color: AppTheme.brand),
        ),
      );
    }
    final m = apiProduct != null
        ? ApiMerchant(
            id: apiProduct.merchantId,
            storeName: apiProduct.merchantName,
            minimumOrderValueIQD: apiProduct.merchantMinimumOrderIQD > 0
                ? apiProduct.merchantMinimumOrderIQD
                : 50000,
            verificationStatus: '',
            isPremier: false,
            isVerified: true,
          ).toMerchant()
        : (merchantById(p.merchant) ??
              Merchant(
                id: p.merchant,
                name: p.brand,
                short: p.brand,
                initial: p.brand.isNotEmpty ? p.brand.substring(0, 1) : 'م',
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
              ));
    final qty = ref.watch(cartProvider.select((s) => s.getQty(p.id)));

    final tiers = p.tiers.isNotEmpty
        ? p.tiers
        : (apiProduct != null
              ? apiProduct.priceTiers
                    .map(
                      (t) => PriceTier(
                        qty: '≥${t.minQuantity} ${p.unit}',
                        price: t.priceIQD.round(),
                      ),
                    )
                    .toList()
              : (RuntimeConfig.isDemoMode
                    ? <PriceTier>[
                        PriceTier(qty: '١–٤ ${p.unit}', price: p.price),
                        PriceTier(
                          qty: '+٥ ${p.unit}',
                          price: (p.price * 0.94).round(),
                          best: true,
                        ),
                      ]
                    : <PriceTier>[]));
    final relatedApiAsync = ref.watch(productsByCatProvider(p.cat));
    final related = (relatedApiAsync.valueOrNull ?? <ApiProduct>[])
        .where((x) => x.id != p.id)
        .take(4)
        .toList();

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              color: AppTheme.bg,
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        border: Border.all(color: AppTheme.line),
                        borderRadius: BorderRadius.circular(36 / 2.7),
                      ),
                      child: const Icon(
                        Icons.arrow_forward,
                        size: 16,
                        color: AppTheme.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'تفاصيل المنتج',
                      style: AppTheme.cairo(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      border: Border.all(color: AppTheme.line),
                      borderRadius: BorderRadius.circular(36 / 2.7),
                    ),
                    child: const Icon(
                      Icons.favorite_border,
                      size: 15,
                      color: AppTheme.ink,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      border: Border.all(color: AppTheme.line),
                      borderRadius: BorderRadius.circular(36 / 2.7),
                    ),
                    child: const Icon(
                      Icons.more_horiz,
                      size: 15,
                      color: AppTheme.ink,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 220,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [m.color.withOpacity(0.13), Colors.white],
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Stack(
                        children: [
                          Center(
                            child: Text(
                              p.emoji,
                              style: const TextStyle(fontSize: 96),
                            ),
                          ),
                          if (p.discount != null)
                            Positioned(
                              top: 14,
                              left: 14,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.brand,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '−${arnFormat(p.discount!)}٪ خصم',
                                  style: AppTheme.mono(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          Positioned(
                            bottom: 12,
                            right: 12,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xD914120F),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(
                                      color: AppTheme.green,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${arnFormat(p.stock)} متوفر',
                                    style: AppTheme.cairo(
                                      fontSize: 10,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    GestureDetector(
                      onTap: () => context.push('/merchant/${m.id}'),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          border: Border.all(color: AppTheme.line),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            MerchantLogo(merchant: m, size: 32),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.short,
                                    style: AppTheme.cairo(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'موزّع معتمد · ${m.delivery}',
                                    style: AppTheme.cairo(
                                      fontSize: 10,
                                      color: AppTheme.ink3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.star_rounded,
                              size: 11,
                              color: AppTheme.gold,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              arnFormat(m.rating),
                              style: AppTheme.mono(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.arrow_back_ios,
                              size: 13,
                              color: AppTheme.ink4,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.brandTint,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            p.brand,
                            style: AppTheme.mono(
                              fontSize: 9.5,
                              color: AppTheme.brand,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        if (p.hot) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.local_fire_department,
                            size: 11,
                            color: AppTheme.red,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            'الأكثر طلباً',
                            style: AppTheme.cairo(
                              fontSize: 10,
                              color: AppTheme.red,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      p.name,
                      style: AppTheme.cairo(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'SKU: ${p.sku}',
                      style: AppTheme.mono(fontSize: 11, color: AppTheme.ink3),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      p.desc,
                      style: AppTheme.cairo(
                        fontSize: 12,
                        color: AppTheme.ink2,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 14),

                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: const BoxDecoration(
                        border: Border.symmetric(
                          horizontal: BorderSide(color: AppTheme.line2),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.baseline,
                                textBaseline: TextBaseline.alphabetic,
                                children: [
                                  Text(
                                    fmtIQD(p.price),
                                    style: AppTheme.mono(
                                      fontSize: 24,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'د.ع',
                                    style: AppTheme.cairo(
                                      fontSize: 12,
                                      color: AppTheme.ink3,
                                    ),
                                  ),
                                ],
                              ),
                              if (p.was != null)
                                Text(
                                  '${fmtIQD(p.was!)} د.ع',
                                  style:
                                      AppTheme.mono(
                                        fontSize: 11,
                                        color: AppTheme.ink4,
                                      ).copyWith(
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                ),
                              Text(
                                'للـ${p.unit}',
                                style: AppTheme.cairo(
                                  fontSize: 10,
                                  color: AppTheme.ink3,
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.star_rounded,
                                    size: 12,
                                    color: AppTheme.gold,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    arnFormat(p.rating),
                                    style: AppTheme.mono(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '+${arnFormat(120)} مراجعة',
                                style: AppTheme.cairo(
                                  fontSize: 10,
                                  color: AppTheme.ink3,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    Text(
                      'السعر حسب الكمية',
                      style: AppTheme.cairo(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...tiers.map(
                      (t) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: t.best
                                ? AppTheme.brandTint
                                : AppTheme.surface,
                            border: Border.all(
                              color: t.best ? AppTheme.brand : AppTheme.line,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    '${t.qty} ${p.unit}',
                                    style: AppTheme.cairo(
                                      fontSize: 12,
                                      fontWeight: t.best
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: t.best
                                          ? AppTheme.brand2
                                          : AppTheme.ink2,
                                    ),
                                  ),
                                  if (t.best) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.brand,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        'الأفضل',
                                        style: AppTheme.mono(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              Text(
                                '${fmtIQD(t.price)} د.ع/${p.unit}',
                                style: AppTheme.mono(
                                  fontSize: 12,
                                  fontWeight: t.best
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: t.best
                                      ? AppTheme.brand2
                                      : AppTheme.ink2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    if (related.isNotEmpty) ...[
                      Text(
                        'منتجات مشابهة',
                        style: AppTheme.cairo(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Builder(
                        builder: (ctx) {
                          final w =
                              (MediaQuery.of(ctx).size.width - 32 - 10) / 2;
                          return SizedBox(
                            height: 240,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: EdgeInsets.zero,
                              itemCount: related.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 10),
                              itemBuilder: (_, i) {
                                final ap = related[i];
                                final rm = ApiMerchant(
                                  id: ap.merchantId,
                                  storeName: ap.merchantName,
                                  minimumOrderValueIQD:
                                      ap.merchantMinimumOrderIQD > 0
                                      ? ap.merchantMinimumOrderIQD
                                      : 50000,
                                  verificationStatus: '',
                                  isPremier: false,
                                  isVerified: true,
                                ).toMerchant();
                                return SizedBox(
                                  width: w,
                                  child: ItemCard(
                                    product: ap.toProduct(),
                                    merchant: rm,
                                  ),
                                );
                              },
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),

            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              decoration: const BoxDecoration(
                color: AppTheme.surface,
                border: Border(top: BorderSide(color: AppTheme.line)),
              ),
              child: Row(
                children: [
                  if (qty > 0)
                    QtyStepper(
                      qty: qty,
                      onChange: (v) =>
                          ref.read(cartProvider.notifier).setQty(p.id, v),
                      size: StepperSize.md,
                    )
                  else
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        border: Border.all(color: AppTheme.line),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.favorite_border,
                        size: 18,
                        color: AppTheme.ink3,
                      ),
                    ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: GestureDetector(
                      onTap: () {
                        if (qty == 0)
                          ref.read(cartProvider.notifier).addProduct(p, m);
                      },
                      child: Container(
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppTheme.ink,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.shopping_cart_outlined,
                              size: 16,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              qty > 0
                                  ? 'إضافة (${fmtIQD(p.price * qty)} د.ع)'
                                  : 'أضف للسلة · ${fmtIQD(p.price)} د.ع',
                              style: AppTheme.cairo(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
