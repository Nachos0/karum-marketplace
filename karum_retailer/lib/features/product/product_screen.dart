import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../core/constants/arabic.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/network/api_client.dart';
import '../../core/widgets/widgets.dart';
import '../../core/providers/app_providers.dart';
import '../../core/models/product_model.dart';
import '../home/home_providers.dart';

// ── Model ─────────────────────────────────────────────────────────────────────

class PriceTier {
  final int minQty;
  final int? maxQty;
  final int pricePerUnit;
  final bool isBest;

  const PriceTier({
    required this.minQty,
    this.maxQty,
    required this.pricePerUnit,
    this.isBest = false,
  });

  factory PriceTier.fromJson(Map<String, dynamic> j) => PriceTier(
        minQty: (j['minQuantity'] as num?)?.toInt() ?? (j['minQty'] as num?)?.toInt() ?? 1,
        maxQty: (j['maxQty'] as num?)?.toInt(),
        pricePerUnit: (j['priceIQD'] as num?)?.toInt() ?? (j['pricePerUnit'] as num?)?.toInt() ?? 0,
        isBest: j['isBest'] as bool? ?? false,
      );
}

class ProductDetail {
  final String id;
  final String nameAr;
  final String? descriptionAr;
  final String? sku;
  final int price;
  final int? originalPrice;
  final int? discountPct;
  final List<String> images;
  final bool inStock;
  final bool isLimited;
  final int? stockCount;
  final bool isNew;
  final bool isHot;
  final List<PriceTier> priceTiers;
  final MerchantItem? merchant;
  final List<ProductItem> related;
  final double rating;
  final int reviewCount;

  const ProductDetail({
    required this.id,
    required this.nameAr,
    this.descriptionAr,
    this.sku,
    required this.price,
    this.originalPrice,
    this.discountPct,
    required this.images,
    required this.inStock,
    this.isLimited = false,
    this.stockCount,
    this.isNew = false,
    this.isHot = false,
    required this.priceTiers,
    this.merchant,
    required this.related,
    this.rating = 0.0,
    this.reviewCount = 0,
  });

  factory ProductDetail.fromJson(Map<String, dynamic> j) {
    final imgs = <String>[];
    if (j['imageUrl'] != null) imgs.add(j['imageUrl'] as String);
    if (j['images'] is List) {
      for (final img in j['images'] as List) {
        final url = img is String ? img : img['url']?.toString();
        if (url != null && !imgs.contains(url)) imgs.add(url);
      }
    }

    final tiers = <PriceTier>[];
    if (j['priceTiers'] is List) {
      tiers.addAll(
        (j['priceTiers'] as List).map(
          (e) => PriceTier.fromJson(e as Map<String, dynamic>),
        ),
      );
    }

    MerchantItem? merchant;
    if (j['merchant'] != null) {
      merchant = MerchantItem.fromJson(j['merchant'] as Map<String, dynamic>);
    }

    final related = <ProductItem>[];
    if (j['related'] is List) {
      related.addAll(
        (j['related'] as List).map(
          (e) => ProductItem.fromJson(e as Map<String, dynamic>),
        ),
      );
    }

    final stockQty = (j['stockQuantity'] as num?)?.toInt() ?? 0;
    final stockStatus = j['stockStatus'] as String? ?? '';
    final inStock = (j['inStock'] as bool?) ??
        (stockStatus.contains('متوفر') || stockStatus.contains('محدودة') || stockQty > 0);
    final isLimited = (j['isLimited'] as bool?) ??
        stockStatus.contains('محدودة');

    return ProductDetail(
      id: j['id']?.toString() ?? '',
      nameAr: j['nameAr'] as String? ?? j['name'] as String? ?? '',
      descriptionAr: j['descriptionAr'] as String? ?? j['description'] as String?,
      sku: j['sku'] as String?,
      price: (j['basePriceIQD'] as num?)?.toInt() ??
          (j['price'] as num?)?.toInt() ?? 0,
      originalPrice: (j['originalPriceIQD'] as num?)?.toInt() ??
          (j['originalPrice'] as num?)?.toInt(),
      discountPct: (j['discountPercent'] as num?)?.toInt() ??
          (j['discount'] as num?)?.toInt(),
      images: imgs,
      inStock: inStock,
      isLimited: isLimited,
      stockCount: stockQty > 0 ? stockQty : (j['stockCount'] as num?)?.toInt(),
      isNew: j['isNew'] as bool? ?? false,
      isHot: j['isHot'] as bool? ?? false,
      priceTiers: tiers,
      merchant: merchant,
      related: related,
      rating: (j['rating'] as num?)?.toDouble() ?? 0.0,
      reviewCount: (j['reviewCount'] as num?)?.toInt() ?? 0,
    );
  }

  ProductModel toProductModel() => ProductModel(
        id: id,
        merchantId: merchant?.id ?? '',
        nameAr: nameAr,
        imageUrl: images.isNotEmpty ? images.first : null,
        basePriceIQD: price.toDouble(),
        unit: 'قطعة',
        stockQuantity: inStock ? (stockCount ?? 1) : 0,
        isNew: isNew,
        discount: discountPct,
        merchantName: merchant?.name,
        merchantLogoUrl: merchant?.logoUrl,
        merchantColor: merchant?.tintHex,
        category: '',
        sku: sku,
        description: descriptionAr,
      );
}

// ── Provider ──────────────────────────────────────────────────────────────────

final productDetailProvider =
    FutureProvider.family<ProductDetail, String>((ref, id) async {
  final raw = await apiGet(ApiEndpoints.product(id));
  final data = raw['data'] as Map<String, dynamic>?;
  if (data == null) throw Exception('no data');
  return ProductDetail.fromJson(data);
});

// ── Screen ────────────────────────────────────────────────────────────────────

class ProductScreen extends ConsumerWidget {
  const ProductScreen({super.key, required this.productId});
  final String productId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(productDetailProvider(productId));

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: async.when(
        loading: () => const _Skeleton(),
        error: (e, _) => Scaffold(
          backgroundColor: AppColors.bg,
          body: SafeArea(
            child: Column(
              children: [
                _BackBtn(onTap: () => Navigator.of(context).pop()),
                Expanded(
                  child: AppErrorState(
                    message: Ar.networkErrorSub,
                    onRetry: () =>
                        ref.invalidate(productDetailProvider(productId)),
                  ),
                ),
              ],
            ),
          ),
        ),
        data: (product) => _DetailBody(product: product),
      ),
    );
  }
}

// ── Skeleton ──────────────────────────────────────────────────────────────────

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const KarumShimmer(
          width: double.infinity,
          height: 320,
          borderRadius: 0,
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.screenH),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KarumShimmer(
                  width: double.infinity,
                  height: 22,
                  borderRadius: 6,
                ),
                const SizedBox(height: 10),
                KarumShimmer(width: 160, height: 16, borderRadius: 5),
                const SizedBox(height: 20),
                KarumShimmer(
                  width: double.infinity,
                  height: 80,
                  borderRadius: AppRadius.card,
                ),
                const SizedBox(height: 14),
                KarumShimmer(
                  width: double.infinity,
                  height: 120,
                  borderRadius: AppRadius.card,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ── Detail body ───────────────────────────────────────────────────────────────

class _DetailBody extends ConsumerStatefulWidget {
  const _DetailBody({required this.product});
  final ProductDetail product;

  @override
  ConsumerState<_DetailBody> createState() => _DetailBodyState();
}

class _DetailBodyState extends ConsumerState<_DetailBody> {
  int _imgIndex = 0;
  int _qty = 1;

  ProductDetail get p => widget.product;

  @override
  Widget build(BuildContext context) {
    final cartQty = ref.watch(
      cartProvider.select((m) => m[p.id]?.quantity ?? 0),
    );
    final inCart = cartQty > 0;

    return Stack(
      children: [
        CustomScrollView(
          slivers: [
            // ── Image hero ─────────────────────────────────────────
            SliverToBoxAdapter(child: _ImageHero(
              images: p.images,
              currentIndex: _imgIndex,
              onPageChanged: (i) => setState(() => _imgIndex = i),
              onBack: () => Navigator.of(context).pop(),
            )),

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenH, AppSpacing.sectionGap,
                AppSpacing.screenH, 0,
              ),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // ── Badges + SKU ─────────────────────────────────
                  Row(
                    children: [
                      if (p.discountPct != null && p.discountPct! > 0)
                        ProductBadge.discount(percent: p.discountPct!),
                      if (p.isNew && (p.discountPct == null || p.discountPct == 0)) ...[
                        ProductBadge.isNew(),
                        const SizedBox(width: AppSpacing.xs),
                      ],
                      if (p.isHot) ...[
                        ProductBadge.hot(),
                        const SizedBox(width: AppSpacing.xs),
                      ],
                      const Spacer(),
                      if (p.sku != null)
                        Text('SKU: ${p.sku}', style: AppTypography.monoSku),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md10),

                  // ── Name ──────────────────────────────────────────
                  Text(p.nameAr, style: AppTypography.displayLg),
                  const SizedBox(height: AppSpacing.md),

                  // ── Rating ────────────────────────────────────────
                  if (p.reviewCount > 0) ...[
                    Row(
                      children: [
                        ...List.generate(5, (i) => Icon(
                          i < p.rating.round()
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          size: 14,
                          color: AppColors.amber,
                        )),
                        const SizedBox(width: 5),
                        Text(
                          MoneyFormatter.arn(p.rating.toStringAsFixed(1)),
                          style: AppTypography.monoBadge,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '(${MoneyFormatter.arn(p.reviewCount)} ${Ar.reviews})',
                          style: AppTypography.metaSm,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md10),
                  ],

                  // ── Price ─────────────────────────────────────────
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        MoneyFormatter.fmtIQDFull(p.price),
                        style: AppTypography.monoPriceLg.copyWith(
                          color: AppColors.brand,
                        ),
                      ),
                      if (p.originalPrice != null) ...[
                        const SizedBox(width: AppSpacing.md),
                        Padding(
                          padding: const EdgeInsets.only(bottom: 3),
                          child: Text(
                            MoneyFormatter.fmtIQDFull(p.originalPrice!),
                            style: AppTypography.bodyMd.copyWith(
                              decoration: TextDecoration.lineThrough,
                              color: AppColors.ink4,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(Ar.inclTax, style: AppTypography.metaXs),
                  const SizedBox(height: AppSpacing.sectionGap),

                  // ── Stock status ──────────────────────────────────
                  _StockBadge(
                    inStock: p.inStock,
                    isLimited: p.isLimited,
                    stockCount: p.stockCount,
                  ),
                  const SizedBox(height: AppSpacing.sectionGap),

                  // ── Price tiers ───────────────────────────────────
                  if (p.priceTiers.isNotEmpty) ...[
                    Text(Ar.priceByQty, style: AppTypography.h2),
                    const SizedBox(height: AppSpacing.cardGap),
                    _PriceTiersTable(tiers: p.priceTiers),
                    const SizedBox(height: AppSpacing.sectionGap),
                  ],

                  // ── Qty selector ──────────────────────────────────
                  if (p.inStock) ...[
                    Text(Ar.itemsCount, style: AppTypography.h2),
                    const SizedBox(height: AppSpacing.cardGap),
                    Row(
                      children: [
                        QtyStepper(
                          qty: _qty,
                          onDecrement: () {
                            if (_qty > 1) setState(() => _qty--);
                          },
                          onIncrement: () => setState(() => _qty++),
                          size: QtyStepperSize.md,
                        ),
                        const SizedBox(width: AppSpacing.md12),
                        Text(
                          '${Ar.grandTotal}: ${MoneyFormatter.fmtIQDFull(p.price * _qty)}',
                          style: AppTypography.monoPrice.copyWith(
                            color: AppColors.brand,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sectionGap),
                  ],

                  // ── Description ───────────────────────────────────
                  if (p.descriptionAr != null &&
                      p.descriptionAr!.isNotEmpty) ...[
                    Text(Ar.productDetail, style: AppTypography.h2),
                    const SizedBox(height: AppSpacing.cardGap),
                    Text(p.descriptionAr!, style: AppTypography.body),
                    const SizedBox(height: AppSpacing.sectionGap),
                  ],

                  // ── Merchant ──────────────────────────────────────
                  if (p.merchant != null) ...[
                    _MerchantRow(merchant: p.merchant!),
                    const SizedBox(height: AppSpacing.sectionGap),
                  ],

                  // ── Related products ──────────────────────────────
                  if (p.related.isNotEmpty) ...[
                    SectionHeader(
                      title: Ar.relatedProducts,
                      seeAllLabel: Ar.seeAll,
                      onSeeAll: () {},
                    ),
                    const SizedBox(height: AppSpacing.cardGap),
                  ],
                ]),
              ),
            ),

            // Related grid
            if (p.related.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenH, 0,
                  AppSpacing.screenH, 0,
                ),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => FadeInItem(
                      index: i,
                      child: _RelatedCard(product: p.related[i]),
                    ),
                    childCount: p.related.length,
                  ),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: AppSpacing.cardGap,
                    mainAxisSpacing: AppSpacing.cardGap,
                    childAspectRatio: 0.72,
                  ),
                ),
              ),

            // Bottom padding for sticky CTA
            const SliverToBoxAdapter(child: SizedBox(height: 120)),
          ],
        ),

        // ── Sticky add-to-cart CTA ─────────────────────────────────
        if (p.inStock)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _AddToCartBar(
              product: p,
              qty: _qty,
              inCart: inCart,
              cartQty: cartQty,
            ),
          ),
      ],
    );
  }
}

// ── Image hero ────────────────────────────────────────────────────────────────

class _ImageHero extends StatelessWidget {
  const _ImageHero({
    required this.images,
    required this.currentIndex,
    required this.onPageChanged,
    required this.onBack,
  });
  final List<String> images;
  final int currentIndex;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final imgs = images.isEmpty ? <String>[] : images;

    return Stack(
      children: [
        // Image pager
        SizedBox(
          height: 320,
          child: imgs.isEmpty
              ? Container(
                  color: AppColors.surface3,
                  child: const Center(
                    child: Text('📦', style: TextStyle(fontSize: 64)),
                  ),
                )
              : PageView.builder(
                  itemCount: imgs.length,
                  onPageChanged: onPageChanged,
                  itemBuilder: (_, i) => Image.network(
                    imgs[i],
                    fit: BoxFit.cover,
                    errorBuilder: (ctx, err, st) => Container(
                      color: AppColors.surface3,
                      child: const Center(
                        child: Text('📦', style: TextStyle(fontSize: 64)),
                      ),
                    ),
                  ),
                ),
        ),

        // Back button
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          right: AppSpacing.screenH,
          child: _BackBtn(onTap: onBack),
        ),

        // Page dots
        if (imgs.length > 1)
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                imgs.length,
                (i) => AnimatedContainer(
                  duration: Duration(milliseconds: AppConstants.pressMs * 2),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == currentIndex ? 16 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == currentIndex
                        ? AppColors.brand
                        : Colors.white.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ── Back button ───────────────────────────────────────────────────────────────

class _BackBtn extends StatelessWidget {
  const _BackBtn({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.ink.withValues(alpha: 0.12),
              blurRadius: 8,
            ),
          ],
        ),
        child: const Icon(
          Icons.arrow_back_ios_new_rounded,
          size: 16,
          color: AppColors.ink,
        ),
      ),
    );
  }
}

// ── Stock badge ───────────────────────────────────────────────────────────────

class _StockBadge extends StatelessWidget {
  const _StockBadge({
    required this.inStock,
    required this.isLimited,
    this.stockCount,
  });
  final bool inStock;
  final bool isLimited;
  final int? stockCount;

  @override
  Widget build(BuildContext context) {
    if (!inStock) {
      return _Pill(
        label: Ar.outOfStock,
        bg: AppColors.redSoft,
        fg: AppColors.red,
        icon: Icons.remove_circle_outline,
      );
    }
    if (isLimited) {
      final countStr = stockCount != null
          ? ' (${MoneyFormatter.arn(stockCount!)})'
          : '';
      return _Pill(
        label: '${Ar.limitedStock}$countStr',
        bg: AppColors.amberSoft,
        fg: AppColors.amber,
        icon: Icons.warning_amber_rounded,
      );
    }
    return _Pill(
      label: Ar.inStock,
      bg: AppColors.greenSoft,
      fg: AppColors.green,
      icon: Icons.check_circle_outline,
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.bg,
    required this.fg,
    required this.icon,
  });
  final String label;
  final Color bg;
  final Color fg;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md12, vertical: 7,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(label, style: GoogleFonts.cairo(
            fontSize: 12, fontWeight: FontWeight.w700, color: fg,
          )),
        ],
      ),
    );
  }
}

// ── Price tiers table ─────────────────────────────────────────────────────────

class _PriceTiersTable extends StatelessWidget {
  const _PriceTiersTable({required this.tiers});
  final List<PriceTier> tiers;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        children: tiers.asMap().entries.map((e) {
          final i = e.key;
          final tier = e.value;
          final isLast = i == tiers.length - 1;

          String rangeLabel;
          if (tier.maxQty != null) {
            rangeLabel =
                '${MoneyFormatter.arn(tier.minQty)}–${MoneyFormatter.arn(tier.maxQty!)} ${Ar.pieces}';
          } else {
            rangeLabel = '${MoneyFormatter.arn(tier.minQty)}+ ${Ar.pieces}';
          }

          return Container(
            decoration: BoxDecoration(
              color: tier.isBest ? AppColors.brandSoft : Colors.transparent,
              border: isLast
                  ? null
                  : const Border(
                      bottom: BorderSide(color: AppColors.line)),
              borderRadius: i == 0
                  ? const BorderRadius.vertical(
                      top: Radius.circular(AppRadius.card))
                  : isLast
                      ? const BorderRadius.vertical(
                          bottom: Radius.circular(AppRadius.card))
                      : BorderRadius.zero,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md12, vertical: 10,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(rangeLabel, style: AppTypography.bodyMd),
                ),
                Text(
                  MoneyFormatter.fmtIQDFull(tier.pricePerUnit),
                  style: AppTypography.monoPrice.copyWith(
                    color: tier.isBest ? AppColors.brand : AppColors.ink,
                  ),
                ),
                if (tier.isBest) ...[
                  const SizedBox(width: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.brand,
                      borderRadius: BorderRadius.circular(AppRadius.badge),
                    ),
                    child: Text(Ar.bestTier, style: GoogleFonts.cairo(
                      fontSize: 9, fontWeight: FontWeight.w800,
                      color: Colors.white,
                    )),
                  ),
                ],
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ── Merchant strip ────────────────────────────────────────────────────────────

class _MerchantRow extends StatelessWidget {
  const _MerchantRow({required this.merchant});
  final MerchantItem merchant;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () => Navigator.of(context).pushNamed(
        '/merchant',
        arguments: {'merchantId': merchant.id},
      ),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            MerchantLogo(
              logoUrl: merchant.logoUrl,
              name: merchant.name,
              size: 48,
              radius: 12,
            ),
            const SizedBox(width: AppSpacing.md12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(merchant.name, style: AppTypography.h2,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      if (merchant.isVerified) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.brand,
                            borderRadius:
                                BorderRadius.circular(AppRadius.badge),
                          ),
                          child: Text('✓', style: GoogleFonts.cairo(
                            fontSize: 9, fontWeight: FontWeight.w800,
                            color: Colors.white,
                          )),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                        size: 12, color: AppColors.amber),
                      const SizedBox(width: 3),
                      Text(
                        MoneyFormatter.arn(merchant.rating.toStringAsFixed(1)),
                        style: AppTypography.monoBadge,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      const Icon(Icons.access_time_rounded,
                        size: 12, color: AppColors.ink4),
                      const SizedBox(width: 3),
                      Text(
                        '${MoneyFormatter.arn(merchant.deliveryDays)}د',
                        style: AppTypography.metaSm,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Text(
                        '${Ar.minOrderLabel}: '
                        '${MoneyFormatter.fmtIQDShort(merchant.minOrderIQD)}',
                        style: AppTypography.metaSm,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_left_rounded,
              size: 18, color: AppColors.ink4),
          ],
        ),
      ),
    );
  }
}

// ── Related product card ──────────────────────────────────────────────────────

class _RelatedCard extends ConsumerWidget {
  const _RelatedCard({required this.product});
  final ProductItem product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qty = ref.watch(
      cartProvider.select((m) => m[product.id]?.quantity ?? 0),
    );

    return PressScale(
      onTap: () => Navigator.of(context).pushReplacementNamed(
        '/product',
        arguments: {'productId': product.id},
      ),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.card),
                  ),
                  child: _Img(url: product.imageUrl, height: 110),
                ),
                if ((product.discountPct ?? 0) > 0)
                  Positioned(top: 7, right: 7,
                    child: ProductBadge.discount(percent: product.discountPct!))
                else if (product.isNew)
                  Positioned(top: 7, right: 7, child: ProductBadge.isNew()),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.nameAr, style: AppTypography.cardTitle,
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: Text(MoneyFormatter.fmtIQDFull(product.price),
                            style: AppTypography.monoPrice),
                        ),
                        if (product.inStock && qty == 0)
                          PressScale(
                            onTap: () => ref
                                .read(cartProvider.notifier)
                                .add(product.toProductModel()),
                            child: Container(
                              width: 30, height: 30,
                              decoration: BoxDecoration(
                                color: AppColors.brand,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.btn),
                              ),
                              child: const Icon(Icons.add,
                                size: 18, color: Colors.white),
                            ),
                          )
                        else if (product.inStock)
                          QtyStepper(
                            qty: qty,
                            onDecrement: () => ref
                                .read(cartProvider.notifier)
                                .add(product.toProductModel(), delta: -1),
                            onIncrement: () => ref
                                .read(cartProvider.notifier)
                                .add(product.toProductModel()),
                            size: QtyStepperSize.sm,
                          ),
                      ],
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

// ── Sticky add-to-cart bar ────────────────────────────────────────────────────

class _AddToCartBar extends ConsumerWidget {
  const _AddToCartBar({
    required this.product,
    required this.qty,
    required this.inCart,
    required this.cartQty,
  });
  final ProductDetail product;
  final int qty;
  final bool inCart;
  final int cartQty;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenH,
        AppSpacing.md12,
        AppSpacing.screenH,
        MediaQuery.of(context).padding.bottom + AppSpacing.md12,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(top: BorderSide(color: AppColors.line)),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Cart indicator if already in cart
          if (inCart) ...[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.greenSoft,
                borderRadius: BorderRadius.circular(AppRadius.btn),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.shopping_bag_rounded,
                    size: 14, color: AppColors.green),
                  const SizedBox(width: 4),
                  Text(
                    MoneyFormatter.arn(cartQty),
                    style: GoogleFonts.ibmPlexMono(
                      fontSize: 12, fontWeight: FontWeight.w700,
                      color: AppColors.green,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
          ],

          // CTA button
          Expanded(
            child: PressScale(
              onTap: () => ref
                  .read(cartProvider.notifier)
                  .add(product.toProductModel(), delta: qty),
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.brand,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.shopping_bag_outlined,
                        size: 18, color: Colors.white),
                      const SizedBox(width: 8),
                      Text(
                        inCart ? Ar.addToCart : Ar.addToCart,
                        style: AppTypography.btnPrimary.copyWith(
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        MoneyFormatter.fmtIQDFull(product.price * qty),
                        style: GoogleFonts.ibmPlexMono(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Image helper ──────────────────────────────────────────────────────────────

class _Img extends StatelessWidget {
  const _Img({this.url, required this.height});
  final String? url;
  final double height;

  @override
  Widget build(BuildContext context) {
    final u = url;
    if (u != null && u.isNotEmpty) {
      return Image.network(u,
        height: height, width: double.infinity, fit: BoxFit.cover,
        errorBuilder: (ctx, err, st) => _ph());
    }
    return _ph();
  }

  Widget _ph() => Container(
    height: height, width: double.infinity,
    color: AppColors.surface3,
    child: const Center(child: Text('📦', style: TextStyle(fontSize: 26))),
  );
}
