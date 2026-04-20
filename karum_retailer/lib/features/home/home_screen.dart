import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/widgets/custom_header.dart';
import '../../core/widgets/product_card.dart';
import '../../core/widgets/merchant_card.dart';
import '../category/category_screen.dart';
import '../products/product_provider.dart';
import '../products/category_provider.dart';
import '../merchants/merchant_provider.dart';
import 'dart:async';

// ── Main category state (الكل / الشركات / عروض) ───────────────────────────────
final mainCategoryProvider = StateProvider<int>((ref) => 0);

// ── Category config (emoji + gradient, instant render — no network needed) ─────
const Map<String, Map<String, dynamic>> _catConfig = {
  'الكل':               {'emoji': '🛒', 'c1': Color(0xFFB87333), 'c2': Color(0xFF7A4A1E)},
  'منتجات الألبان':   {'emoji': '🧀', 'c1': Color(0xFF42A5F5), 'c2': Color(0xFF1565C0)},
  'المعلبات':      {'emoji': '🥫', 'c1': Color(0xFFEF5350), 'c2': Color(0xFFB71C1C)},
  'المشروبات':     {'emoji': '🧃', 'c1': Color(0xFF26C6DA), 'c2': Color(0xFF00838F)},
  'السكاكر والحلويات': {'emoji': '🍬', 'c1': Color(0xFFEC407A), 'c2': Color(0xFFAD1457)},
  'الاجباس والمكسرات': {'emoji': '🥜', 'c1': Color(0xFFFF7043), 'c2': Color(0xFFBF360C)},
  'الزيوت':          {'emoji': '🫙', 'c1': Color(0xFF66BB6A), 'c2': Color(0xFF2E7D32)},
  'ايسكريم':        {'emoji': '🍦', 'c1': Color(0xFFAB47BC), 'c2': Color(0xFF6A1B9A)},
  'صلصات وتتبيلات':  {'emoji': '🌿', 'c1': Color(0xFFD4E157), 'c2': Color(0xFF9E9D24)},
  'المنتجات المثلجة': {'emoji': '❄️',  'c1': Color(0xFF4DD0E1), 'c2': Color(0xFF006064)},
  'المنضفات':      {'emoji': '🧼', 'c1': Color(0xFF78909C), 'c2': Color(0xFF37474F)},
  'الكوزمتك':       {'emoji': '💄', 'c1': Color(0xFFF48FB1), 'c2': Color(0xFFC2185B)},
};

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final PageController _pageController = PageController();
  Timer? _timer;
  int _currentPage = 0;

  final List<String> mainCategories = ['الكل', 'الشركات', 'عروض'];
  final List<String> subCategories = [
    'الكل', 'منتجات الألبان', 'المعلبات', 'المشروبات',
    'السكاكر والحلويات', 'الاجباس والمكسرات', 'الزيوت', 'ايسكريم',
    'صلصات وتتبيلات', 'المنتجات المثلجة', 'المنضفات', 'الكوزمتك'
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 3), (t) {
      _currentPage = (_currentPage + 1) % 3;
      if (_pageController.hasClients) {
        _pageController.animateToPage(_currentPage,
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOut);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mainCatIndex = ref.watch(mainCategoryProvider);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: CustomHeader(showBackButton: false)),

          // ── Main Category Tabs (الكل / الشركات / عروض) ─────────────────────
          SliverToBoxAdapter(
            child: SizedBox(
              height: 110,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: mainCategories.length,
                itemBuilder: (context, index) {
                  final title = mainCategories[index];
                  final isSelected = index == mainCatIndex;
                  return Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: GestureDetector(
                      onTap: () => ref.read(mainCategoryProvider.notifier).state = index,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 65, height: 65,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFFB87333)
                                  : const Color(0xFFF4F6F8),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              index == 1
                                  ? Icons.storefront
                                  : (index == 2 ? Icons.local_offer : Icons.grid_view),
                              color: isSelected ? Colors.white : Colors.grey,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(title,
                              style: TextStyle(
                                  fontWeight: isSelected
                                      ? FontWeight.w900
                                      : FontWeight.bold,
                                  fontSize: 13,
                                  color: isSelected
                                      ? const Color(0xFFB87333)
                                      : Colors.black)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // ── عروض view ───────────────────────────────────────────────────────
          if (mainCatIndex == 2)
            const SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.local_offer_outlined, size: 80, color: Colors.grey),
                    SizedBox(height: 16),
                    Text('لا توجد عروض الآن',
                        style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey)),
                    SizedBox(height: 8),
                    Text('تابعنا لمعرفة أحدث العروض',
                        style: TextStyle(color: Colors.grey)),
                  ],
                ),
              ),
            ),

          // ── الشركات view — only merchant cards ─────────────────────────────
          if (mainCatIndex == 1) ...[
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text('التجار والشركات',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            SliverToBoxAdapter(
              child: ref.watch(merchantsProvider).when(
                    data: (merchants) => merchants.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(40),
                            child: Center(child: Text('لا يوجد تجار مسجلون')))
                        : Column(
                            children: [
                              ...merchants.map((m) => MerchantCard(
                                    merchantId: m.id,
                                    name: m.businessName,
                                    bannerUrl: m.bannerUrl,
                                    logoUrl: m.logoUrl,
                                    rating: 4.5,
                                  )),
                              const SizedBox(height: 40),
                            ],
                          ),
                    loading: () => const SizedBox(
                        height: 120,
                        child: Center(child: CircularProgressIndicator())),
                    error: (e, s) => const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: Text('تعذر تحميل التجار'))),
                  ),
            ),
          ],

          // ── الكل — full layout ──────────────────────────────────────────────
          if (mainCatIndex == 0) ...[
            // Banner slideshow
            SliverToBoxAdapter(
              child: SizedBox(
                height: 150,
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: 3,
                  itemBuilder: (context, index) {
                    final titles = ['خصومات الجملة', 'عروض الموسم', 'شحن مجاني'];
                    return Container(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        gradient: const LinearGradient(
                          colors: [Color(0xFFB87333), Color(0xFFDCA77C)],
                          begin: Alignment.centerRight,
                          end: Alignment.centerLeft,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(titles[index],
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold)),
                    );
                  },
                ),
              ),
            ),

            // Sub categories with real images
            SliverToBoxAdapter(
              child: SizedBox(
                height: 100,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  itemCount: subCategories.length,
                  itemBuilder: (context, index) {
                    final title = subCategories[index];
                    final cfg = _catConfig[title] ?? _catConfig['الكل']!;
                    return Padding(
                      padding: const EdgeInsets.only(left: 16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => CategoryScreen(
                                  initialSubCategory:
                                      title == 'الكل' ? null : title)));
                        },
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 62,
                              height: 62,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [cfg['c1'] as Color, cfg['c2'] as Color],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [
                                  BoxShadow(
                                    color: (cfg['c1'] as Color).withOpacity(0.3),
                                    blurRadius: 6,
                                    offset: const Offset(0, 3),
                                  )
                                ],
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                cfg['emoji'] as String,
                                style: const TextStyle(fontSize: 28),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(title,
                                style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),

            // Products — Popular
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Text('المنتجات المشهورة',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            SliverToBoxAdapter(
              child: ref.watch(filteredProductsProvider).when(
                    data: (products) => products.isEmpty
                        ? const SizedBox(
                            height: 260,
                            child: Center(
                                child: Text('عفوا، لا توجد منتجات')))
                        : SizedBox(
                            height: 260,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.only(right: 16),
                              itemCount: products.length,
                              itemBuilder: (context, index) =>
                                  ProductCard(product: products[index]),
                            ),
                          ),
                    loading: () => const SizedBox(
                        height: 260,
                        child: Center(child: CircularProgressIndicator())),
                    error: (e, s) => const SizedBox(
                        height: 260,
                        child: Center(child: Text('خطأ في الاتصال'))),
                  ),
            ),

            // Products — Selected
            const SliverToBoxAdapter(child: SizedBox(height: 8)),
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Text('المنتجات المختارة',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            SliverToBoxAdapter(
              child: ref.watch(filteredProductsProvider).when(
                    data: (products) => products.isEmpty
                        ? const SizedBox(
                            height: 260,
                            child: Center(child: Text('لا توجد منتجات')))
                        : SizedBox(
                            height: 260,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.only(right: 16),
                              itemCount: products.length,
                              itemBuilder: (context, index) => ProductCard(
                                  product: products[
                                      products.length - 1 - index]),
                            ),
                          ),
                    loading: () => const SizedBox(
                        height: 260,
                        child: Center(child: CircularProgressIndicator())),
                    error: (e, s) => const SizedBox(
                        height: 260,
                        child: Center(child: Text('خطأ في الاتصال'))),
                  ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 24)),

            // Merchants Section
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text('أفضل التجار',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              ),
            ),
            SliverToBoxAdapter(
              child: ref.watch(merchantsProvider).when(
                    data: (merchants) => merchants.isEmpty
                        ? const SizedBox(
                            height: 100,
                            child: Center(
                                child: Text('لا يوجد تجار مسجلون')))
                        : Column(
                            children: [
                              ...merchants.map((m) => MerchantCard(
                                    merchantId: m.id,
                                    name: m.businessName,
                                    bannerUrl: m.bannerUrl,
                                    logoUrl: m.logoUrl,
                                    rating: 4.5,
                                  )),
                              const SizedBox(height: 40),
                            ],
                          ),
                    loading: () => const SizedBox(
                        height: 100,
                        child: Center(child: CircularProgressIndicator())),
                    error: (e, s) => const SizedBox(
                        height: 80,
                        child: Center(child: Text('تعذر تحميل التجار'))),
                  ),
            ),
          ],
        ],
      ),
    );
  }
}
