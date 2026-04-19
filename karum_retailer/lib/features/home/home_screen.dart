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

// ── Category images (high-quality Unsplash) ───────────────────────────────────
const Map<String, String> _catImages = {
  'الكل': 'https://images.unsplash.com/photo-1542838132-92c53300491e?w=120&q=80',
  'منتجات الألبان': 'https://images.unsplash.com/photo-1628088062854-d1870b4553da?w=120&q=80',
  'المعلبات': 'https://images.unsplash.com/photo-1584568694244-14fbdf83bd30?w=120&q=80',
  'المشروبات': 'https://images.unsplash.com/photo-1596803244535-925769f389fc?w=120&q=80',
  'السكاكر والحلويات': 'https://images.unsplash.com/photo-1582058091505-f87a2e55a40f?w=120&q=80',
  'الاجباس والمكسرات': 'https://images.unsplash.com/photo-1599599810769-bcde5a160d32?w=120&q=80',
  'الزيوت': 'https://images.unsplash.com/photo-1474979266404-7eaacbcd87c5?w=120&q=80',
  'ايسكريم': 'https://images.unsplash.com/photo-1557142046-c704a3adf364?w=120&q=80',
  'صلصات وتتبيلات': 'https://images.unsplash.com/photo-1472476443507-c7a5948772fc?w=120&q=80',
  'المنتجات المثلجة': 'https://images.unsplash.com/photo-1603048588665-791ca8aea617?w=120&q=80',
  'المنضفات': 'https://images.unsplash.com/photo-1584813470613-5b1c1cad3d69?w=120&q=80',
  'الكوزمتك': 'https://images.unsplash.com/photo-1596462502278-27bfdc403348?w=120&q=80',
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
                    final imgUrl = _catImages[title] ?? _catImages['الكل']!;
                    return Padding(
                      padding: const EdgeInsets.only(left: 16),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () {
                          Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => CategoryScreen(
                                  initialSubCategory:
                                      title == 'الكل' ? null : title)));
                        },
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                imgUrl,
                                width: 60,
                                height: 60,
                                fit: BoxFit.cover,
                                errorBuilder: (c, e, s) => Container(
                                  width: 60,
                                  height: 60,
                                  color: const Color(0xFFF4F6F8),
                                  child: const Icon(Icons.fastfood,
                                      color: Colors.grey),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(title,
                                style: const TextStyle(fontSize: 11)),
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
