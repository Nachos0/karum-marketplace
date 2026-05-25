import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/config/runtime_config.dart';
import '../data/repository.dart';
import '../data/api_models.dart';
import '../providers/api_providers.dart';
import '../theme.dart';
import '../widgets/item_card.dart';
import '../widgets/merchant_card.dart';
import '../widgets/category_tile.dart';
import '../widgets/section_header.dart';
import '../widgets/fade_slide_in.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeFeed = ref.watch(homeFeedProvider);
    final catsAsync = ref.watch(categoriesProvider);

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            _HomeHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Search bar
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 60),
                      child: GestureDetector(
                        onTap: () => context.push('/search'),
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            border: Border.all(color: AppTheme.line),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              const SizedBox(width: 12),
                              const Icon(
                                Icons.search,
                                size: 16,
                                color: AppTheme.ink3,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'ابحث عن منتج، علامة، موزّع…',
                                  style: AppTheme.cairo(
                                    fontSize: 13,
                                    color: AppTheme.ink3,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.mic_outlined,
                                size: 15,
                                color: AppTheme.ink3,
                              ),
                              Container(
                                width: 1,
                                height: 16,
                                color: AppTheme.line,
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                              ),
                              const Icon(
                                Icons.qr_code_scanner,
                                size: 15,
                                color: AppTheme.ink3,
                              ),
                              const SizedBox(width: 12),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Hero carousel
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 100),
                      child: homeFeed.when(
                        data: (feed) =>
                            _HeroCarousel(banners: feed.bannerSlides),
                        loading: () => _HeroCarousel(banners: null),
                        error: (_, __) => _HeroCarousel(banners: null),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Quick categories
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 140),
                      child: SectionHeader(
                        title: 'تسوّق حسب الفئة',
                        action: 'الكل',
                        onAction: () => context.go('/categories'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 170),
                      child: catsAsync.when(
                        data: (cats) => SizedBox(
                          height: 108,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: cats.length > 8 ? 8 : cats.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 8),
                            itemBuilder: (context, i) =>
                                CategoryTile(cat: cats[i].toCategory()),
                          ),
                        ),
                        loading: () =>
                            _SkeletonRow(count: 6, width: 78, height: 108),
                        error: (_, __) =>
                            _SkeletonRow(count: 6, width: 78, height: 108),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Flash deals (location-filtered from home feed)
                    homeFeed.when(
                      data: (feed) {
                        final deals = feed.activePromotions.take(4).toList();
                        if (deals.isEmpty) return const SizedBox.shrink();
                        return FadeSlideIn(
                          delay: const Duration(milliseconds: 220),
                          child: _FlashDeals(apiProducts: deals),
                        );
                      },
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                    ),
                    homeFeed.when(
                      data: (feed) => feed.activePromotions.isNotEmpty
                          ? const SizedBox(height: 16)
                          : const SizedBox.shrink(),
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                    ),

                    // Reorder widget
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 260),
                      child: _ReorderWidget(),
                    ),
                    const SizedBox(height: 16),

                    homeFeed.when(
                      data: (feed) {
                        if (feed.topSellers.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SectionHeader(
                              title: 'الأكثر طلباً هذا الأسبوع',
                              action: 'الكل',
                              onAction: () => context.push('/categories'),
                            ),
                            const SizedBox(height: 10),
                            _HorizontalCards(apiProducts: feed.topSellers),
                            const SizedBox(height: 16),
                          ],
                        );
                      },
                      loading: () =>
                          _SkeletonRow(count: 4, width: 140, height: 240),
                      error: (_, __) => const SizedBox.shrink(),
                    ),

                    homeFeed.when(
                      data: (feed) {
                        if (feed.featuredMerchants.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SectionHeader(
                              title: 'موزّعون مميزون',
                              sub: 'موثّقون رسمياً ومضمونون',
                              action: 'الكل',
                              onAction: () => context.push('/merchants'),
                            ),
                            const SizedBox(height: 10),
                            Column(
                              children: feed.featuredMerchants
                                  .map(
                                    (m) => Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: MerchantCard(
                                        merchant: m.toMerchant(),
                                      ),
                                    ),
                                  )
                                  .toList(),
                            ),
                            const SizedBox(height: 6),
                          ],
                        );
                      },
                      loading: () => Column(
                        children: List.generate(
                          2,
                          (_) => const Padding(
                            padding: EdgeInsets.only(bottom: 10),
                            child: _SkeletonBox(height: 100),
                          ),
                        ),
                      ),
                      error: (_, __) => const SizedBox.shrink(),
                    ),

                    homeFeed.when(
                      data: (feed) {
                        final products = feed.newArrivals.take(6).toList();
                        if (products.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SectionHeader(title: 'منتجات جديدة', action: 'الكل'),
                            const SizedBox(height: 10),
                            _HorizontalCards(apiProducts: products),
                            const SizedBox(height: 16),
                          ],
                        );
                      },
                      loading: () =>
                          _SkeletonRow(count: 4, width: 140, height: 240),
                      error: (_, __) => const SizedBox.shrink(),
                    ),

                    // Invite card
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        border: Border.all(
                          color: AppTheme.line,
                          style: BorderStyle.none,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppTheme.brandTint,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.card_giftcard,
                              size: 18,
                              color: AppTheme.brand,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ادعُ صديقاً، اربح ١٠ آلاف',
                                  style: AppTheme.cairo(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'لكل تاجر يسجّل ويطلب لأول مرة',
                                  style: AppTheme.cairo(
                                    fontSize: 10.5,
                                    color: AppTheme.ink3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'ادعُ',
                                style: AppTheme.cairo(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.brand,
                                ),
                              ),
                              const Icon(
                                Icons.arrow_back_ios,
                                size: 11,
                                color: AppTheme.brand,
                              ),
                            ],
                          ),
                        ],
                      ),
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

class _HomeHeader extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final retailer = ref.watch(retailerMeProvider);
    final city = retailer.valueOrNull?.city?.trim().isNotEmpty == true
        ? retailer.valueOrNull!.city!.trim()
        : 'حدد عنوانك';
    final notifCount = ref.watch(notificationCountProvider).valueOrNull ?? 0;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      color: AppTheme.bg,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 10,
                      color: AppTheme.ink3,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'التوصيل إلى',
                      style: AppTheme.cairo(
                        fontSize: 10.5,
                        color: AppTheme.ink3,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Icon(
                      Icons.expand_more,
                      size: 11,
                      color: AppTheme.ink3,
                    ),
                  ],
                ),
                const SizedBox(height: 1),
                Text(
                  city,
                  style: AppTheme.cairo(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
          _IconBtn(
            onTap: () => context.push('/notifications'),
            badge: notifCount > 0 ? notifCount : null,
            child: const Icon(
              Icons.notifications_outlined,
              size: 17,
              color: AppTheme.ink,
            ),
          ),
          const SizedBox(width: 8),
          _IconBtn(
            onTap: () => context.go('/account'),
            child: const Icon(
              Icons.person_outline,
              size: 17,
              color: AppTheme.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  final int? badge;

  const _IconBtn({required this.child, required this.onTap, this.badge});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.surface,
              border: Border.all(color: AppTheme.line),
              borderRadius: BorderRadius.circular(36 / 2.7),
            ),
            child: Center(child: child),
          ),
          if (badge != null)
            Positioned(
              top: -3,
              right: -3,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 1.5,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.brand,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppTheme.bg, width: 2),
                ),
                child: Text(
                  arnFormat(badge!),
                  style: AppTheme.mono(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ActiveOrderWidget extends ConsumerStatefulWidget {
  @override
  ConsumerState<_ActiveOrderWidget> createState() => _ActiveOrderWidgetState();
}

class _ActiveOrderWidgetState extends ConsumerState<_ActiveOrderWidget> {
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    // Poll for order status changes every 30 seconds
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) {
        ref.invalidate(activeOrdersProvider);
        ref.invalidate(ordersProvider);
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'accepted':
        return 'تم القبول';
      case 'preparing':
        return 'قيد التجهيز';
      case 'outfordelivery':
        return 'في الطريق';
      default:
        return 'بانتظار التأكيد';
    }
  }

  double _progressFor(String status) {
    switch (status.toLowerCase()) {
      case 'accepted':
        return 0.25;
      case 'preparing':
        return 0.55;
      case 'outfordelivery':
        return 0.85;
      default:
        return 0.1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(ordersProvider);
    final allOrders = ordersAsync.valueOrNull ?? [];
    final activeOrders = allOrders.where((o) {
      final s = o.status.toLowerCase();
      return s == 'pending' ||
          s == 'accepted' ||
          s == 'preparing' ||
          s == 'outfordelivery';
    }).toList();

    if (ordersAsync.isLoading && allOrders.isEmpty)
      return const SizedBox.shrink();
    if (activeOrders.isEmpty) return const SizedBox.shrink();

    final order = activeOrders.first;
    return GestureDetector(
      onTap: () => _showActiveOrdersSheet(context, activeOrders),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.ink,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Center(
                        child: Icon(
                          Icons.local_shipping_outlined,
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                      Positioned(
                        top: -2,
                        right: -2,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: AppTheme.green,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppTheme.ink, width: 2),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            '${arnFormat(activeOrders.length)} طلبات قيد التنفيذ',
                            style: AppTheme.cairo(
                              fontSize: 12.5,
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              _statusLabel(order.status),
                              style: AppTheme.cairo(
                                fontSize: 9.5,
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '#${order.orderNumber} · ${order.merchantName}',
                        style: AppTheme.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'اضغط لعرض القائمة الكاملة',
                        style: AppTheme.cairo(
                          fontSize: 11,
                          color: Colors.white.withValues(alpha: 0.8),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_back_ios, size: 14, color: Colors.white),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                value: _progressFor(order.status),
                backgroundColor: Colors.white.withValues(alpha: 0.12),
                valueColor: const AlwaysStoppedAnimation(AppTheme.brand),
                minHeight: 5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showActiveOrdersSheet(
    BuildContext context,
    List<ApiOrder> activeOrders,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
          itemCount: activeOrders.length + 1,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (ctx, i) {
            if (i == 0) {
              return Container(
                padding: const EdgeInsets.fromLTRB(2, 2, 2, 6),
                child: Text(
                  'الطلبات قيد التنفيذ (${arnFormat(activeOrders.length)})',
                  style: AppTheme.cairo(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              );
            }
            final o = activeOrders[i - 1];
            return GestureDetector(
              onTap: () {
                Navigator.of(ctx).pop();
                context.push('/order/${o.id}');
              },
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.bg,
                  border: Border.all(color: AppTheme.line),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '#${o.orderNumber}',
                            style: AppTheme.mono(
                              fontSize: 10.5,
                              color: AppTheme.ink3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            o.merchantName,
                            style: AppTheme.cairo(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _statusLabel(o.status),
                            style: AppTheme.cairo(
                              fontSize: 10.5,
                              color: AppTheme.brand,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      fmtIQD(o.finalTotalIQD),
                      style: AppTheme.mono(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HeroCarousel extends StatefulWidget {
  final List<ApiBanner>? banners;
  const _HeroCarousel({this.banners});
  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  late final PageController _pageCtrl;
  int _idx = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController(initialPage: 1000);
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageCtrl.dispose();
    super.dispose();
  }

  Color _hexColor(String hex) {
    try {
      return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return const Color(0xFFB85A2C);
    }
  }

  @override
  Widget build(BuildContext context) {
    final useApiBanners = widget.banners != null && widget.banners!.isNotEmpty;
    final useDemoBanners = !useApiBanners && RuntimeConfig.isDemoMode;
    if (!useApiBanners && !useDemoBanners) {
      return Container(
        height: 160,
        decoration: BoxDecoration(
          color: AppTheme.surface2,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Center(
          child: Text(
            'لا توجد عروض متاحة حالياً',
            style: AppTheme.cairo(fontSize: 12, color: AppTheme.ink3),
          ),
        ),
      );
    }
    final bannerCount = useApiBanners ? widget.banners!.length : BANNERS.length;
    return Column(
      children: [
        SizedBox(
          height: 160,
          child: PageView.builder(
            controller: _pageCtrl,
            onPageChanged: (p) => setState(() => _idx = p % bannerCount),
            itemBuilder: (context, page) {
              final idx = page % bannerCount;
              final String eyebrow, title, sub, cta, icon;
              final List<Color> gradColors;
              if (useApiBanners) {
                final b = widget.banners![idx];
                eyebrow = b.eyebrow;
                title = b.title;
                sub = b.sub;
                cta = b.cta;
                icon = b.icon;
                final c = _hexColor(b.bg);
                gradColors = [
                  c,
                  Color.fromARGB(
                    255,
                    (c.red * 0.6).round(),
                    (c.green * 0.6).round(),
                    (c.blue * 0.6).round(),
                  ),
                ];
              } else {
                final b = BANNERS[idx];
                eyebrow = b.eyebrow;
                title = b.title;
                sub = b.sub;
                cta = b.cta;
                icon = b.icon;
                gradColors = b.gradientColors;
              }
              final b = (
                eyebrow: eyebrow,
                title: title,
                sub: sub,
                cta: cta,
                icon: icon,
                gradColors: gradColors,
              );
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: b.gradColors,
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      Positioned(
                        right: -30,
                        top: -30,
                        child: Container(
                          width: 160,
                          height: 160,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 10,
                        bottom: -10,
                        child: Text(
                          b.icon,
                          style: TextStyle(
                            fontSize: 100,
                            color: Colors.white.withValues(alpha: 0.15),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 18, 110, 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              b.eyebrow,
                              style: AppTheme.mono(
                                fontSize: 9.5,
                                color: Colors.white.withValues(alpha: 0.8),
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              b.title,
                              maxLines: 2,
                              style: AppTheme.cairo(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                letterSpacing: -0.3,
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              b.sub,
                              style: AppTheme.cairo(
                                fontSize: 10.5,
                                color: Colors.white.withValues(alpha: 0.82),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 13,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    b.cta,
                                    style: AppTheme.cairo(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.ink,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  const Icon(
                                    Icons.arrow_back_ios,
                                    size: 10,
                                    color: AppTheme.ink,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(bannerCount, (i) {
            final isActive = i == _idx % bannerCount;
            return GestureDetector(
              onTap: () {
                final current = _pageCtrl.page!.round();
                final currentMod = current % bannerCount;
                final diff = i - currentMod;
                _pageCtrl.animateToPage(
                  current + diff,
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeInOut,
                );
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: isActive ? 18 : 5,
                height: 5,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color: isActive ? AppTheme.brand : AppTheme.line,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}

class _InsightStrip extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(retailerStatsProvider).valueOrNull;
    return Row(
      children: [
        Expanded(
          child: _MicroStat(
            icon: Icons.store_outlined,
            eyebrow: 'هذا الشهر',
            value: '${arnFormat(stats?.thisMonthOrders ?? 0)} طلبات',
            sub: stats?.thisMonthOrdersTrend ?? 'جاري التحميل',
            tint: AppTheme.greenSoft,
            tintFg: AppTheme.green,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _MicroStat(
            icon: Icons.emoji_events_outlined,
            eyebrow: 'نقاط الولاء',
            value: arnFormat(stats?.totalPointsBalance ?? 0),
            sub: stats?.loyaltyTier ?? 'نظام المكافآت قريباً',
            tint: AppTheme.amberSoft,
            tintFg: AppTheme.amber,
          ),
        ),
      ],
    );
  }
}

class _MicroStat extends StatelessWidget {
  final IconData icon;
  final String eyebrow;
  final String value;
  final String sub;
  final Color tint;
  final Color tintFg;
  final bool soon;

  const _MicroStat({
    required this.icon,
    required this.eyebrow,
    required this.value,
    required this.sub,
    required this.tint,
    required this.tintFg,
    this.soon = false,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: soon ? 0.82 : 1.0,
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          border: Border.all(color: AppTheme.line),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Icon(icon, size: 14, color: tintFg),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    eyebrow,
                    style: AppTheme.cairo(
                      fontSize: 10,
                      color: AppTheme.ink3,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (soon)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.ink,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'قريباً',
                      style: AppTheme.mono(
                        fontSize: 8,
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: AppTheme.mono(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              sub,
              style: AppTheme.cairo(fontSize: 10, color: AppTheme.ink3),
            ),
          ],
        ),
      ),
    );
  }
}

class _FlashDeals extends StatefulWidget {
  final List<ApiProduct> apiProducts;
  const _FlashDeals({required this.apiProducts});
  @override
  State<_FlashDeals> createState() => _FlashDealsState();
}

class _FlashDealsState extends State<_FlashDeals> {
  late int _seconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final expiries = widget.apiProducts
        .map((p) => p.secondsRemaining)
        .whereType<int>()
        .where((s) => s > 0)
        .toList();
    _seconds = expiries.isNotEmpty
        ? expiries.reduce((a, b) => a < b ? a : b)
        : 0;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _seconds <= 0) return;
      setState(() => _seconds = (_seconds - 1).clamp(0, 999999));
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _fmt(int s) {
    final h = s ~/ 3600;
    final m = (s % 3600) ~/ 60;
    final ss = s % 60;
    return [h, m, ss].map((v) => arnFormat(v).padLeft(2, '٠')).join(':');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: const Color(0xFFFFE6CF),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.bolt, size: 14, color: AppTheme.brand),
            ),
            const SizedBox(width: 7),
            Flexible(
              fit: FlexFit.loose,
              child: Text(
                'عروض البرق',
                style: AppTheme.cairo(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.brandTint,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                _seconds > 0
                    ? 'ينتهي خلال ${_fmt(_seconds)}'
                    : 'العروض متاحة الآن',
                style: AppTheme.mono(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.brand,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (widget.apiProducts.isEmpty)
          _SkeletonRow(count: 4, width: 140, height: 240)
        else
          _HorizontalCards(apiProducts: widget.apiProducts),
      ],
    );
  }
}

// Horizontal scrolling row of item cards — same card, consistent width
class _HorizontalCards extends StatelessWidget {
  final List<ApiProduct> apiProducts;
  const _HorizontalCards({required this.apiProducts});

  @override
  Widget build(BuildContext context) {
    final cardW = (MediaQuery.of(context).size.width - 32 - 10) / 2;
    return SizedBox(
      height: 240,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: apiProducts.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final ap = apiProducts[i];
          final m = ApiMerchant(
            id: ap.merchantId,
            storeName: ap.merchantName,
            minimumOrderValueIQD: ap.merchantMinimumOrderIQD > 0
                ? ap.merchantMinimumOrderIQD
                : 50000,
            verificationStatus: '',
            isPremier: false,
            isVerified: true,
          ).toMerchant();
          return SizedBox(
            width: cardW,
            child: ItemCard(product: ap.toProduct(), merchant: m),
          );
        },
      ),
    );
  }
}

class _ReorderWidget extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(ordersProvider);
    final orders = ordersAsync.valueOrNull ?? [];
    final delivered = orders.where(
      (o) => o.status.toLowerCase() == 'delivered',
    );
    if (delivered.isEmpty) return const SizedBox.shrink();
    final order = delivered.first;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        border: Border.all(color: AppTheme.line),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.brandTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.refresh_rounded,
              size: 22,
              color: AppTheme.brand,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'أعد طلبك المعتاد',
                  style: AppTheme.cairo(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 3),
                RichText(
                  text: TextSpan(
                    style: AppTheme.cairo(fontSize: 10.5, color: AppTheme.ink3),
                    children: [
                      TextSpan(text: '${order.merchantName} · '),
                      TextSpan(text: '${arnFormat(order.itemCount)} منتجات · '),
                      TextSpan(
                        text: fmtIQD(order.finalTotalIQD),
                        style: AppTheme.mono(
                          fontSize: 10.5,
                          color: AppTheme.ink3,
                        ),
                      ),
                      const TextSpan(text: ' د.ع'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () => context.push('/reorder-insights'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.brand,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'إعادة الطلب',
                style: AppTheme.cairo(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BusinessInsight extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stats = ref.watch(retailerStatsProvider).valueOrNull;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1F3A1A), Color(0xFF0E2A11)],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -30,
            top: -30,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [Colors.white.withOpacity(0.08), Colors.transparent],
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    fit: FlexFit.loose,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.store_outlined,
                          size: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            'أداء بقالتي · هذا الأسبوع',
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.cairo(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white.withOpacity(0.9),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Row(
                      children: [
                        const Text(
                          '↑',
                          style: TextStyle(
                            color: Color(0xFF7ED9A4),
                            fontSize: 9,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '١٢٪',
                          style: AppTheme.mono(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'وفّرت بالشراء من كارم',
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.cairo(
                            fontSize: 10,
                            color: Colors.white.withOpacity(0.65),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              fmtIQD(stats?.totalSavingsIQD ?? 0),
                              style: AppTheme.mono(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'د.ع',
                              style: AppTheme.cairo(
                                fontSize: 11,
                                color: Colors.white.withOpacity(0.7),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'منذ أول طلب',
                        style: AppTheme.cairo(
                          fontSize: 9.5,
                          color: Colors.white.withOpacity(0.6),
                        ),
                      ),
                      Text(
                        '${fmtIQD(stats?.totalSpendingIQD ?? 0)} د.ع',
                        style: AppTheme.mono(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withOpacity(0.9),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(color: Color(0x1EFFFFFF), height: 1),
              const SizedBox(height: 12),
              Row(
                children: [
                  _MiniStat(
                    label: 'طلبات',
                    value: arnFormat(stats?.thisMonthOrders ?? 0),
                    icon: Icons.receipt_outlined,
                    border: false,
                  ),
                  _MiniStat(
                    label: 'موزّعون',
                    value: arnFormat(stats?.thisMonthDistributors ?? 0),
                    icon: Icons.store_outlined,
                    border: true,
                  ),
                  _MiniStat(
                    label: 'منتجات',
                    value: arnFormat(stats?.thisMonthProducts ?? 0),
                    icon: Icons.shopping_cart_outlined,
                    border: false,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SkeletonBox extends StatelessWidget {
  final double height;
  final double? width;
  const _SkeletonBox({required this.height, this.width});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppTheme.surface2,
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  final int count;
  final double width;
  final double height;
  const _SkeletonRow({
    required this.count,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: count,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, __) => _SkeletonBox(height: height, width: width),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final bool border;

  const _MiniStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        decoration: border
            ? BoxDecoration(
                border: Border.symmetric(
                  vertical: BorderSide(color: Colors.white.withOpacity(0.12)),
                ),
              )
            : null,
        child: Column(
          children: [
            Icon(icon, size: 11, color: Colors.white.withOpacity(0.6)),
            const SizedBox(height: 3),
            Text(
              value,
              style: AppTheme.mono(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTheme.cairo(
                fontSize: 9.5,
                color: Colors.white.withOpacity(0.55),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
