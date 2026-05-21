import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../core/constants/arabic.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/network/api_client.dart';
import '../../core/widgets/widgets.dart';
import '../../core/providers/app_providers.dart';
import '../../core/models/product_model.dart';
import '../home/home_providers.dart';

// ── Providers ─────────────────────────────────────────────────────────────────

final _categoriesProvider = FutureProvider<List<CategoryItem>>((ref) async {
  final res = await apiGet(ApiEndpoints.categories);
  final list = res['data'] as List? ?? [];
  return list.map((e) => CategoryItem.fromJson(e as Map<String, dynamic>)).toList();
});

final _categoryProductsProvider =
    FutureProvider.family<List<ProductModel>, String>((ref, categoryId) async {
  final res = await apiGet(
    ApiEndpoints.products,
    params: {'categoryId': categoryId, 'pageSize': '40'},
  );
  final list = res['data'] as List? ?? [];
  return list.map((e) => ProductModel.fromJson(e as Map<String, dynamic>)).toList();
});

// ── Main screen (tab) ─────────────────────────────────────────────────────────

class CategoryScreen extends ConsumerWidget {
  const CategoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_categoriesProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        centerTitle: false,
        title: Text(Ar.categoriesTitle, style: AppTypography.h1),
        automaticallyImplyLeading: false,
      ),
      body: async.when(
        loading: () => const _CategoriesSkeleton(),
        error: (e, st) => AppErrorState(
          message: Ar.networkErrorSub,
          onRetry: () => ref.invalidate(_categoriesProvider),
        ),
        data: (cats) => cats.isEmpty
            ? AppEmptyState(
                emoji: '🗂️',
                title: Ar.categoriesTitle,
                subtitle: Ar.networkErrorSub,
              )
            : _CategoryGrid(categories: cats),
      ),
    );
  }
}

class _CategoriesSkeleton extends StatelessWidget {
  const _CategoriesSkeleton();

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(AppSpacing.screenH),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: AppSpacing.cardGap,
        mainAxisSpacing: AppSpacing.cardGap,
        childAspectRatio: 0.85,
      ),
      itemCount: 9,
      itemBuilder: (_, i) => KarumShimmer(
        width: double.infinity,
        height: double.infinity,
        borderRadius: AppRadius.card,
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  const _CategoryGrid({required this.categories});
  final List<CategoryItem> categories;

  Color _tint(CategoryItem c) {
    try {
      return Color(int.parse('FF${c.tint.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return AppColors.surface3;
    }
  }

  Color _fg(CategoryItem c) {
    try {
      return Color(int.parse('FF${c.fg.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return AppColors.ink;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(AppSpacing.screenH),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: AppSpacing.cardGap,
        mainAxisSpacing: AppSpacing.cardGap,
        childAspectRatio: 0.82,
      ),
      itemCount: categories.length,
      itemBuilder: (_, i) => FadeInItem(
        index: i,
        child: _CategoryTile(
          item: categories[i],
          tint: _tint(categories[i]),
          fg: _fg(categories[i]),
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.item,
    required this.tint,
    required this.fg,
  });
  final CategoryItem item;
  final Color tint;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CategoryProductsScreen(category: item),
        ),
      ),
      child: Column(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Center(
                child: Text(
                  item.nameAr.isNotEmpty ? item.nameAr[0] : '؟',
                  style: TextStyle(
                    fontSize: 32,
                    color: fg,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item.nameAr,
            style: GoogleFonts.cairo(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.ink2,
              height: 1.2,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (item.count > 0) ...[
            const SizedBox(height: 2),
            Text(
              '${MoneyFormatter.arn(item.count)} ${Ar.products}',
              style: AppTypography.metaXs,
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}

// ── Category products screen (pushed on tap) ──────────────────────────────────

class CategoryProductsScreen extends ConsumerWidget {
  const CategoryProductsScreen({super.key, required this.category});
  final CategoryItem category;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(_categoryProductsProvider(category.id));

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        centerTitle: false,
        leading: PressScale(
          onTap: () => Navigator.of(context).pop(),
          child: const Icon(
            Icons.arrow_forward_ios_rounded,
            color: AppColors.ink,
            size: 18,
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(category.nameAr, style: AppTypography.h1),
            if (category.count > 0)
              Text(
                '${MoneyFormatter.arn(category.count)} ${Ar.products}',
                style: AppTypography.metaXs,
              ),
          ],
        ),
        actions: [
          IconBtn(
            icon: Icons.search_rounded,
            onTap: () => Navigator.of(context).pushNamed('/search'),
          ),
        ],
      ),
      body: async.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(AppSpacing.screenH),
          child: ShimmerGrid(count: 6),
        ),
        error: (e, st) => AppErrorState(
          message: Ar.networkErrorSub,
          onRetry: () => ref.invalidate(_categoryProductsProvider(category.id)),
        ),
        data: (products) => products.isEmpty
            ? AppEmptyState(
                emoji: '📦',
                title: Ar.merchantNoProducts,
                subtitle: Ar.merchantNoProductsSub,
              )
            : _ProductGrid(products: products),
      ),
    );
  }
}

class _ProductGrid extends ConsumerWidget {
  const _ProductGrid({required this.products});
  final List<ProductModel> products;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GridView.builder(
      padding: const EdgeInsets.all(AppSpacing.screenH),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: AppSpacing.cardGap,
        mainAxisSpacing: AppSpacing.cardGap,
        childAspectRatio: 0.72,
      ),
      itemCount: products.length,
      itemBuilder: (_, i) => FadeInItem(
        index: i,
        child: _ProductCard(product: products[i]),
      ),
    );
  }
}

class _ProductCard extends ConsumerWidget {
  const _ProductCard({required this.product});
  final ProductModel product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qty = ref.watch(
      cartProvider.select((m) => m[product.id]?.quantity ?? 0),
    );
    final cart = ref.read(cartProvider.notifier);

    return PressScale(
      onTap: () => Navigator.of(context).pushNamed(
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
                  child: _ProductImage(url: product.imageUrl, height: 110),
                ),
                if ((product.discount ?? 0) > 0)
                  Positioned(
                    top: 7, right: 7,
                    child: ProductBadge.discount(percent: product.discount!),
                  )
                else if (product.isNew)
                  Positioned(
                    top: 7, right: 7,
                    child: ProductBadge.isNew(),
                  ),
                if (!product.inStock)
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppRadius.card),
                      ),
                      child: Container(
                        color: Colors.white.withValues(alpha: 0.72),
                        child: Center(
                          child: Text(
                            Ar.outOfStock,
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.red,
                            ),
                          ),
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
                    Text(
                      product.nameAr,
                      style: AppTypography.cardTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            MoneyFormatter.fmtIQDFull(
                              product.effectivePrice.round(),
                            ),
                            style: AppTypography.monoPrice,
                          ),
                        ),
                        if (product.inStock)
                          _AddBtn(
                            qty: qty,
                            onAdd: () => cart.add(product),
                            onDecrement: () => cart.add(product, delta: -1),
                            onIncrement: () => cart.add(product),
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

class _AddBtn extends StatelessWidget {
  const _AddBtn({
    required this.qty,
    required this.onAdd,
    required this.onDecrement,
    required this.onIncrement,
  });
  final int qty;
  final VoidCallback onAdd;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    if (qty > 0) {
      return QtyStepper(
        qty: qty,
        onDecrement: onDecrement,
        onIncrement: onIncrement,
        size: QtyStepperSize.sm,
      );
    }
    return PressScale(
      onTap: onAdd,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: AppColors.brand,
          borderRadius: BorderRadius.circular(AppRadius.btn),
        ),
        child: const Icon(Icons.add, size: 18, color: Colors.white),
      ),
    );
  }
}

// ── Shared image ──────────────────────────────────────────────────────────────

class _ProductImage extends StatelessWidget {
  const _ProductImage({this.url, required this.height});
  final String? url;
  final double height;

  @override
  Widget build(BuildContext context) {
    final u = url;
    if (u != null && u.isNotEmpty) {
      return Image.network(
        u,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (ctx2, err2, st2) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() => Container(
        height: height,
        width: double.infinity,
        color: AppColors.surface3,
        child: const Center(
          child: Text('📦', style: TextStyle(fontSize: 28)),
        ),
      );
}
