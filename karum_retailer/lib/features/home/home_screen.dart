import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../core/constants/arabic.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/widgets/widgets.dart';
import '../../core/providers/app_providers.dart';
import 'home_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeAsync = ref.watch(homeDataProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: homeAsync.when(
          loading: () => const _HomeSkeleton(),
          error: (e, st) => AppErrorState(
            message: Ar.networkErrorSub,
            onRetry: () => ref.invalidate(homeDataProvider),
          ),
          data: (data) => _HomeBody(data: data),
        ),
      ),
    );
  }
}

// ── Skeleton ──────────────────────────────────────────────────────────────────

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenH),
      physics: const NeverScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppSpacing.md12),
          Row(children: [
            KarumShimmer(width: 140, height: 32, borderRadius: AppRadius.pill),
            const Spacer(),
            const KarumShimmer(width: 40, height: 40, borderRadius: 20),
            const SizedBox(width: 8),
            const KarumShimmer(width: 40, height: 40, borderRadius: 20),
          ]),
          const SizedBox(height: AppSpacing.md12),
          KarumShimmer(width: double.infinity, height: 44, borderRadius: AppRadius.pill),
          const SizedBox(height: AppSpacing.sectionGap),
          KarumShimmer(width: double.infinity, height: 160, borderRadius: AppRadius.card),
          const SizedBox(height: AppSpacing.sectionGap),
          Row(children: [
            Expanded(child: KarumShimmer(width: double.infinity, height: 76, borderRadius: AppRadius.card)),
            const SizedBox(width: AppSpacing.cardGap),
            Expanded(child: KarumShimmer(width: double.infinity, height: 76, borderRadius: AppRadius.card)),
          ]),
          const SizedBox(height: AppSpacing.sectionGap),
          Row(children: List.generate(5, (i) => Padding(
            padding: const EdgeInsets.only(left: AppSpacing.cardGap),
            child: KarumShimmer(
              width: AppConstants.categoryPillWidth,
              height: 86,
              borderRadius: AppRadius.card,
            ),
          ))),
          const SizedBox(height: AppSpacing.sectionGap),
          KarumShimmer(width: double.infinity, height: 160, borderRadius: AppRadius.card),
          const SizedBox(height: AppSpacing.sectionGap),
          const ShimmerGrid(count: 4),
          const SizedBox(height: 100),
        ],
      ),
    );
  }
}

// ── Body ──────────────────────────────────────────────────────────────────────

class _HomeBody extends ConsumerWidget {
  const _HomeBody({required this.data});
  final HomeData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      color: AppColors.brand,
      backgroundColor: AppColors.surface,
      onRefresh: () async => ref.invalidate(homeDataProvider),
      child: CustomScrollView(
        slivers: [
          // 1. Header: location pill + bell + profile
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenH, AppSpacing.md12,
                AppSpacing.screenH, 0,
              ),
              child: _Header(
                notifCount: data.notifCount,
                city: data.retailerCity,
                neighborhood: data.retailerNeighborhood,
              ),
            ),
          ),

          // 2. Search bar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenH, AppSpacing.md10,
                AppSpacing.screenH, 0,
              ),
              child: FadeInItem(index: 0, child: _SearchBar()),
            ),
          ),

          // 3. Active order banner (any status)
          if (data.activeOrder != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenH, AppSpacing.md10,
                  AppSpacing.screenH, 0,
                ),
                child: FadeInItem(
                  index: 1,
                  child: _ActiveOrderBanner(order: data.activeOrder!),
                ),
              ),
            ),

          // 4. Hero carousel
          if (data.banners.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sectionGap),
                child: FadeInItem(
                  index: 2,
                  child: _HeroCarousel(banners: data.banners),
                ),
              ),
            ),

          // 5. Insight strip (2 cards)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenH, AppSpacing.sectionGap,
                AppSpacing.screenH, 0,
              ),
              child: FadeInItem(index: 3, child: _InsightStrip(stats: data.stats)),
            ),
          ),

          // 6. Categories
          if (data.categories.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenH, AppSpacing.sectionGap,
                  AppSpacing.screenH, 0,
                ),
                child: SectionHeader(
                  title: Ar.shopByCategory,
                  seeAllLabel: Ar.seeAll,
                  onSeeAll: () => Navigator.of(context).pushNamed('/categories'),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.cardGap),
                child: FadeInItem(index: 4, child: _CategoryStrip(items: data.categories)),
              ),
            ),
          ],

          // 7. Flash deals
          if (data.flashDeals.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sectionGap),
                child: _FlashDealsHeader(),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.cardGap),
                child: FadeInItem(
                  index: 5,
                  child: _FlashDealsList(items: data.flashDeals),
                ),
              ),
            ),
          ],

          // 8. Reorder widget
          if (data.reorderSuggestions.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenH, AppSpacing.sectionGap,
                  AppSpacing.screenH, 0,
                ),
                child: SectionHeader(
                  title: Ar.reorderTitle,
                  seeAllLabel: Ar.seeAll,
                  onSeeAll: () => Navigator.of(context).pushNamed('/orders'),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.cardGap),
                child: _ReorderRow(items: data.reorderSuggestions),
              ),
            ),
          ],

          // 9. Business insight widget
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenH, AppSpacing.sectionGap,
                AppSpacing.screenH, 0,
              ),
              child: FadeInItem(
                index: 6,
                child: _BizInsightCard(stats: data.stats),
              ),
            ),
          ),

          // 10. Top sellers
          if (data.topSellers.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenH, AppSpacing.sectionGap,
                  AppSpacing.screenH, 0,
                ),
                child: SectionHeader(
                  title: Ar.topSellersWeek,
                  seeAllLabel: Ar.seeAll,
                  onSeeAll: () {},
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: AppSpacing.cardGap),
                child: FadeInItem(
                  index: 7,
                  child: _TopSellersRow(items: data.topSellers),
                ),
              ),
            ),
          ],

          // 11. Premier merchants (vertical full MerchantCard list)
          if (data.featuredMerchants.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenH, AppSpacing.sectionGap,
                  AppSpacing.screenH, 0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionHeader(
                      title: Ar.premierMerchants,
                      seeAllLabel: Ar.seeAll,
                      onSeeAll: () => Navigator.of(context).pushNamed('/merchants'),
                    ),
                    const SizedBox(height: 2),
                    Text(Ar.premierSub, style: AppTypography.meta),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenH, AppSpacing.cardGap,
                AppSpacing.screenH, 0,
              ),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, i) => Padding(
                    padding: EdgeInsets.only(
                      bottom: i < data.featuredMerchants.length - 1
                          ? AppSpacing.cardGap
                          : 0,
                    ),
                    child: FadeInItem(
                      index: 8 + i,
                      child: _FullMerchantCard(merchant: data.featuredMerchants[i]),
                    ),
                  ),
                  childCount: data.featuredMerchants.length,
                ),
              ),
            ),
          ],

          // 12. New products (2-up grid)
          if (data.newProducts.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenH, AppSpacing.sectionGap,
                  AppSpacing.screenH, 0,
                ),
                child: SectionHeader(
                  title: Ar.newProducts,
                  seeAllLabel: Ar.seeAll,
                  onSeeAll: () {},
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenH, AppSpacing.cardGap,
                AppSpacing.screenH, 0,
              ),
              sliver: _ProductGrid(items: data.newProducts, startIndex: 14),
            ),
          ],

          // 13. Invite card
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenH, AppSpacing.sectionGap,
                AppSpacing.screenH, 0,
              ),
              child: _InviteCard(),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 120)),
        ],
      ),
    );
  }
}

// ── Header ────────────────────────────────────────────────────────────────────

class _Header extends ConsumerWidget {
  const _Header({
    required this.notifCount,
    required this.city,
    required this.neighborhood,
  });
  final int notifCount;
  final String city;
  final String neighborhood;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locationLabel = neighborhood.isNotEmpty
        ? neighborhood
        : city.isNotEmpty
            ? city
            : Ar.deliverTo;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Location pill
        PressScale(
          onTap: () {},
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(color: AppColors.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.location_on_rounded,
                  size: 14,
                  color: AppColors.brand,
                ),
                const SizedBox(width: 4),
                Text(
                  locationLabel,
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                    height: 1,
                  ),
                ),
                const SizedBox(width: 3),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 14,
                  color: AppColors.ink3,
                ),
              ],
            ),
          ),
        ),
        const Spacer(),
        // Notification bell
        IconBtn(
          icon: Icons.notifications_outlined,
          onTap: () => Navigator.of(context).pushNamed('/notifications'),
          badgeCount: notifCount,
        ),
        const SizedBox(width: 8),
        // Profile avatar
        PressScale(
          onTap: () => Navigator.of(context).pushNamed('/profile'),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.brandSoft,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.line),
            ),
            child: const Icon(
              Icons.person_outline_rounded,
              size: 20,
              color: AppColors.brand,
            ),
          ),
        ),
      ],
    );
  }
}

// ── Search bar ────────────────────────────────────────────────────────────────

class _SearchBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () => Navigator.of(context).pushNamed('/search'),
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, size: 16, color: AppColors.ink4),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                Ar.searchHint,
                style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: AppColors.ink4,
                  height: 1,
                ),
              ),
            ),
            const Icon(Icons.mic_none_rounded, size: 15, color: AppColors.ink4),
            const SizedBox(width: 8),
            Container(width: 1, height: 16, color: AppColors.line),
            const SizedBox(width: 8),
            const Icon(Icons.qr_code_scanner_rounded, size: 15, color: AppColors.ink4),
          ],
        ),
      ),
    );
  }
}

// ── Active order banner ───────────────────────────────────────────────────────

class _ActiveOrderBanner extends StatefulWidget {
  const _ActiveOrderBanner({required this.order});
  final ActiveOrder order;

  @override
  State<_ActiveOrderBanner> createState() => _ActiveOrderBannerState();
}

class _ActiveOrderBannerState extends State<_ActiveOrderBanner> {
  double _progress = 0.64;
  Timer? _progressTimer;

  @override
  void initState() {
    super.initState();
    // Seed progress from step index
    _progress = widget.order.currentStepIndex == 0
        ? 0.30
        : widget.order.currentStepIndex == 1
            ? 0.64
            : 0.98;
    _progressTimer = Timer.periodic(const Duration(milliseconds: 800), (_) {
      if (mounted) {
        setState(() => _progress = (_progress + 0.002).clamp(0.0, 0.98));
      }
    });
  }

  @override
  void dispose() {
    _progressTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () => Navigator.of(context).pushNamed(
        '/order-detail',
        arguments: {'orderId': widget.order.id},
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.ink,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top row: truck icon box + order number pill + content + arrow
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 42×42 truck icon box with green pulse dot
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.local_shipping_outlined,
                        size: 20,
                        color: Colors.white,
                      ),
                    ),
                    Positioned(
                      top: -2,
                      left: -2,
                      child: _PulseDot(),
                    ),
                  ],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Order number + "في الطريق" pill
                      Row(
                        children: [
                          Text(
                            widget.order.orderNumber,
                            style: GoogleFonts.ibmPlexMono(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: Colors.white.withValues(alpha: 0.65),
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              Ar.onTheWay,
                              style: GoogleFonts.cairo(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                height: 1,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        Ar.activeOrderTitle,
                        style: GoogleFonts.cairo(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.2,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.order.merchantName} · ${Ar.activeOrderSub}',
                        style: GoogleFonts.cairo(
                          fontSize: 10.5,
                          color: Colors.white.withValues(alpha: 0.70),
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_back_ios_rounded,
                  size: 14,
                  color: Colors.white.withValues(alpha: 0.6),
                ),
              ],
            ),
            const SizedBox(height: 10),
            // Animated progress bar
            LayoutBuilder(
              builder: (_, constraints) => ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: Stack(
                  children: [
                    Container(
                      height: 5,
                      width: constraints.maxWidth,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 800),
                      curve: Curves.linear,
                      height: 5,
                      width: (constraints.maxWidth * _progress).clamp(0.0, constraints.maxWidth),
                      decoration: BoxDecoration(
                        color: AppColors.brand,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            // 3-label footer row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  Ar.stepPreparing,
                  style: GoogleFonts.ibmPlexMono(
                    fontSize: 9.5,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
                Text(
                  Ar.onTheWay,
                  style: GoogleFonts.ibmPlexMono(
                    fontSize: 9.5,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
                Text(
                  Ar.stepDelivered,
                  style: GoogleFonts.ibmPlexMono(
                    fontSize: 9.5,
                    color: Colors.white.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, child) => Opacity(
        opacity: _anim.value,
        child: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: AppColors.green,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.ink, width: 2),
          ),
        ),
      ),
    );
  }
}

// ── Hero carousel ─────────────────────────────────────────────────────────────

class _HeroCarousel extends StatefulWidget {
  const _HeroCarousel({required this.banners});
  final List<BannerItem> banners;

  @override
  State<_HeroCarousel> createState() => _HeroCarouselState();
}

class _HeroCarouselState extends State<_HeroCarousel> {
  late PageController _pageCtrl;
  int _current = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController();
    _startAutoRotate();
  }

  void _startAutoRotate() {
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      final next = (_current + 1) % widget.banners.length;
      _pageCtrl.animateToPage(
        next,
        duration: const Duration(milliseconds: 400),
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

  Color _parseBg(String? hex) {
    if (hex == null || hex.isEmpty) return AppColors.brand;
    try {
      return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return AppColors.brand;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 168,
          child: PageView.builder(
            controller: _pageCtrl,
            itemCount: widget.banners.length,
            onPageChanged: (i) => setState(() => _current = i),
            itemBuilder: (_, i) {
              final b = widget.banners[i];
              final bg = _parseBg(b.bgColor);
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenH,
                ),
                child: PressScale(
                  onTap: () {},
                  child: Container(
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(AppRadius.cardLg),
                    ),
                    padding: const EdgeInsets.all(AppSpacing.md14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (b.eyebrow.isNotEmpty)
                                Text(
                                  b.eyebrow,
                                  style: GoogleFonts.ibmPlexMono(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white.withValues(alpha: 0.7),
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              const SizedBox(height: 4),
                              Text(
                                b.title,
                                style: GoogleFonts.cairo(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                  height: 1.2,
                                ),
                              ),
                              if (b.sub.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  b.sub,
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    color: Colors.white.withValues(alpha: 0.75),
                                    height: 1.3,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(AppRadius.pill),
                                ),
                                child: Text(
                                  b.cta,
                                  style: GoogleFonts.cairo(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: bg,
                                    height: 1,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (b.imageUrl != null && b.imageUrl!.isNotEmpty)
                          ClipRRect(
                            borderRadius: BorderRadius.circular(AppRadius.card),
                            child: Image.network(
                              b.imageUrl!,
                              width: 90,
                              height: 90,
                              fit: BoxFit.cover,
                              errorBuilder: (ctx2, err2, st2) =>
                                  const Text('📦', style: TextStyle(fontSize: 48)),
                            ),
                          )
                        else
                          const Text('📦', style: TextStyle(fontSize: 48)),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        // Dot pagination
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(widget.banners.length, (i) {
            final active = i == _current;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: active ? 16 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: active ? AppColors.brand : AppColors.line,
                borderRadius: BorderRadius.circular(3),
              ),
            );
          }),
        ),
      ],
    );
  }
}

// ── Insight strip (2 MicroStat cards) ────────────────────────────────────────

class _InsightStrip extends StatelessWidget {
  const _InsightStrip({required this.stats});
  final RetailerStats stats;

  @override
  Widget build(BuildContext context) {
    final trendSub = stats.thisMonthTrend.isNotEmpty
        ? 'بزيادة ${stats.thisMonthTrend}'
        : Ar.thisMonth;

    return Row(
      children: [
        // Card 1: This month orders — green tint
        Expanded(
          child: _MicroStatCard(
            iconWidget: const Icon(
              Icons.storefront_outlined,
              size: 14,
              color: Color(0xFF1C7C3B),
            ),
            tint: const Color(0xFFDCEDE2),
            eyebrow: Ar.thisMonth,
            value: '${MoneyFormatter.arn(stats.thisMonthOrders)} ${Ar.orders}',
            sub: trendSub,
            soon: false,
          ),
        ),
        const SizedBox(width: AppSpacing.cardGap),
        // Card 2: Loyalty points — amber tint + SoonBadge
        Expanded(
          child: _MicroStatCard(
            iconWidget: const Icon(
              Icons.emoji_events_outlined,
              size: 14,
              color: Color(0xFFB87A1A),
            ),
            tint: const Color(0xFFF4E4C8),
            eyebrow: Ar.loyaltyPoints,
            value: MoneyFormatter.arn(stats.totalPoints),
            sub: Ar.loyaltySoon,
            soon: true,
          ),
        ),
      ],
    );
  }
}

class _MicroStatCard extends StatelessWidget {
  const _MicroStatCard({
    required this.iconWidget,
    required this.tint,
    required this.eyebrow,
    required this.value,
    required this.sub,
    required this.soon,
  });
  final Widget iconWidget;
  final Color tint;
  final String eyebrow;
  final String value;
  final String sub;
  final bool soon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Opacity(
        opacity: soon ? 0.82 : 1.0,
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
                  child: Center(child: iconWidget),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    eyebrow,
                    style: GoogleFonts.cairo(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink3,
                      height: 1,
                    ),
                  ),
                ),
                if (soon) const SoonBadge(),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: GoogleFonts.ibmPlexMono(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
                height: 1,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              sub,
              style: GoogleFonts.cairo(
                fontSize: 10,
                color: AppColors.ink3,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Category strip ────────────────────────────────────────────────────────────

class _CategoryStrip extends StatelessWidget {
  const _CategoryStrip({required this.items});
  final List<CategoryItem> items;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenH),
        itemCount: items.length,
        separatorBuilder: (_, i) => const SizedBox(width: AppSpacing.cardGap),
        itemBuilder: (_, i) => _CategoryPill(item: items[i]),
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({required this.item});
  final CategoryItem item;

  Color get _tint {
    try {
      return Color(int.parse('FF${item.tint.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return AppColors.surface3;
    }
  }

  Color get _fg {
    try {
      return Color(int.parse('FF${item.fg.replaceAll('#', '')}', radix: 16));
    } catch (_) {
      return AppColors.ink;
    }
  }

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () => Navigator.of(context).pushNamed(
        '/category',
        arguments: {'categoryId': item.id, 'categoryName': item.nameAr},
      ),
      child: SizedBox(
        width: AppConstants.categoryPillWidth,
        child: Column(
          children: [
            Container(
              width: AppConstants.categoryPillWidth,
              height: 64,
              decoration: BoxDecoration(
                color: _tint,
                borderRadius: BorderRadius.circular(AppRadius.card),
              ),
              child: Center(
                child: Text(
                  item.nameAr.isNotEmpty ? item.nameAr[0] : '؟',
                  style: TextStyle(
                    fontSize: 26,
                    color: _fg,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              item.nameAr,
              style: GoogleFonts.cairo(
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
                color: AppColors.ink2,
                height: 1.2,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Flash deals ───────────────────────────────────────────────────────────────

class _FlashDealsHeader extends StatefulWidget {
  @override
  State<_FlashDealsHeader> createState() => _FlashDealsHeaderState();
}

class _FlashDealsHeaderState extends State<_FlashDealsHeader> {
  late int _remaining;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _remaining = AppConstants.flashDealInitialSec;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() { if (_remaining > 0) _remaining--; });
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
    final sec = s % 60;
    return MoneyFormatter.arn(
      '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenH),
      child: Row(
        children: [
          const Text('⚡', style: TextStyle(fontSize: 16)),
          const SizedBox(width: 6),
          Text(Ar.flashDeals, style: AppTypography.sectionTitle),
          const Spacer(),
          Text('${Ar.flashDealsEnds} ', style: AppTypography.meta),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.ink,
              borderRadius: BorderRadius.circular(AppRadius.badge),
            ),
            child: Text(
              _fmt(_remaining),
              style: GoogleFonts.ibmPlexMono(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FlashDealsList extends StatelessWidget {
  const _FlashDealsList({required this.items});
  final List<ProductItem> items;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenH),
        itemCount: items.length,
        separatorBuilder: (_, i) => const SizedBox(width: AppSpacing.cardGap),
        itemBuilder: (_, i) => _FlashCard(item: items[i]),
      ),
    );
  }
}

class _FlashCard extends StatelessWidget {
  const _FlashCard({required this.item});
  final ProductItem item;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () => Navigator.of(context).pushNamed('/product', arguments: {'productId': item.id}),
      child: Container(
        width: 150,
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
                  child: _ProductImage(url: item.imageUrl, height: 110),
                ),
                if ((item.discountPct ?? 0) > 0)
                  Positioned(
                    top: 7,
                    right: 7,
                    child: ProductBadge.discount(percent: item.discountPct!),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.nameAr, style: AppTypography.cardTitle,
                    maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 4),
                  if (item.originalPrice != null)
                    Text(
                      MoneyFormatter.fmtIQDFull(item.originalPrice!),
                      style: AppTypography.metaXs.copyWith(
                        decoration: TextDecoration.lineThrough,
                        color: AppColors.ink4,
                      ),
                    ),
                  Text(MoneyFormatter.fmtIQDFull(item.price),
                    style: AppTypography.monoPrice),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Reorder widget (single card — last delivered order) ───────────────────────

class _ReorderRow extends StatelessWidget {
  const _ReorderRow({required this.items});
  final List<ProductItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final merchantName = items.first.merchantName ?? '';
    final productCount = items.length;
    final total = items.fold<int>(0, (sum, p) => sum + p.price);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenH),
      child: PressScale(
        onTap: () => Navigator.of(context).pushNamed('/orders'),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            children: [
              // 48×48 brand-tint refresh icon box
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.brandSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.refresh_rounded,
                  size: 22,
                  color: AppColors.brand,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Ar.reorderTitle,
                      style: GoogleFonts.cairo(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text.rich(
                      TextSpan(
                        style: GoogleFonts.cairo(
                          fontSize: 10.5,
                          color: AppColors.ink3,
                          height: 1.2,
                        ),
                        children: [
                          if (merchantName.isNotEmpty)
                            TextSpan(text: '$merchantName · '),
                          TextSpan(
                            text: '${MoneyFormatter.arn(productCount)} ${Ar.products} · ',
                          ),
                          TextSpan(
                            text: '${MoneyFormatter.fmtIQDShort(total)} ${Ar.iqd}',
                            style: GoogleFonts.ibmPlexMono(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // "إعادة الطلب" button
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.brand,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  Ar.reorder,
                  style: GoogleFonts.cairo(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Business insight card ─────────────────────────────────────────────────────

class _BizInsightCard extends StatelessWidget {
  const _BizInsightCard({required this.stats});
  final RetailerStats stats;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1F3A1A), Color(0xFF0E2A11)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      clipBehavior: Clip.hardEdge,
      child: Stack(
        children: [
          // Decorative radial circle
          Positioned(
            right: -30,
            top: -30,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    Colors.white.withValues(alpha: 0.08),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header row: shop icon + label + trend badge
              Row(
                children: [
                  const Icon(
                    Icons.storefront_outlined,
                    size: 14,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    Ar.bizPerf,
                    style: GoogleFonts.cairo(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white.withValues(alpha: 0.9),
                      height: 1,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Row(
                      children: [
                        Text(
                          '↑',
                          style: GoogleFonts.ibmPlexMono(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: AppColors.green,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          MoneyFormatter.arn(
                            stats.thisMonthTrend.replaceAll(RegExp(r'[^0-9٠-٩]'), '').isEmpty
                                ? '12'
                                : stats.thisMonthTrend.replaceAll(RegExp(r'[^0-9٠-٩%٪]'), ''),
                          ),
                          style: GoogleFonts.ibmPlexMono(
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
              // Savings row
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        Ar.savedFromKarum,
                        style: GoogleFonts.cairo(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.65),
                          height: 1.2,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            MoneyFormatter.fmtIQDShort(stats.totalSavingsIQD),
                            style: GoogleFonts.ibmPlexMono(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              height: 1,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            Ar.iqd,
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: Colors.white.withValues(alpha: 0.7),
                              height: 1,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        Ar.sinceFirst,
                        style: GoogleFonts.cairo(
                          fontSize: 9.5,
                          color: Colors.white.withValues(alpha: 0.6),
                          height: 1.2,
                        ),
                      ),
                      Text(
                        '${MoneyFormatter.fmtIQDShort(stats.totalSpendingIQD)} ${Ar.iqd}',
                        style: GoogleFonts.ibmPlexMono(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Colors.white.withValues(alpha: 0.9),
                          height: 1,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Divider
              Container(
                height: 1,
                color: Colors.white.withValues(alpha: 0.12),
              ),
              const SizedBox(height: 12),
              // 3-column MiniStat grid
              Row(
                children: [
                  Expanded(
                    child: _MiniStat(
                      label: Ar.ordersLabel,
                      value: MoneyFormatter.arn(stats.thisMonthOrders),
                      icon: Icons.receipt_outlined,
                      hasBorderEnd: true,
                      hasBorderStart: false,
                    ),
                  ),
                  Expanded(
                    child: _MiniStat(
                      label: Ar.merchantsLabel,
                      value: MoneyFormatter.arn(stats.thisMonthDistributors),
                      icon: Icons.storefront_outlined,
                      hasBorderEnd: true,
                      hasBorderStart: true,
                    ),
                  ),
                  Expanded(
                    child: _MiniStat(
                      label: Ar.productsLabel,
                      value: MoneyFormatter.arn(stats.thisMonthProducts),
                      icon: Icons.shopping_cart_outlined,
                      hasBorderEnd: false,
                      hasBorderStart: false,
                    ),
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

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.hasBorderEnd,
    required this.hasBorderStart,
  });
  final String label;
  final String value;
  final IconData icon;
  final bool hasBorderEnd;
  final bool hasBorderStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        border: Border(
          right: hasBorderEnd
              ? BorderSide(color: Colors.white.withValues(alpha: 0.12))
              : BorderSide.none,
          left: hasBorderStart
              ? BorderSide(color: Colors.white.withValues(alpha: 0.12))
              : BorderSide.none,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: Colors.white.withValues(alpha: 0.6)),
          const SizedBox(height: 3),
          Text(
            value,
            style: GoogleFonts.ibmPlexMono(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.55),
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Top sellers (horizontal grid-card scroller) ───────────────────────────────

class _TopSellersRow extends ConsumerWidget {
  const _TopSellersRow({required this.items});
  final List<ProductItem> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 192,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenH),
        itemCount: items.length,
        separatorBuilder: (_, i) => const SizedBox(width: AppSpacing.cardGap),
        itemBuilder: (_, i) => _ProductCardSmall(item: items[i], index: i),
      ),
    );
  }
}

class _ProductCardSmall extends ConsumerWidget {
  const _ProductCardSmall({required this.item, required this.index});
  final ProductItem item;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qty = ref.watch(
      cartProvider.select((m) => m[item.id]?.quantity ?? 0),
    );
    final cart = ref.read(cartProvider.notifier);

    return PressScale(
      onTap: () => Navigator.of(context).pushNamed('/product', arguments: {'productId': item.id}),
      child: Container(
        width: 130,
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
                  child: _ProductImage(url: item.imageUrl, height: 100),
                ),
                if ((item.discountPct ?? 0) > 0)
                  Positioned(top: 6, right: 6,
                    child: ProductBadge.discount(percent: item.discountPct!))
                else if (item.isHot)
                  Positioned(top: 6, right: 6, child: ProductBadge.hot()),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.nameAr, style: AppTypography.cardTitle,
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            MoneyFormatter.fmtIQDFull(item.price),
                            style: AppTypography.monoPrice,
                          ),
                        ),
                        if (item.inStock)
                          _AddBtn(
                            qty: qty,
                            onAdd: () => cart.add(item.toProductModel()),
                            onDecrement: () => cart.add(item.toProductModel(), delta: -1),
                            onIncrement: () => cart.add(item.toProductModel()),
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

// ── Full merchant card (vertical list) ───────────────────────────────────────

class _FullMerchantCard extends StatelessWidget {
  const _FullMerchantCard({required this.merchant});
  final MerchantItem merchant;

  Color get _tint {
    try {
      final hex = merchant.tintHex?.replaceAll('#', '') ?? '';
      if (hex.isEmpty) return AppColors.surface;
      final base = Color(int.parse('FF$hex', radix: 16));
      return Color.alphaBlend(base.withValues(alpha: 0.08), AppColors.surface);
    } catch (_) {
      return AppColors.surface;
    }
  }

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
          color: _tint,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            // Logo
            MerchantLogo(
              logoUrl: merchant.logoUrl,
              name: merchant.name,
              size: 52,
              radius: 14,
            ),
            const SizedBox(width: AppSpacing.md12),
            // Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          merchant.name,
                          style: GoogleFonts.cairo(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                            height: 1.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (merchant.isPremier) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.amber,
                            borderRadius: BorderRadius.circular(AppRadius.badge),
                          ),
                          child: Text(
                            Ar.premierBadge,
                            style: GoogleFonts.ibmPlexMono(
                              fontSize: 7,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ] else if (merchant.isVerified) ...[
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.verified_rounded,
                          size: 14,
                          color: AppColors.brand,
                        ),
                      ],
                    ],
                  ),
                  if (merchant.tags.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      merchant.tags.take(3).join(' · '),
                      style: AppTypography.metaXs,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  // 3-stat row
                  Row(
                    children: [
                      _MerchantStat(
                        icon: Icons.star_rounded,
                        iconColor: AppColors.amber,
                        value: MoneyFormatter.arn(
                          merchant.rating.toStringAsFixed(1),
                        ),
                        label: Ar.ratingLabel,
                      ),
                      _StatSeparator(),
                      _MerchantStat(
                        icon: Icons.access_time_rounded,
                        iconColor: AppColors.ink4,
                        value: merchant.deliveryLabel,
                        label: Ar.deliveryLabel,
                      ),
                      _StatSeparator(),
                      _MerchantStat(
                        icon: Icons.shopping_bag_outlined,
                        iconColor: AppColors.ink4,
                        value: MoneyFormatter.fmtIQDShort(merchant.minOrderIQD),
                        label: Ar.minOrderLabel,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.arrow_forward_ios_rounded,
              size: 12,
              color: AppColors.ink4,
            ),
          ],
        ),
      ),
    );
  }
}

class _MerchantStat extends StatelessWidget {
  const _MerchantStat({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 11, color: iconColor),
              const SizedBox(width: 2),
              Flexible(
                child: Text(
                  value,
                  style: GoogleFonts.ibmPlexMono(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          Text(label, style: AppTypography.metaXs),
        ],
      ),
    );
  }
}

class _StatSeparator extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 1, height: 24,
    margin: const EdgeInsets.symmetric(horizontal: 4),
    color: AppColors.line,
  );
}

// ── Product grid (sliver, 2-up) ───────────────────────────────────────────────

class _ProductGrid extends ConsumerWidget {
  const _ProductGrid({required this.items, this.startIndex = 0});
  final List<ProductItem> items;
  final int startIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SliverGrid(
      delegate: SliverChildBuilderDelegate(
        (_, i) => FadeInItem(
          index: startIndex + i,
          child: _ProductCard(item: items[i]),
        ),
        childCount: items.length,
      ),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: AppSpacing.cardGap,
        mainAxisSpacing: AppSpacing.cardGap,
        childAspectRatio: 0.72,
      ),
    );
  }
}

class _ProductCard extends ConsumerWidget {
  const _ProductCard({required this.item});
  final ProductItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qty = ref.watch(
      cartProvider.select((m) => m[item.id]?.quantity ?? 0),
    );
    final cart = ref.read(cartProvider.notifier);

    return PressScale(
      onTap: () => Navigator.of(context).pushNamed('/product', arguments: {'productId': item.id}),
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
                  child: _ProductImage(url: item.imageUrl, height: 110),
                ),
                if ((item.discountPct ?? 0) > 0)
                  Positioned(top: 7, right: 7,
                    child: ProductBadge.discount(percent: item.discountPct!))
                else if (item.isNew)
                  Positioned(top: 7, right: 7, child: ProductBadge.isNew())
                else if (item.isHot)
                  Positioned(top: 7, right: 7, child: ProductBadge.hot()),
                if (!item.inStock)
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppRadius.card),
                      ),
                      child: Container(
                        color: Colors.white.withValues(alpha: 0.72),
                        child: Center(
                          child: Text(Ar.outOfStock, style: GoogleFonts.cairo(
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
                    Text(item.nameAr, style: AppTypography.cardTitle,
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                    const Spacer(),
                    if (item.originalPrice != null)
                      Text(
                        MoneyFormatter.fmtIQDFull(item.originalPrice!),
                        style: AppTypography.metaXs.copyWith(
                          decoration: TextDecoration.lineThrough,
                          color: AppColors.ink4,
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            MoneyFormatter.fmtIQDFull(item.price),
                            style: AppTypography.monoPrice,
                          ),
                        ),
                        if (item.inStock)
                          _AddBtn(
                            qty: qty,
                            onAdd: () => cart.add(item.toProductModel()),
                            onDecrement: () => cart.add(item.toProductModel(), delta: -1),
                            onIncrement: () => cart.add(item.toProductModel()),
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

// ── Invite card ───────────────────────────────────────────────────────────────

class _InviteCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.brand, AppColors.brand2],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(AppRadius.cardLg),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  Ar.inviteTitle,
                  style: GoogleFonts.cairo(
                    fontSize: 14, fontWeight: FontWeight.w900,
                    color: Colors.white, height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  Ar.inviteSub,
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.8),
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 10),
                PressScale(
                  onTap: () => Navigator.of(context).pushNamed('/referral'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md12, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(Ar.invite, style: GoogleFonts.cairo(
                      fontSize: 12, fontWeight: FontWeight.w800,
                      color: AppColors.brand,
                    )),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Text('🎁', style: TextStyle(fontSize: 48)),
        ],
      ),
    );
  }
}

// ── Shared image widget ───────────────────────────────────────────────────────

class _ProductImage extends StatelessWidget {
  const _ProductImage({this.url, required this.height, this.width});
  final String? url;
  final double height;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final u = url;
    if (u != null && u.isNotEmpty) {
      return Image.network(
        u,
        height: height,
        width: width ?? double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (ctx2, err2, st2) => _placeholder(),
      );
    }
    return _placeholder();
  }

  Widget _placeholder() => Container(
    height: height,
    width: width ?? double.infinity,
    color: AppColors.surface3,
    child: const Center(child: Text('📦', style: TextStyle(fontSize: 28))),
  );
}
