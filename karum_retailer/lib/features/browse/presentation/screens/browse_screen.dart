import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/constants/arabic.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/utils/money_formatter.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../core/providers/app_providers.dart';
import '../../../home/home_providers.dart';

// ── Providers ─────────────────────────────────────────────────────────────────

final _browseCategoriesProvider = FutureProvider<List<CategoryItem>>((ref) async {
  try {
    final raw = await apiGet(ApiEndpoints.categories);
    final list = raw['data'] as List? ?? [];
    return list.map((e) => CategoryItem.fromJson(e as Map<String, dynamic>)).toList();
  } catch (_) {
    return [];
  }
});

final _selectedCategoryProvider = StateProvider<String?>((ref) => null);

final _browseProductsProvider = FutureProvider.family<List<ProductItem>, String?>((ref, categoryId) async {
  try {
    final params = <String, dynamic>{'pageSize': '40'};
    if (categoryId != null) params['categoryId'] = categoryId;
    final raw = await apiGet(ApiEndpoints.products, params: params);
    final list = raw['data'] as List? ?? [];
    return list.map((e) => ProductItem.fromJson(e as Map<String, dynamic>)).toList();
  } catch (_) {
    return [];
  }
});

final _browseMerchantsProvider = FutureProvider<List<MerchantItem>>((ref) async {
  try {
    final raw = await apiGet(ApiEndpoints.merchants, params: {'pageSize': '20'});
    final list = raw['data'] as List? ?? [];
    return list.map((e) => MerchantItem.fromJson(e as Map<String, dynamic>)).toList();
  } catch (_) {
    return [];
  }
});

// ── Screen ────────────────────────────────────────────────────────────────────

class BrowseScreen extends ConsumerWidget {
  const BrowseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(_browseCategoriesProvider);
    final selectedId = ref.watch(_selectedCategoryProvider);
    final productsAsync = ref.watch(_browseProductsProvider(selectedId));
    final merchantsAsync = ref.watch(_browseMerchantsProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppColors.brand,
          backgroundColor: AppColors.surface,
          onRefresh: () async {
            ref.invalidate(_browseCategoriesProvider);
            ref.invalidate(_browseProductsProvider(selectedId));
            ref.invalidate(_browseMerchantsProvider);
          },
          child: CustomScrollView(
            slivers: [
              // ── Header ──────────────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenH, AppSpacing.md12,
                    AppSpacing.screenH, 0,
                  ),
                  child: Text(Ar.categoriesTitle, style: AppTypography.displayLg),
                ),
              ),

              // ── Category strip (2-row sliding) ──────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sectionGap),
                  child: categoriesAsync.when(
                    loading: () => _CategoryStripSkeleton(),
                    error: (err, st) => const SizedBox.shrink(),
                    data: (cats) => _CategoryStrip(
                      categories: cats,
                      selectedId: selectedId,
                      onSelect: (id) => ref
                          .read(_selectedCategoryProvider.notifier)
                          .state = id,
                    ),
                  ),
                ),
              ),

              // ── Section: Merchants ───────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenH, AppSpacing.sectionGap,
                    AppSpacing.screenH, 0,
                  ),
                  child: SectionHeader(
                    title: Ar.premierMerchants,
                    seeAllLabel: Ar.seeAll,
                    onSeeAll: () {},
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.cardGap),
                  child: merchantsAsync.when(
                    loading: () => SizedBox(
                      height: 82,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.screenH),
                        itemCount: 4,
                        separatorBuilder: (_, i) =>
                            const SizedBox(width: AppSpacing.cardGap),
                        itemBuilder: (_, i) => KarumShimmer(
                          width: 130,
                          height: 82,
                          borderRadius: AppRadius.card,
                        ),
                      ),
                    ),
                    error: (err, st) => const SizedBox.shrink(),
                    data: (merchants) => _MerchantStrip(merchants: merchants),
                  ),
                ),
              ),

              // ── Section: Products ────────────────────────────────
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenH, AppSpacing.sectionGap,
                    AppSpacing.screenH, 0,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          selectedId != null
                              ? categoriesAsync.value
                                      ?.firstWhere(
                                        (c) => c.id == selectedId,
                                        orElse: () => CategoryItem(
                                          id: '', nameAr: Ar.products,
                                          tint: '#F4F1EC', fg: '#14120F',
                                          count: 0,
                                        ),
                                      )
                                      .nameAr ??
                                  Ar.products
                              : Ar.products,
                          style: AppTypography.sectionTitle,
                        ),
                      ),
                      Text(
                        productsAsync.when(
                          data: (p) => MoneyFormatter.arn(p.length),
                          loading: () => '',
                          error: (err, st) => '',
                        ),
                        style: AppTypography.meta,
                      ),
                      Text(' ${Ar.productUnit}', style: AppTypography.meta),
                    ],
                  ),
                ),
              ),

              productsAsync.when(
                loading: () => SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenH, AppSpacing.cardGap,
                    AppSpacing.screenH, 0,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: ShimmerGrid(count: 6),
                  ),
                ),
                error: (e, _) => SliverToBoxAdapter(
                  child: AppErrorState(
                    message: Ar.networkErrorSub,
                    onRetry: () =>
                        ref.invalidate(_browseProductsProvider(selectedId)),
                  ),
                ),
                data: (products) => products.isEmpty
                    ? SliverToBoxAdapter(
                        child: AppEmptyState(
                          emoji: '📦',
                          title: Ar.noResults,
                          subtitle: Ar.noResultsSub,
                        ),
                      )
                    : SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenH, AppSpacing.cardGap,
                          AppSpacing.screenH, 0,
                        ),
                        sliver: SliverGrid(
                          delegate: SliverChildBuilderDelegate(
                            (_, i) => FadeInItem(
                              index: i,
                              child: _ProductCard(product: products[i]),
                            ),
                            childCount: products.length,
                          ),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: AppSpacing.cardGap,
                            mainAxisSpacing: AppSpacing.cardGap,
                            childAspectRatio: 0.65,
                          ),
                        ),
                      ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 120)),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Category strip (2 rows, horizontal scroll) ────────────────────────────────

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({
    required this.categories,
    required this.selectedId,
    required this.onSelect,
  });
  final List<CategoryItem> categories;
  final String? selectedId;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    // Split into 2 rows
    final row1 = <CategoryItem>[];
    final row2 = <CategoryItem>[];
    for (var i = 0; i < categories.length; i++) {
      if (i.isEven) {
        row1.add(categories[i]);
      } else {
        row2.add(categories[i]);
      }
    }

    // All-categories chip at start of row1
    final allSelected = selectedId == null;

    return SizedBox(
      height: 102,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenH),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Row 1
            Row(
              children: [
                _AllChip(
                  selected: allSelected,
                  onTap: () => onSelect(null),
                ),
                const SizedBox(width: AppSpacing.cardGap),
                ...row1.map((c) => Padding(
                  padding: const EdgeInsets.only(left: AppSpacing.cardGap),
                  child: _CategoryChip(
                    item: c,
                    selected: selectedId == c.id,
                    onTap: () =>
                        onSelect(selectedId == c.id ? null : c.id),
                  ),
                )),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            // Row 2
            Row(
              children: row2.map((c) => Padding(
                padding: const EdgeInsets.only(left: AppSpacing.cardGap),
                child: _CategoryChip(
                  item: c,
                  selected: selectedId == c.id,
                  onTap: () =>
                      onSelect(selectedId == c.id ? null : c.id),
                ),
              )).toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _AllChip extends StatelessWidget {
  const _AllChip({required this.selected, required this.onTap});
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: Duration(milliseconds: AppConstants.pressMs * 2),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md12, vertical: 7,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.ink : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          border: Border.all(
            color: selected ? AppColors.ink : AppColors.line,
          ),
        ),
        child: Text(
          Ar.allMerchants,
          style: GoogleFonts.cairo(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.ink3,
          ),
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.item,
    required this.selected,
    required this.onTap,
  });
  final CategoryItem item;
  final bool selected;
  final VoidCallback onTap;

  Color get _tint {
    try {
      return Color(
        int.parse('FF${item.tint.replaceAll('#', '')}', radix: 16),
      );
    } catch (_) {
      return AppColors.surface3;
    }
  }

  Color get _fg {
    try {
      return Color(
        int.parse('FF${item.fg.replaceAll('#', '')}', radix: 16),
      );
    } catch (_) {
      return AppColors.ink;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: Duration(milliseconds: AppConstants.pressMs * 2),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md10, vertical: 7,
        ),
        decoration: BoxDecoration(
          color: selected ? _fg : _tint,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          border: Border.all(
            color: selected
                ? _fg
                : _tint.withValues(alpha: 0.0), // transparent border when unselected
            width: 1.5,
          ),
        ),
        child: Text(
          item.nameAr,
          style: GoogleFonts.cairo(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : _fg,
          ),
        ),
      ),
    );
  }
}

class _CategoryStripSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 102,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenH),
        child: Column(
          children: [
            Row(
              children: List.generate(5, (i) => Padding(
                padding: const EdgeInsets.only(left: AppSpacing.cardGap),
                child: KarumShimmer(width: 70 + i * 10.0, height: 34, borderRadius: AppRadius.chip),
              )),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: List.generate(4, (i) => Padding(
                padding: const EdgeInsets.only(left: AppSpacing.cardGap),
                child: KarumShimmer(width: 80 + i * 8.0, height: 34, borderRadius: AppRadius.chip),
              )),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Merchant strip ────────────────────────────────────────────────────────────

class _MerchantStrip extends StatelessWidget {
  const _MerchantStrip({required this.merchants});
  final List<MerchantItem> merchants;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 82,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenH),
        itemCount: merchants.length,
        separatorBuilder: (_, i) => const SizedBox(width: AppSpacing.cardGap),
        itemBuilder: (_, i) => FadeInItem(
          index: i,
          child: _MerchantChip(merchant: merchants[i]),
        ),
      ),
    );
  }
}

class _MerchantChip extends StatelessWidget {
  const _MerchantChip({required this.merchant});
  final MerchantItem merchant;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () => Navigator.of(context).pushNamed(
        '/merchant',
        arguments: {'merchantId': merchant.id},
      ),
      child: Container(
        width: 130,
        padding: const EdgeInsets.all(AppSpacing.md),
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
              size: 38,
              radius: 10,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    merchant.name,
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                      height: 1.2,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                        size: 10, color: AppColors.amber),
                      const SizedBox(width: 2),
                      Text(
                        MoneyFormatter.arn(
                          merchant.rating.toStringAsFixed(1)),
                        style: GoogleFonts.ibmPlexMono(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink2,
                        ),
                      ),
                    ],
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

// ── Product card ──────────────────────────────────────────────────────────────

class _ProductCard extends ConsumerWidget {
  const _ProductCard({required this.product});
  final ProductItem product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qty = ref.watch(
      cartProvider.select((m) => m[product.id]?.quantity ?? 0),
    );

    return PressScale(
      onTap: () => Navigator.of(context).pushNamed('/product', arguments: {'productId': product.id}),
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
                  Positioned(
                    top: 7, right: 7,
                    child: ProductBadge.discount(percent: product.discountPct!),
                  )
                else if (product.isNew)
                  Positioned(top: 7, right: 7, child: ProductBadge.isNew())
                else if (product.isHot)
                  Positioned(top: 7, right: 7, child: ProductBadge.hot()),
                if (!product.inStock)
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppRadius.card),
                      ),
                      child: Container(
                        color: Colors.white.withValues(alpha: 0.72),
                        child: Center(
                          child: Text(Ar.outOfStock,
                            style: GoogleFonts.cairo(
                              fontSize: 11, fontWeight: FontWeight.w700,
                              color: AppColors.red,
                            )),
                        ),
                      ),
                    ),
                  ),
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
                    if (product.originalPrice != null)
                      Text(
                        MoneyFormatter.fmtIQDFull(product.originalPrice!),
                        style: AppTypography.metaXs.copyWith(
                          decoration: TextDecoration.lineThrough,
                          color: AppColors.ink4,
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            MoneyFormatter.fmtIQDFull(product.price),
                            style: AppTypography.monoPrice,
                          ),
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
