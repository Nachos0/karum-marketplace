import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../../theme/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/models/merchant_model.dart';
import '../../core/models/product_model.dart';
import '../../core/widgets/karum_widgets.dart';
import '../../constants/app_strings.dart';
import '../merchant/merchant_screen.dart';
import '../product/product_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with SingleTickerProviderStateMixin {
  final _heroCtrl = PageController();
  int _heroPage = 0;
  int _mainTab = 0; // 0=All, 1=Merchants, 2=Offers
  String? _selectedCategory;

  final _categories = [
    ('🛒', 'All'),
    ('🥤', 'Beverages'),
    ('🍬', 'Snacks'),
    ('🧴', 'Household'),
    ('🧹', 'Cleaning'),
    ('🥫', 'Canned'),
    ('🧊', 'Frozen'),
    ('🥛', 'Dairy'),
  ];

  static const _heroSlides = [
    _HeroSlide(
      title: 'Restock Faster',
      subtitle: 'Wholesale prices, delivered to your store',
      color1: AppColors.primary,
      color2: AppColors.primaryLight,
      emoji: '📦',
    ),
    _HeroSlide(
      title: 'New Merchants',
      subtitle: 'Discover 12 new verified suppliers this week',
      color1: AppColors.accentDark,
      color2: AppColors.accent,
      emoji: '🏪',
    ),
    _HeroSlide(
      title: 'Bulk Deals',
      subtitle: 'Buy more, save more — tiered pricing on 500+ items',
      color1: AppColors.purple,
      color2: Color(0xFFD4B8D0),
      emoji: '💰',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _startHeroTimer();
  }

  void _startHeroTimer() {
    Future.delayed(const Duration(seconds: 4), () {
      if (!mounted) return;
      final next = (_heroPage + 1) % _heroSlides.length;
      _heroCtrl.animateToPage(next, duration: const Duration(milliseconds: 500), curve: Curves.easeInOut);
      setState(() => _heroPage = next);
      _startHeroTimer();
    });
  }

  @override
  void dispose() {
    _heroCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final s = (String k) => AppStrings.t(lang, k);
    final merchants = ref.watch(merchantsProvider);
    final category = _selectedCategory == 'All' ? null : _selectedCategory;
    final products = ref.watch(productsProvider({'category': category, 'merchantId': null, 'search': null}));

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildAppBar(context, lang, s),
          SliverToBoxAdapter(child: _buildHero()),
          SliverToBoxAdapter(child: _buildTabs(s)),
          if (_mainTab == 0 || _mainTab == 2) ...[
            SliverToBoxAdapter(child: _buildCategories()),
            SliverToBoxAdapter(child: SectionHeader(title: s('featured_merchants'))),
            SliverToBoxAdapter(
              child: merchants.when(
                data: (list) => _buildMerchantsRow(list, lang),
                loading: () => const _ShimmerRow(),
                error: (_, __) => const SizedBox(height: 120),
              ),
            ),
            SliverToBoxAdapter(child: SectionHeader(title: s('products'))),
            products.when(
              data: (list) => _buildProductsGrid(list, lang),
              loading: () => const SliverToBoxAdapter(child: _ShimmerGrid()),
              error: (_, __) => const SliverToBoxAdapter(child: SizedBox(height: 80)),
            ),
          ],
          if (_mainTab == 1)
            merchants.when(
              data: (list) => SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: MerchantCardWidget(
                        merchant: list[i],
                        lang: lang,
                        onTap: () => _openMerchant(list[i]),
                      ),
                    ),
                    childCount: list.length,
                  ),
                ),
              ),
              loading: () => const SliverToBoxAdapter(child: _ShimmerGrid()),
              error: (_, __) => const SliverToBoxAdapter(child: SizedBox()),
            ),
          const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, String lang, String Function(String) s) {
    final auth = ref.watch(authProvider);
    final name = auth?['fullName'] as String? ?? '';
    return SliverAppBar(
      backgroundColor: AppColors.bg,
      elevation: 0,
      floating: true,
      pinned: false,
      expandedHeight: 70,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          color: AppColors.bg,
          padding: const EdgeInsets.fromLTRB(16, 48, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(s('good_morning'), style: const TextStyle(fontSize: 12, color: AppColors.textSec)),
                    Text(
                      name.isNotEmpty ? name : s('welcome'),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.text),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              _NotificationBell(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHero() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          SizedBox(
            height: 160,
            child: PageView.builder(
              controller: _heroCtrl,
              onPageChanged: (i) => setState(() => _heroPage = i),
              itemCount: _heroSlides.length,
              itemBuilder: (ctx, i) => _HeroCard(slide: _heroSlides[i]),
            ),
          ),
          const SizedBox(height: 10),
          AnimatedSmoothIndicator(
            activeIndex: _heroPage,
            count: _heroSlides.length,
            effect: ExpandingDotsEffect(
              dotHeight: 6,
              dotWidth: 6,
              activeDotColor: AppColors.primary,
              dotColor: AppColors.border,
              expansionFactor: 3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs(String Function(String) s) {
    final labels = [s('all'), s('merchants'), s('offers')];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: List.generate(labels.length, (i) {
          final active = i == _mainTab;
          return GestureDetector(
            onTap: () => setState(() => _mainTab = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: active ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: active ? AppColors.primary : AppColors.border),
                boxShadow: active
                    ? [BoxShadow(color: AppColors.primary.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 3))]
                    : [],
              ),
              child: Text(
                labels[i],
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: active ? Colors.white : AppColors.textSec,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCategories() {
    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: _categories.length,
        itemBuilder: (ctx, i) {
          final cat = _categories[i];
          final isActive = (_selectedCategory == null && cat.$2 == 'All') ||
              _selectedCategory == cat.$2;
          return CategoryChip(
            emoji: cat.$1,
            label: cat.$2,
            isActive: isActive,
            onTap: () => setState(() => _selectedCategory = cat.$2 == 'All' ? null : cat.$2),
          );
        },
      ),
    );
  }

  Widget _buildMerchantsRow(List<MerchantModel> merchants, String lang) {
    if (merchants.isEmpty) return const SizedBox(height: 8);
    final featured = merchants.where((m) => m.featured || m.isVerified).take(6).toList();
    final list = featured.isEmpty ? merchants.take(6).toList() : featured;
    return SizedBox(
      height: 200,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: list.length,
        itemBuilder: (ctx, i) => SizedBox(
          width: 200,
          child: Padding(
            padding: const EdgeInsets.only(right: 12),
            child: MerchantCardWidget(
              merchant: list[i],
              lang: lang,
              onTap: () => _openMerchant(list[i]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProductsGrid(List<ProductModel> products, String lang) {
    if (products.isEmpty) return const SliverToBoxAdapter(child: SizedBox(height: 80));
    final shown = _mainTab == 2
        ? products.where((p) => (p.discount ?? 0) > 0).toList()
        : products;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.72,
        ),
        delegate: SliverChildBuilderDelegate(
          (ctx, i) => ProductCard(
            product: shown[i],
            lang: lang,
            onTap: () => _openProduct(shown[i]),
          ),
          childCount: shown.length,
        ),
      ),
    );
  }

  void _openMerchant(MerchantModel m) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => MerchantScreen(merchant: m)));
  }

  void _openProduct(ProductModel p) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ProductScreen(product: p)));
  }
}

// ── Hero Slide Data ────────────────────────────────────────────────────────────
class _HeroSlide {
  final String title;
  final String subtitle;
  final Color color1;
  final Color color2;
  final String emoji;
  const _HeroSlide({
    required this.title,
    required this.subtitle,
    required this.color1,
    required this.color2,
    required this.emoji,
  });
}

class _HeroCard extends StatelessWidget {
  final _HeroSlide slide;
  const _HeroCard({required this.slide});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: [slide.color1, slide.color2],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(
            right: -20,
            bottom: -20,
            child: Text(slide.emoji, style: const TextStyle(fontSize: 100)),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  slide.title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  slide.subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withOpacity(0.85),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Notification Bell ──────────────────────────────────────────────────────────
class _NotificationBell extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.surface,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.border),
        ),
        child: const Icon(Icons.notifications_outlined, color: AppColors.text, size: 20),
      ),
    );
  }
}

// ── Shimmer placeholders ───────────────────────────────────────────────────────
class _ShimmerRow extends StatelessWidget {
  const _ShimmerRow();
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 4,
        itemBuilder: (_, __) => Container(
          width: 200,
          margin: const EdgeInsets.only(right: 12),
          decoration: BoxDecoration(
            color: AppColors.border,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}

class _ShimmerGrid extends StatelessWidget {
  const _ShimmerGrid();
  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemCount: 6,
      itemBuilder: (_, __) => Container(
        decoration: BoxDecoration(
          color: AppColors.border,
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}
