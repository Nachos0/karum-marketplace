import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../home/home_providers.dart';

// ── Models ────────────────────────────────────────────────────────────────────

class MerchantReview {
  final String id;
  final String reviewerName;
  final double rating;
  final String? comment;
  final String createdAt;

  const MerchantReview({
    required this.id,
    required this.reviewerName,
    required this.rating,
    this.comment,
    required this.createdAt,
  });

  factory MerchantReview.fromJson(Map<String, dynamic> j) => MerchantReview(
        id: j['id']?.toString() ?? '',
        reviewerName: j['reviewerName'] as String? ?? '',
        rating: (j['rating'] as num?)?.toDouble() ?? 0.0,
        comment: j['comment'] as String?,
        createdAt: j['createdAt'] as String? ?? '',
      );
}

class MerchantDetail {
  final String id;
  final String name;
  final String? logoUrl;
  final String? coverUrl;
  final double rating;
  final int reviewCount;
  final int deliveryDays;
  final int minOrderIQD;
  final int? freeDeliveryAt;
  final int? deliveryFeeIQD;
  final String? tintHex;
  final bool isVerified;
  final bool isPremier;
  final String? descriptionAr;
  final String? city;
  final String? phone;
  final String? whatsapp;

  const MerchantDetail({
    required this.id,
    required this.name,
    this.logoUrl,
    this.coverUrl,
    required this.rating,
    required this.reviewCount,
    required this.deliveryDays,
    required this.minOrderIQD,
    this.freeDeliveryAt,
    this.deliveryFeeIQD,
    this.tintHex,
    this.isVerified = false,
    this.isPremier = false,
    this.descriptionAr,
    this.city,
    this.phone,
    this.whatsapp,
  });

  factory MerchantDetail.fromJson(Map<String, dynamic> j) => MerchantDetail(
        id: j['id']?.toString() ?? '',
        name: j['storeName'] as String? ?? j['name'] as String? ?? '',
        logoUrl: j['logoUrl'] as String?,
        coverUrl: j['coverUrl'] as String?,
        rating: (j['rating'] as num?)?.toDouble() ?? 0.0,
        reviewCount: (j['reviewCount'] as num?)?.toInt() ?? 0,
        deliveryDays: (j['deliveryDays'] as num?)?.toInt() ?? 1,
        minOrderIQD: (j['minOrderAmount'] as num?)?.toInt() ?? 0,
        freeDeliveryAt: (j['freeDeliveryAt'] as num?)?.toInt(),
        deliveryFeeIQD: (j['deliveryFee'] as num?)?.toInt(),
        tintHex: j['tintHex'] as String? ?? j['color'] as String?,
        isVerified: j['isVerified'] as bool? ?? false,
        isPremier: j['isPremier'] as bool? ?? false,
        descriptionAr: j['descriptionAr'] as String? ??
            j['description'] as String?,
        city: j['city'] as String?,
        phone: j['phone'] as String?,
        whatsapp: j['whatsapp'] as String?,
      );

  Color get tintColor {
    final hex = tintHex;
    if (hex == null || hex.isEmpty) return AppColors.brand;
    try {
      return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return AppColors.brand;
    }
  }
}

// ── Providers ─────────────────────────────────────────────────────────────────

final merchantDetailProvider =
    FutureProvider.family<MerchantDetail, String>((ref, id) async {
  final raw = await apiGet(ApiEndpoints.merchant(id));
  final data = raw['data'] as Map<String, dynamic>?;
  if (data == null) throw Exception('no data');
  return MerchantDetail.fromJson(data);
});

final merchantProductsProvider =
    FutureProvider.family<List<ProductItem>, String>((ref, id) async {
  try {
    final raw = await apiGet(ApiEndpoints.merchantProducts(id),
        params: {'pageSize': '40'});
    final list = raw['data'] as List? ?? [];
    return list
        .map((e) => ProductItem.fromJson(e as Map<String, dynamic>))
        .toList();
  } catch (_) {
    return [];
  }
});

final merchantReviewsProvider =
    FutureProvider.family<List<MerchantReview>, String>((ref, id) async {
  try {
    final raw = await apiGet(
      '${ApiEndpoints.merchant(id)}/reviews',
      params: {'pageSize': '20'},
    );
    final list = raw['data'] as List? ?? [];
    return list
        .map((e) => MerchantReview.fromJson(e as Map<String, dynamic>))
        .toList();
  } catch (_) {
    return [];
  }
});

// ── Screen ────────────────────────────────────────────────────────────────────

class MerchantScreen extends ConsumerWidget {
  final String merchantId;
  const MerchantScreen({super.key, required this.merchantId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(merchantDetailProvider(merchantId));

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: detailAsync.when(
        loading: () => _Skeleton(merchantId: merchantId),
        error: (err, st) => _ErrorState(
          onRetry: () =>
              ref.invalidate(merchantDetailProvider(merchantId)),
        ),
        data: (merchant) => _Body(merchant: merchant),
      ),
    );
  }
}

// ── Body ──────────────────────────────────────────────────────────────────────

class _Body extends ConsumerStatefulWidget {
  final MerchantDetail merchant;
  const _Body({required this.merchant});

  @override
  ConsumerState<_Body> createState() => _BodyState();
}

class _BodyState extends ConsumerState<_Body>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  MerchantDetail get m => widget.merchant;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NestedScrollView(
      headerSliverBuilder: (ctx, inner) => [
        _HeroSliver(merchant: m, tabCtrl: _tabCtrl),
      ],
      body: TabBarView(
        controller: _tabCtrl,
        children: [
          _ProductsTab(merchantId: m.id),
          _AboutTab(merchant: m),
          _ReviewsTab(merchantId: m.id),
        ],
      ),
    );
  }
}

// ── Hero sliver ───────────────────────────────────────────────────────────────

class _HeroSliver extends StatelessWidget {
  const _HeroSliver({required this.merchant, required this.tabCtrl});
  final MerchantDetail merchant;
  final TabController tabCtrl;

  @override
  Widget build(BuildContext context) {
    final tint = merchant.tintColor;

    return SliverAppBar(
      expandedHeight: 250,
      pinned: true,
      backgroundColor: AppColors.surface,
      leading: PressScale(
        onTap: () => Navigator.of(context).pop(),
        child: const Icon(Icons.arrow_forward_ios_rounded,
            color: AppColors.ink, size: 18),
      ),
      actions: [
        PressScale(
          onTap: () => HapticFeedback.selectionClick(),
          child: const Padding(
            padding: EdgeInsets.only(left: AppSpacing.md),
            child: Icon(Icons.share_outlined, color: AppColors.ink, size: 22),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: Column(
          children: [
            // Cover
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  height: 120,
                  width: double.infinity,
                  color: tint.withValues(alpha: 0.15),
                  child: merchant.coverUrl != null
                      ? Image.network(
                          merchant.coverUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (c, e, s) => const SizedBox.shrink(),
                        )
                      : null,
                ),
                Positioned(
                  bottom: -28,
                  right: AppSpacing.screenH,
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.line, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.ink.withValues(alpha: 0.08),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: merchant.logoUrl != null
                          ? Image.network(merchant.logoUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (c, e, s) =>
                                  _LogoPlaceholder(name: merchant.name))
                          : _LogoPlaceholder(name: merchant.name),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 36),
            // Name + badges + stats
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: AppSpacing.screenH),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(merchant.name,
                            style: AppTypography.h1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                      ),
                      if (merchant.isPremier)
                        _Badge(Ar.premierBadge, AppColors.amber, Colors.white)
                      else if (merchant.isVerified)
                        _Badge(
                            Ar.verifiedMerchant, AppColors.brand, Colors.white),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          size: 13, color: AppColors.amber),
                      const SizedBox(width: 3),
                      Text(
                        MoneyFormatter.arn(
                            merchant.rating.toStringAsFixed(1)),
                        style: AppTypography.mono(
                            fontSize: 12, color: AppColors.ink2),
                      ),
                      Text(
                        ' (${MoneyFormatter.arn(merchant.reviewCount)} ${Ar.reviewsCount})',
                        style: AppTypography.metaSm
                            .copyWith(color: AppColors.ink3),
                      ),
                      const Spacer(),
                      const Icon(Icons.schedule_rounded,
                          size: 13, color: AppColors.ink3),
                      const SizedBox(width: 3),
                      Text(
                        '${MoneyFormatter.arn(merchant.deliveryDays)} ${Ar.dayUnit}',
                        style: AppTypography.metaSm
                            .copyWith(color: AppColors.ink3),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      _InfoChip(
                        label: Ar.minOrderLabel,
                        value: MoneyFormatter.fmtIQDShort(merchant.minOrderIQD),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      if (merchant.freeDeliveryAt != null)
                        _InfoChip(
                          label: Ar.freeDeliveryAt,
                          value: MoneyFormatter.fmtIQDShort(
                              merchant.freeDeliveryAt!),
                          tint: AppColors.greenSoft,
                          fg: AppColors.green,
                        )
                      else if (merchant.deliveryFeeIQD != null)
                        _InfoChip(
                          label: Ar.deliveryFeeLabel,
                          value: MoneyFormatter.fmtIQDFull(
                              merchant.deliveryFeeIQD!),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottom: TabBar(
        controller: tabCtrl,
        labelStyle:
            GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w700),
        unselectedLabelStyle:
            GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.w500),
        labelColor: AppColors.brand,
        unselectedLabelColor: AppColors.ink3,
        indicatorColor: AppColors.brand,
        indicatorWeight: 2.5,
        tabs: const [
          Tab(text: Ar.tabItems),
          Tab(text: Ar.tabAbout),
          Tab(text: Ar.tabReviews),
        ],
      ),
    );
  }
}

// ── Products tab ──────────────────────────────────────────────────────────────

class _ProductsTab extends ConsumerWidget {
  final String merchantId;
  const _ProductsTab({required this.merchantId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(merchantProductsProvider(merchantId));

    return productsAsync.when(
      loading: () => Padding(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenH, AppSpacing.md, AppSpacing.screenH, 0),
        child: ShimmerGrid(count: 6),
      ),
      error: (err, st) => AppErrorState(
        message: Ar.networkErrorSub,
        onRetry: () =>
            ref.invalidate(merchantProductsProvider(merchantId)),
      ),
      data: (products) => products.isEmpty
          ? const AppEmptyState(
              emoji: '📦',
              title: Ar.merchantNoProducts,
              subtitle: Ar.merchantNoProductsSub,
            )
          : GridView.builder(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenH, AppSpacing.md,
                  AppSpacing.screenH, 100),
              itemCount: products.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: AppSpacing.cardGap,
                mainAxisSpacing: AppSpacing.cardGap,
                childAspectRatio: 0.72,
              ),
              itemBuilder: (_, i) => FadeInItem(
                index: i,
                child: _ProductCard(product: products[i]),
              ),
            ),
    );
  }
}

// ── About tab ─────────────────────────────────────────────────────────────────

class _AboutTab extends StatelessWidget {
  final MerchantDetail merchant;
  const _AboutTab({required this.merchant});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenH, AppSpacing.sectionGap,
          AppSpacing.screenH, 100),
      children: [
        if (merchant.descriptionAr != null &&
            merchant.descriptionAr!.isNotEmpty) ...[
          Text(Ar.merchantAboutLabel, style: AppTypography.sectionTitle),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(color: AppColors.line),
            ),
            child: Text(merchant.descriptionAr!,
                style: AppTypography.body.copyWith(color: AppColors.ink2),
                textAlign: TextAlign.right),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        Text(Ar.settingsAccount, style: AppTypography.sectionTitle),
        const SizedBox(height: AppSpacing.sm),
        _InfoCard(children: [
          if (merchant.city != null && merchant.city!.isNotEmpty)
            _InfoRow(
              icon: Icons.location_on_outlined,
              label: Ar.merchantCityLabel,
              value: merchant.city!,
            ),
          if (merchant.phone != null && merchant.phone!.isNotEmpty) ...[
            const _CardDivider(),
            _InfoRow(
              icon: Icons.phone_outlined,
              label: Ar.merchantPhoneLabel,
              value: merchant.phone!,
            ),
          ],
          const _CardDivider(),
          _InfoRow(
            icon: Icons.schedule_rounded,
            label: Ar.deliveryLabel,
            value:
                '${MoneyFormatter.arn(merchant.deliveryDays)} ${Ar.dayUnit}',
          ),
          const _CardDivider(),
          _InfoRow(
            icon: Icons.shopping_bag_outlined,
            label: Ar.minOrderLabel,
            value: MoneyFormatter.fmtIQDFull(merchant.minOrderIQD),
          ),
          if (merchant.freeDeliveryAt != null) ...[
            const _CardDivider(),
            _InfoRow(
              icon: Icons.local_shipping_outlined,
              label: Ar.freeDeliveryAt,
              value: MoneyFormatter.fmtIQDFull(merchant.freeDeliveryAt!),
              valueColor: AppColors.green,
            ),
          ],
        ]),
        if (merchant.whatsapp != null &&
            merchant.whatsapp!.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          PressScale(
            onTap: () {},
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md12, vertical: AppSpacing.md),
              decoration: BoxDecoration(
                color: const Color(0xFF25D366).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.card),
                border: Border.all(
                    color:
                        const Color(0xFF25D366).withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.chat_outlined,
                      color: Color(0xFF25D366), size: 22),
                  const SizedBox(width: AppSpacing.md),
                  Text(Ar.merchantWhatsapp,
                      style: AppTypography.bodyMd
                          .copyWith(color: const Color(0xFF25D366))),
                  const Spacer(),
                  const Icon(Icons.chevron_left_rounded,
                      color: Color(0xFF25D366), size: 20),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ── Reviews tab ───────────────────────────────────────────────────────────────

class _ReviewsTab extends ConsumerWidget {
  final String merchantId;
  const _ReviewsTab({required this.merchantId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(merchantReviewsProvider(merchantId));

    return reviewsAsync.when(
      loading: () => ListView.separated(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenH, AppSpacing.md, AppSpacing.screenH, 100),
        itemCount: 4,
        separatorBuilder: (_, i) =>
            const SizedBox(height: AppSpacing.cardGap),
        itemBuilder: (_, i) => KarumShimmer(
          width: double.infinity,
          height: 80,
          borderRadius: AppRadius.card,
        ),
      ),
      error: (err, st) => AppErrorState(
        message: Ar.networkErrorSub,
        onRetry: () =>
            ref.invalidate(merchantReviewsProvider(merchantId)),
      ),
      data: (reviews) => reviews.isEmpty
          ? const AppEmptyState(
              emoji: '⭐',
              title: Ar.merchantNoReviews,
              subtitle: Ar.merchantNoReviewsSub,
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenH, AppSpacing.md,
                  AppSpacing.screenH, 100),
              itemCount: reviews.length,
              separatorBuilder: (_, i) =>
                  const SizedBox(height: AppSpacing.cardGap),
              itemBuilder: (_, i) => FadeInItem(
                index: i,
                child: _ReviewCard(review: reviews[i]),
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
      onTap: () => Navigator.of(context)
          .pushNamed('/product', arguments: {'productId': product.id}),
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
                      top: 7,
                      right: 7,
                      child: ProductBadge.discount(percent: product.discountPct!))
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
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.red)),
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
                    Text(product.nameAr,
                        style: AppTypography.cardTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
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
                              width: 30,
                              height: 30,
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

// ── Review card ───────────────────────────────────────────────────────────────

class _ReviewCard extends StatelessWidget {
  final MerchantReview review;
  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.brand.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    review.reviewerName.isNotEmpty
                        ? review.reviewerName[0]
                        : '؟',
                    style: GoogleFonts.cairo(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.brand),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(review.reviewerName,
                    style: AppTypography.bodyMd,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ),
              Row(
                children: List.generate(
                  5,
                  (i) => Icon(
                    i < review.rating.round()
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    size: 14,
                    color: AppColors.amber,
                  ),
                ),
              ),
            ],
          ),
          if (review.comment != null && review.comment!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(review.comment!,
                style: AppTypography.bodySm.copyWith(color: AppColors.ink2)),
          ],
        ],
      ),
    );
  }
}

// ── Skeleton ──────────────────────────────────────────────────────────────────

class _Skeleton extends StatelessWidget {
  final String merchantId;
  const _Skeleton({required this.merchantId});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 250,
          pinned: true,
          backgroundColor: AppColors.surface,
          leading: PressScale(
            onTap: () => Navigator.of(context).pop(),
            child: const Icon(Icons.arrow_forward_ios_rounded,
                color: AppColors.ink, size: 18),
          ),
          flexibleSpace: FlexibleSpaceBar(
            background: Column(
              children: [
                KarumShimmer(
                    width: double.infinity, height: 120, borderRadius: 0),
                const SizedBox(height: 36),
                Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenH),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      KarumShimmer(
                          width: 180,
                          height: 22,
                          borderRadius: AppRadius.tag),
                      const SizedBox(height: AppSpacing.sm),
                      KarumShimmer(
                          width: 120,
                          height: 14,
                          borderRadius: AppRadius.tag),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenH, AppSpacing.md, AppSpacing.screenH, 0),
          sliver: SliverToBoxAdapter(child: ShimmerGrid(count: 6)),
        ),
      ],
    );
  }
}

// ── Error state ───────────────────────────────────────────────────────────────

class _ErrorState extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorState({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: PressScale(
          onTap: () => Navigator.of(context).pop(),
          child: const Icon(Icons.arrow_forward_ios_rounded,
              color: AppColors.ink, size: 18),
        ),
      ),
      body: AppErrorState(
        message: Ar.networkErrorSub,
        onRetry: onRetry,
      ),
    );
  }
}

// ── Shared widgets ────────────────────────────────────────────────────────────

class _Badge extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  const _Badge(this.label, this.bg, this.fg);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Text(label,
          style: GoogleFonts.cairo(
              fontSize: 10, fontWeight: FontWeight.w800, color: fg)),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final String value;
  final Color? tint;
  final Color? fg;
  const _InfoChip(
      {required this.label, required this.value, this.tint, this.fg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md10, vertical: 5),
      decoration: BoxDecoration(
        color: tint ?? AppColors.surface3,
        borderRadius: BorderRadius.circular(AppRadius.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label,
              style:
                  AppTypography.metaSm.copyWith(color: fg ?? AppColors.ink3)),
          const SizedBox(width: 4),
          Text(value,
              style: AppTypography.mono(
                  fontSize: 11, color: fg ?? AppColors.ink2)),
        ],
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final List<Widget> children;
  const _InfoCard({required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  const _InfoRow(
      {required this.icon,
      required this.label,
      required this.value,
      this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md12, vertical: AppSpacing.md),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.ink3),
          const SizedBox(width: AppSpacing.md),
          Text(label,
              style: AppTypography.bodySm.copyWith(color: AppColors.ink3)),
          const Spacer(),
          Text(value,
              style: AppTypography.bodyMd
                  .copyWith(color: valueColor ?? AppColors.ink)),
        ],
      ),
    );
  }
}

class _CardDivider extends StatelessWidget {
  const _CardDivider();
  @override
  Widget build(BuildContext context) =>
      const Divider(height: 0, indent: 46, color: AppColors.line);
}

class _LogoPlaceholder extends StatelessWidget {
  final String name;
  const _LogoPlaceholder({required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface3,
      child: Center(
        child: Text(
          name.isNotEmpty ? name[0] : '؟',
          style: GoogleFonts.cairo(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.ink3),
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
          height: height,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (c, e, s) => _ph());
    }
    return _ph();
  }

  Widget _ph() => Container(
        height: height,
        width: double.infinity,
        color: AppColors.surface3,
        child: const Center(
            child: Text('📦', style: TextStyle(fontSize: 26))),
      );
}
