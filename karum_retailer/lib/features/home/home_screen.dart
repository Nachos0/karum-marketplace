import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/widgets/custom_header.dart';
import '../../core/widgets/product_card.dart';
import '../../core/widgets/merchant_card.dart';
import '../category/category_screen.dart';
import '../products/product_provider.dart';
import '../products/category_provider.dart';
import 'dart:async';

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
  final List<String> subCategories = ['الكل', 'منتجات الألبان', 'المعلبات', 'المشروبات', 'السكاكر والحلويات', 'الاجباس والمكسرات', 'الزيوت', 'ايسكريم', 'صلصات وتتبيلات', 'المنتجات المثلجة', 'المنضفات', 'الكوزمتك'];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 3), (Timer timer) {
      if (_currentPage < 2) {
        _currentPage++;
      } else {
        _currentPage = 0;
      }

      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        );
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
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: CustomHeader(showBackButton: false)),
          
          SliverToBoxAdapter(
            child: SizedBox(
              height: 110,
              child: Consumer(
                builder: (context, ref, _) {
                  final categories = ref.watch(categoryListProvider);
                  final selected = ref.watch(selectedCategoryProvider);
                  
                  return ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: mainCategories.length,
                    itemBuilder: (context, index) {
                      final title = mainCategories[index];
                      final isSelected = index == 0;
                      
                      return Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: GestureDetector(
                          onTap: () {
                            if (index == 1) { // الشركات -> Merchants
                              // TODO: Route to full merchants list or scroll
                            }
                          },
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 65, height: 65,
                                decoration: BoxDecoration(
                                  color: isSelected ? const Color(0xFFB87333) : const Color(0xFFF4F6F8),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  index == 1 ? Icons.storefront : (index == 2 ? Icons.local_offer : Icons.category), 
                                  color: isSelected ? Colors.white : Colors.grey
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(title, style: TextStyle(fontWeight: isSelected ? FontWeight.w900 : FontWeight.bold, fontSize: 13, color: isSelected ? const Color(0xFFB87333) : Colors.black)),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: SizedBox(
              height: 150,
              child: PageView.builder(
                controller: _pageController,
                itemCount: 3,
                itemBuilder: (context, index) {
                  final titles = ['خصومات الجملة', 'عروض الموسم', 'شحن مجاني'];
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [Color(0xFFB87333), Color(0xFFDCA77C)],
                        begin: Alignment.centerRight,
                        end: Alignment.centerLeft,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      titles[index], 
                      style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)
                    ),
                  );
                },
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: SizedBox(
              height: 100,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: subCategories.length,
                itemBuilder: (context, index) {
                  final title = subCategories[index];
                  return Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: InkWell(
                      onTap: () {
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => CategoryScreen(initialSubCategory: title == 'الكل' ? null : title)));
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            color: const Color(0xFFF4F6F8),
                            child: const Icon(Icons.fastfood, color: Colors.grey),
                          ),
                          const SizedBox(height: 4),
                          Text(title, style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text('المنتجات المشهورة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          SliverToBoxAdapter(
            child: ref.watch(filteredProductsProvider).when(
              data: (products) => products.isEmpty ? const SizedBox(height: 260, child: Center(child: Text('عفوا، لا توجد منتجات لهذ القسم'))) : SizedBox(
                height: 260,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(right: 16),
                  itemCount: products.length,
                  itemBuilder: (context, index) => ProductCard(product: products[index]),
                ),
              ),
              loading: () => const SizedBox(height: 260, child: Center(child: CircularProgressIndicator())),
              error: (e, s) => const SizedBox(height: 260, child: Center(child: Text('خطأ في الاتصال'))),
            ),
          ),
          
          const SliverToBoxAdapter(child: SizedBox(height: 8)),
          
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text('المنتجات المختارة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          SliverToBoxAdapter(
            child: ref.watch(filteredProductsProvider).when(
              data: (products) => products.isEmpty ? const SizedBox(height: 260, child: Center(child: Text('عفوا، لا توجد منتجات لهذ القسم'))) : SizedBox(
                height: 260,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(right: 16),
                  itemCount: products.length,
                  // Reverse list just for visual variety in the second block
                  itemBuilder: (context, index) => ProductCard(product: products[products.length - 1 - index]),
                ),
              ),
              loading: () => const SizedBox(height: 260, child: Center(child: CircularProgressIndicator())),
              error: (e, s) => const SizedBox(height: 260, child: Center(child: Text('خطأ في الاتصال'))),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 24)),

          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text('أفضل التجار', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          SliverList(
            delegate: SliverChildListDelegate([
              const MerchantCard(name: 'شركة الأغذية الوطنية', imageUrl: 'https://via.placeholder.com/600x300', rating: 4.8, id: 1),
              const MerchantCard(name: 'مخازن المنظفات الكبرى', imageUrl: 'https://via.placeholder.com/600x300', rating: 4.5, id: 2),
              const MerchantCard(name: 'أسواق التجزئة الذهبية', imageUrl: 'https://via.placeholder.com/600x300', rating: 4.2, id: 3),
              const SizedBox(height: 40),
            ]),
          ),
        ],
      ),
    );
  }
}
