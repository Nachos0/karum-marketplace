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
import '../profile/points_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _heroCtrl = PageController();
  int _heroPage = 0;
  int _mainTab = 0;

  // Wedge dismiss state (session only)
  bool _dismissedMorning = false;
  bool _dismissedOrderOnWay = false;

  static const _heroSlides = [
    _HeroSlide(
      titleAr: 'أسرع توصيل في البصرة',
      subtitleAr: 'أسعار الجملة، يوصل لبقالتك',
      color1: AppColors.primary, color2: AppColors.primaryLight, emoji: '📦',
    ),
    _HeroSlide(
      titleAr: 'موردون جدد',
      subtitleAr: 'اكتشف موردين موثقين هذا الأسبوع',
      color1: AppColors.blue, color2: AppColors.accentDark, emoji: '🏪',
    ),
    _HeroSlide(
      titleAr: 'اشتري أكثر، وفّر أكثر',
      subtitleAr: 'أسعار متدرجة على أكثر من ٥٠٠ منتج',
      color1: AppColors.purple, color2: Color(0xFF9333EA), emoji: '💰',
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
    final newProductsAsync = ref.watch(newProductsProvider);
    final specialsAsync = ref.watch(specialProductsProvider);
    final activeOrder = ref.watch(activeOrderProvider);
    final promotions = ref.watch(promotionsProvider);
    final profile = ref.watch(retailerProfileProvider);
    final reorderSuggestions = ref.watch(reorderSuggestionsProvider);
    final categories = ref.watch(categoriesProvider);

    final hour = DateTime.now().hour;
    final showMorning = !_dismissedMorning && hour >= 6 && hour < 12;

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildAppBar(context, lang, s, profile),
          SliverToBoxAdapter(child: _buildTabs(s)),

          // Quick Action Cards ABOVE the slideshow
          SliverToBoxAdapter(
            child: _QuickActionCards(
              lang: lang,
              promotions: promotions.valueOrNull ?? [],
              categories: categories.valueOrNull ?? [],
              activeOrder: activeOrder.valueOrNull,
              reorderSuggestions: reorderSuggestions.valueOrNull ?? [],
              profile: profile.valueOrNull,
              onNavigate: _handleQuickAction,
            ),
          ),

          SliverToBoxAdapter(child: _buildHero()),

          // Morning greeting wedge
          if (showMorning)
            SliverToBoxAdapter(
              child: WedgeCard(
                text: AppStrings.t(lang, 'wedge_morning').replaceAll('{x}', '5'),
                icon: '☀️',
                onDismiss: () => setState(() => _dismissedMorning = true),
              ),
            ),

          // Active order wedge
          if (!_dismissedOrderOnWay)
            activeOrder.whenData((order) {
              if (order == null) return const SliverToBoxAdapter(child: SizedBox.shrink());
              final status = order['status'] as String? ?? '';
              if (status == 'OutForDelivery' || status == 'Preparing') {
                return SliverToBoxAdapter(
                  child: WedgeCard(
                    text: AppStrings.t(lang, 'wedge_order_on_way'),
                    icon: '📦',
                    onDismiss: () => setState(() => _dismissedOrderOnWay = true),
                    onTap: () => _navigateToTab(3),
                  ),
                );
              }
              return const SliverToBoxAdapter(child: SizedBox.shrink());
            }).valueOrNull ?? const SliverToBoxAdapter(child: SizedBox.shrink()),

          if (_mainTab == 0 || _mainTab == 2) ...[
            SliverToBoxAdapter(child: SectionHeader(title: s('featured_merchants'))),
            SliverToBoxAdapter(
              child: merchants.when(
                data: (list) => _MerchantsSlideRow(merchants: list, lang: lang, onTap: _openMerchant),
                loading: () => const _WarmShimmerRow(),
                error: (_, __) => const SizedBox(height: 120),
              ),
            ),
            SliverToBoxAdapter(child: SectionHeader(title: s('categories'))),
            SliverToBoxAdapter(child: _CategoriesRow(onSelect: _openCategory)),
            SliverToBoxAdapter(
              child: SectionHeader(
                title: _mainTab == 2 ? s('products_with_offers') : s('new_arrivals'),
                seeAllLabel: s('see_all'),
                onSeeAll: () => _openCategory(null),
              ),
            ),
            if (_mainTab == 2)
              specialsAsync.when(
                data: (list) => _HorizontalProductsSlide(products: list.take(10).toList(), lang: lang, onTap: _openProduct),
                loading: () => const SliverToBoxAdapter(child: _WarmShimmerHorizontal()),
                error: (_, __) => const SliverToBoxAdapter(child: SizedBox(height: 8)),
              )
            else
              newProductsAsync.when(
                data: (list) => _HorizontalProductsSlide(products: list.take(10).toList(), lang: lang, onTap: _openProduct),
                loading: () => const SliverToBoxAdapter(child: _WarmShimmerHorizontal()),
                error: (_, __) => const SliverToBoxAdapter(child: SizedBox(height: 8)),
              ),
            SliverToBoxAdapter(
              child: SectionHeader(
                title: s('products_with_offers'),
                seeAllLabel: s('see_all'),
                onSeeAll: () => _openCategory(null),
              ),
            ),
            specialsAsync.when(
              data: (list) => _HorizontalProductsSlide(products: list.take(10).toList(), lang: lang, onTap: _openProduct),
              loading: () => const SliverToBoxAdapter(child: _WarmShimmerHorizontal()),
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
                      child: MerchantCardWidget(merchant: list[i], lang: lang, onTap: () => _openMerchant(list[i])),
                    ),
                    childCount: list.length,
                  ),
                ),
              ),
              loading: () => const SliverToBoxAdapter(child: _WarmShimmerGrid()),
              error: (_, __) => const SliverToBoxAdapter(child: SizedBox()),
            ),

          const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
        ],
      ),
    );
  }

  Widget _buildAppBar(BuildContext context, String lang, String Function(String) s, AsyncValue profile) {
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
              dotHeight: 6, dotWidth: 6,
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
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: active ? Colors.white : AppColors.textSec),
              ),
            ),
          );
        }),
      ),
    );
  }

  void _openMerchant(MerchantModel m) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => MerchantScreen(merchant: m)));

  void _openProduct(ProductModel p) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => ProductScreen(product: p)));

  void _openCategory(String? category) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, animation, __) => CategoryScreen(initialCategory: category),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0.05, 0), end: Offset.zero)
                .animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
            child: child,
          ),
        ),
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  void _handleQuickAction(String action) {
    switch (action) {
      case 'promotions':
        _openCategory(null);
        break;
      case 'cleaning':
        final cats = ref.read(categoriesProvider).valueOrNull ?? [];
        final cat = cats.firstWhere(
          (c) => c.contains('تنظيف') || c.toLowerCase().contains('clean'),
          orElse: () => '',
        );
        _openCategory(cat.isNotEmpty ? cat : null);
        break;
      case 'points':
        Navigator.push(context, MaterialPageRoute(builder: (_) => const PointsScreen()));
        break;
      case 'order':
        _navigateToTab(3);
        break;
      case 'browse':
        _openCategory(null);
        break;
      case 'reorder':
        _navigateToTab(3);
        break;
    }
  }

  void _navigateToTab(int index) {
    ref.read(tabIndexProvider.notifier).state = index;
  }
}

// ── Quick Action Cards ─────────────────────────────────────────────────────────
class _QuickActionCards extends StatefulWidget {
  final String lang;
  final List<dynamic> promotions;
  final List<String> categories;
  final Map<String, dynamic>? activeOrder;
  final List<dynamic> reorderSuggestions;
  final Map<String, dynamic>? profile;
  final void Function(String) onNavigate;

  const _QuickActionCards({
    required this.lang,
    required this.promotions,
    required this.categories,
    required this.activeOrder,
    required this.reorderSuggestions,
    required this.profile,
    required this.onNavigate,
  });

  @override
  State<_QuickActionCards> createState() => _QuickActionCardsState();
}

class _QuickActionCardsState extends State<_QuickActionCards> with TickerProviderStateMixin {
  late final List<AnimationController> _controllers;
  late final List<Animation<double>> _scales;
  late final List<Animation<double>> _fades;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(4, (i) => AnimationController(
      vsync: this, duration: const Duration(milliseconds: 400),
    ));
    _scales = _controllers.map((c) => Tween<double>(begin: 0.85, end: 1.0)
        .animate(CurvedAnimation(parent: c, curve: Curves.easeOutBack))).toList();
    _fades = _controllers.map((c) => CurvedAnimation(parent: c, curve: Curves.easeOut)).toList();

    for (var i = 0; i < _controllers.length; i++) {
      Future.delayed(Duration(milliseconds: i * 80), () {
        if (mounted) _controllers[i].forward();
      });
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = (String k) => AppStrings.t(widget.lang, k);
    final promoCount = widget.promotions.length;
    final pointsBalance = widget.profile?['pointsBalance'] as int? ?? 0;
    final pointsToNext = widget.profile?['pointsToNextReward'] as int? ?? 500;

    // Determine second card (cleaning or first available category)
    final cleaningCat = widget.categories.firstWhere(
      (c) => c.contains('تنظيف') || c.toLowerCase().contains('clean'),
      orElse: () => widget.categories.isNotEmpty ? widget.categories.first : 'تنظيف',
    );
    final cleaningCount = 0; // product count would need separate call

    // Card 4 state
    String card4Action = 'browse';
    String card4Label = s('discover_new');
    String card4Sub = s('new_products');
    String card4Icon = '🔍';
    List<Color> card4Colors = [AppColors.primary, AppColors.primaryLight];
    if (widget.activeOrder != null) {
      final status = widget.activeOrder!['status'] as String? ?? '';
      card4Action = 'order';
      card4Label = s('track_order');
      card4Icon = '📦';
      final statusMap = {
        'Pending': 'قيد الانتظار',
        'Accepted': 'تم القبول ✓',
        'Preparing': 'جاري التجهيز',
        'OutForDelivery': 'في الطريق 🚗',
      };
      card4Sub = statusMap[status] ?? status;
      card4Colors = [AppColors.green, const Color(0xFF15803D)];
    } else if (widget.reorderSuggestions.isNotEmpty) {
      card4Action = 'browse';
      card4Label = s('time_to_order');
      card4Icon = '🔄';
      final name = widget.reorderSuggestions.first['productName'] as String? ?? '';
      card4Sub = name.isNotEmpty ? name : s('new_products');
      card4Colors = [AppColors.purple, const Color(0xFF6D28D9)];
    }

    final cards = [
      _CardData(
        gradientColors: [AppColors.primaryLight, AppColors.primary],
        icon: '🏷️',
        label: s('best_prices'),
        subtitle: promoCount > 0 ? '$promoCount ${s('offers_today')}' : s('browse_offers'),
        action: 'promotions',
      ),
      _CardData(
        gradientColors: [AppColors.blue, AppColors.blueDark],
        icon: '✨',
        label: cleaningCat,
        subtitle: s('browse_offers'),
        action: 'cleaning',
      ),
      _CardData(
        gradientColors: [AppColors.amber, AppColors.gold],
        icon: '⭐',
        label: s('your_points'),
        subtitle: pointsBalance > 0 ? '$pointsBalance نقطة' : s('start_collecting'),
        action: 'points',
        pointsProgress: pointsBalance > 0 ? (pointsBalance % (pointsToNext + pointsBalance)) / (pointsToNext + pointsBalance).toDouble() : 0.0,
      ),
      _CardData(
        gradientColors: card4Colors,
        icon: card4Icon,
        label: card4Label,
        subtitle: card4Sub,
        action: card4Action,
      ),
    ];

    return SizedBox(
      height: 130,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: cards.length,
        itemBuilder: (ctx, i) => FadeTransition(
          opacity: _fades[i],
          child: ScaleTransition(
            scale: _scales[i],
            child: _QuickCard(
              data: cards[i],
              onTap: () => widget.onNavigate(cards[i].action),
            ),
          ),
        ),
      ),
    );
  }
}

class _CardData {
  final List<Color> gradientColors;
  final String icon;
  final String label;
  final String subtitle;
  final String action;
  final double pointsProgress;

  const _CardData({
    required this.gradientColors,
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.action,
    this.pointsProgress = 0.0,
  });
}

class _QuickCard extends StatefulWidget {
  final _CardData data;
  final VoidCallback onTap;
  const _QuickCard({required this.data, required this.onTap});

  @override
  State<_QuickCard> createState() => _QuickCardState();
}

class _QuickCardState extends State<_QuickCard> with SingleTickerProviderStateMixin {
  late final AnimationController _pressCtrl;
  late final Animation<double> _pressScale;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 150));
    _pressScale = Tween<double>(begin: 1.0, end: 0.95).animate(CurvedAnimation(parent: _pressCtrl, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _pressCtrl.forward(),
      onTapUp: (_) {
        _pressCtrl.reverse();
        widget.onTap();
      },
      onTapCancel: () => _pressCtrl.reverse(),
      child: ScaleTransition(
        scale: _pressScale,
        child: Container(
          width: 100, height: 100,
          margin: const EdgeInsets.only(right: 12),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: widget.data.gradientColors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: widget.data.gradientColors.last.withOpacity(0.35),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Stack(
            children: [
              if (widget.data.pointsProgress > 0)
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: CircularProgressIndicator(
                      value: widget.data.pointsProgress,
                      strokeWidth: 2.5,
                      backgroundColor: Colors.white.withOpacity(0.2),
                      valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.data.icon, style: const TextStyle(fontSize: 22)),
                    const Spacer(),
                    Text(
                      widget.data.label,
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white, height: 1.2),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.data.subtitle,
                      style: TextStyle(fontSize: 10, color: Colors.white.withOpacity(0.85), height: 1.2),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Merchants horizontal row ───────────────────────────────────────────────────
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
  void dispose() { _ctrl.dispose(); super.dispose(); }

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
                child: MerchantCardWidget(merchant: list[i], lang: widget.lang, onTap: () => widget.onTap(list[i])),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Categories row ─────────────────────────────────────────────────────────────
class _CategoriesRow extends ConsumerWidget {
  final ValueChanged<String> onSelect;
  const _CategoriesRow({required this.onSelect});

  static const _categoryEmojis = <String, String>{
    'beverages': '🥤', 'مشروبات': '🥤',
    'snacks': '🍬', 'وجبات خفيفة': '🍬',
    'household': '🧴', 'منزلية': '🧴',
    'cleaning': '🧹', 'تنظيف': '🧹',
    'canned': '🥫', 'معلبات': '🥫',
    'frozen': '🧊', 'مجمدات': '🧊',
    'dairy': '🥛', 'ألبان': '🥛',
    'bakery': '🍞', 'مخبوزات': '🍞',
    'meat': '🥩', 'لحوم': '🥩',
    'produce': '🥦', 'خضروات': '🥦',
    'sweets': '🍭', 'حلويات': '🍭',
    'personal care': '🧼', 'عناية شخصية': '🧼',
    'عام': '🛒', 'general': '🛒',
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
                    child: Text(cats[i],
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSec),
                      textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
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

// ── Horizontal products slide ──────────────────────────────────────────────────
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
                child: ProductCard(product: products[i], lang: lang, onTap: () => onTap(products[i])),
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
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _fade, child: SlideTransition(position: _slide, child: widget.child));
}

// ── Hero ───────────────────────────────────────────────────────────────────────
class _HeroSlide {
  final String titleAr, subtitleAr;
  final Color color1, color2;
  final String emoji;
  const _HeroSlide({required this.titleAr, required this.subtitleAr, required this.color1, required this.color2, required this.emoji});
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
        gradient: LinearGradient(colors: [slide.color1, slide.color2], begin: Alignment.topLeft, end: Alignment.bottomRight),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned(right: -20, bottom: -20, child: Text(slide.emoji, style: const TextStyle(fontSize: 100))),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(slide.titleAr, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white, height: 1.1)),
                const SizedBox(height: 8),
                Text(slide.subtitleAr, style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(0.85))),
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
          color: AppColors.surface, shape: BoxShape.circle,
          border: Border.all(color: AppColors.border),
          boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.08), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: const Icon(Icons.notifications_outlined, color: AppColors.text, size: 20),
      ),
    );
  }
}

// ── Warm shimmer placeholders ──────────────────────────────────────────────────
class _WarmShimmerRow extends StatelessWidget {
  const _WarmShimmerRow();
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 200,
    child: ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: 4,
      itemBuilder: (_, __) => _ShimmerBox(width: 200, height: 190, margin: const EdgeInsets.only(right: 12)),
    ),
  );
}

class _WarmShimmerHorizontal extends StatelessWidget {
  const _WarmShimmerHorizontal();
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 230,
    child: ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: 5,
      itemBuilder: (_, __) => _ShimmerBox(width: 150, height: 220, margin: const EdgeInsets.only(right: 12)),
    ),
  );
}

class _WarmShimmerGrid extends StatelessWidget {
  const _WarmShimmerGrid();
  @override
  Widget build(BuildContext context) => GridView.builder(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    padding: const EdgeInsets.symmetric(horizontal: 16),
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 0.72),
    itemCount: 6,
    itemBuilder: (_, __) => _ShimmerBox(width: double.infinity, height: double.infinity),
  );
}

class _ShimmerBox extends StatefulWidget {
  final double width, height;
  final EdgeInsets? margin;
  const _ShimmerBox({required this.width, required this.height, this.margin});

  @override
  State<_ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<_ShimmerBox> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        width: widget.width, height: widget.height,
        margin: widget.margin,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            colors: [
              Color.lerp(const Color(0xFFFDF6EC), const Color(0xFFF5E6D0), _anim.value)!,
              Color.lerp(const Color(0xFFF5E6D0), const Color(0xFFFDF6EC), _anim.value)!,
            ],
          ),
        ),
      ),
    );
  }
}
