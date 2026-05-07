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
import '../category/category_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _heroCtrl = PageController();
  int _heroPage = 0;
  int _mainTab = 0; // 0=All, 1=Merchants, 2=Offers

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
      subtitle: 'Discover new verified suppliers this week',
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
    final newProducts = ref.watch(productsProvider('||'));
    final offerProducts = ref.watch(productsProvider('||'));

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildAppBar(context, lang, s),

          // 1. Tabs
          SliverToBoxAdapter(child: _buildTabs(s)),

          // 2. Slideshow
          SliverToBoxAdapter(child: _buildHero()),

          if (_mainTab == 0 || _mainTab == 2) ...[
            // 3. Merchants horizontal slide+fade
            SliverToBoxAdapter(child: SectionHeader(title: s('featured_merchants'))),
            SliverToBoxAdapter(
              child: merchants.when(
                data: (list) => _MerchantsSlideRow(merchants: list, lang: lang, onTap: _openMerchant),
                loading: () => const _ShimmerRow(),
                error: (_, __) => const SizedBox(height: 120),
              ),
            ),

            // 4. Categories from backend
            SliverToBoxAdapter(child: SectionHeader(title: s('categories'))),
            SliverToBoxAdapter(child: _CategoriesRow(onSelect: _openCategory)),

            // 5. New products - slide+fade, "see all" navigates to CategoryScreen
            SliverToBoxAdapter(
              child: SectionHeader(
                title: s('new_arrivals'),
                seeAllLabel: s('see_all'),
                onSeeAll: () => _openCategory(null),
              ),
            ),
            newProducts.when(
              data: (list) {
                final items = _mainTab == 2
                    ? list.where((p) => (p.discount ?? 0) > 0).toList()
                    : list.where((p) => p.isNew).toList();
                return _HorizontalProductsSlide(products: items.take(10).toList(), lang: lang, onTap: _openProduct);
              },
              loading: () => const SliverToBoxAdapter(child: _ShimmerHorizontal()),
              error: (_, __) => const SliverToBoxAdapter(child: SizedBox(height: 8)),
            ),

            // 6. Products with offers - slide+fade, "see all" navigates to CategoryScreen offers
            SliverToBoxAdapter(
              child: SectionHeader(
                title: s('products_with_offers'),
                seeAllLabel: s('see_all'),
                onSeeAll: () => _openCategory(null),
              ),
            ),
            offerProducts.when(
              data: (list) {
                final items = list.where((p) => (p.discount ?? 0) > 0).toList();
                return _HorizontalProductsSlide(products: items.take(10).toList(), lang: lang, onTap: _openProduct);
              },
              loading: () => const SliverToBoxAdapter(child: _ShimmerHorizontal()),
              error: (_, __) => const SliverToBoxAdapter(child: SizedBox(height: 8)),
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
    return SliverToBoxAdapter(
      child: SafeArea(
        bottom: false,
        child: Container(
          color: AppColors.bg,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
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
            activeIndex: _heroPage.clamp(0, _heroSlides.length - 1),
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

  void _openMerchant(MerchantModel m) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => MerchantScreen(merchant: m)));
  }

  void _openProduct(ProductModel p) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ProductScreen(product: p)));
  }

  void _openCategory(String? category) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, animation, __) => CategoryScreen(initialCategory: category),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0.05, 0), end: Offset.zero)
                  .animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }
}

// ── Merchants horizontal row with fade+slide animation ─────────────────────────
class _MerchantsSlideRow extends StatefulWidget {
  final List<MerchantModel> merchants;
  final String lang;
  final ValueChanged<MerchantModel> onTap;

  const _MerchantsSlideRow({required this.merchants, required this.lang, required this.onTap});

  @override
  State<_MerchantsSlideRow> createState() => _MerchantsSlideRowState();
}

class _MerchantsSlideRowState extends State<_MerchantsSlideRow> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0.12, 0), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.merchants.isEmpty) return const SizedBox(height: 8);
    final featured = widget.merchants.where((m) => m.featured || m.isVerified).take(6).toList();
    final list = featured.isEmpty ? widget.merchants.take(6).toList() : featured;

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: SizedBox(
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
                  lang: widget.lang,
                  onTap: () => widget.onTap(list[i]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Categories horizontal row from backend ─────────────────────────────────────
class _CategoriesRow extends ConsumerWidget {
  final ValueChanged<String> onSelect;

  const _CategoriesRow({required this.onSelect});

  static const _categoryEmojis = <String, String>{
    'beverages': '🥤',
    'مشروبات': '🥤',
    'snacks': '🍬',
    'وجبات خفيفة': '🍬',
    'household': '🧴',
    'منزلية': '🧴',
    'cleaning': '🧹',
    'تنظيف': '🧹',
    'canned': '🥫',
    'معلبات': '🥫',
    'frozen': '🧊',
    'مجمدات': '🧊',
    'dairy': '🥛',
    'ألبان': '🥛',
    'bakery': '🍞',
    'مخبوزات': '🍞',
    'meat': '🥩',
    'لحوم': '🥩',
    'produce': '🥦',
    'خضروات': '🥦',
    'sweets': '🍭',
    'حلويات': '🍭',
    'personal care': '🧼',
    'عناية شخصية': '🧼',
    'عام': '🛒',
    'general': '🛒',
  };

  String _emoji(String cat) => _categoryEmojis[cat.toLowerCase()] ?? _categoryEmojis[cat] ?? '📦';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesProvider);
    return categoriesAsync.when(
      data: (cats) => SizedBox(
        height: 100,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          itemCount: cats.length,
          itemBuilder: (ctx, i) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => onSelect(cats[i]),
              child: Column(
                children: [
                  Container(
                    width: 60, height: 60,
                    decoration: BoxDecoration(
                      color: AppColors.primaryPale,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Center(child: Text(_emoji(cats[i]), style: const TextStyle(fontSize: 26))),
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    width: 60,
                    child: Text(
                      cats[i],
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSec),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      loading: () => const SizedBox(height: 100),
      error: (_, __) => const SizedBox(height: 8),
    );
  }
}

// ── Horizontal products slide with fade+slide per item ─────────────────────────
class _HorizontalProductsSlide extends StatelessWidget {
  final List<ProductModel> products;
  final String lang;
  final ValueChanged<ProductModel> onTap;

  const _HorizontalProductsSlide({required this.products, required this.lang, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return const SliverToBoxAdapter(child: SizedBox(height: 8));
    return SliverToBoxAdapter(
      child: SizedBox(
        height: 230,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          itemCount: products.length,
          itemBuilder: (ctx, i) => _FadeSlideItem(
            index: i,
            child: SizedBox(
              width: 150,
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: ProductCard(
                  product: products[i],
                  lang: lang,
                  onTap: () => onTap(products[i]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Fade+slide animated item ───────────────────────────────────────────────────
class _FadeSlideItem extends StatefulWidget {
  final int index;
  final Widget child;

  const _FadeSlideItem({required this.index, required this.child});

  @override
  State<_FadeSlideItem> createState() => _FadeSlideItemState();
}

class _FadeSlideItemState extends State<_FadeSlideItem> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0.15, 0), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    Future.delayed(Duration(milliseconds: 50 * (widget.index % 8)), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _fade,
        child: SlideTransition(position: _slide, child: widget.child),
      );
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
                  style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.85)),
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
        width: 42, height: 42,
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
          decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}

class _ShimmerHorizontal extends StatelessWidget {
  const _ShimmerHorizontal();
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 230,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 5,
        itemBuilder: (_, __) => Container(
          width: 150,
          margin: const EdgeInsets.only(right: 12),
          decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(16)),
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
        crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 0.72,
      ),
      itemCount: 6,
      itemBuilder: (_, __) => Container(
        decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
