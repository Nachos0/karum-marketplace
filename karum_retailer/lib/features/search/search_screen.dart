import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/widgets/product_card.dart';
import '../../core/widgets/merchant_card.dart';
import '../products/product_provider.dart';
import '../products/category_provider.dart';
import '../search/search_provider.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  late TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    // Pre-populate the search screen textfield natively with whatever query was passed from the Home screen global provider tab routing
    _searchController = TextEditingController(text: ref.read(searchQueryProvider));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the input field in sync if we navigated to this tab and the provider text updated
    ref.listen<String>(searchQueryProvider, (previous, next) {
      if (_searchController.text != next) {
        _searchController.text = next;
      }
    });
    
    final currentQuery = ref.watch(searchQueryProvider).toLowerCase();
    
    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          // Top Header: Active TextField with autofocus
          SliverToBoxAdapter(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: SafeArea(
                bottom: false,
                child: Container(
                  height: 48,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF4F6F8),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: TextField(
                    controller: _searchController,
                    autofocus: true,
                    onChanged: (val) => ref.read(searchQueryProvider.notifier).state = val,
                    decoration: const InputDecoration(
                      hintText: 'البحث عن متجر أو عنصر...',
                      prefixIcon: Icon(Icons.search, color: Colors.grey),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ),
            ),
          ),
          
          // Section 1: Title "بحث سريع"
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text('بحث سريع', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              height: 120, // 1 row
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Consumer(builder: (context, ref, _) {
                final subCategories = ['الكل', 'منتجات الألبان', 'المعلبات', 'المشروبات', 'السكاكر والحلويات', 'الاجباس والمكسرات', 'الزيوت', 'ايسكريم', 'صلصات وتتبيلات', 'المنتجات المثلجة', 'المنضفات', 'الكوزمتك'];
                final selected = ref.watch(selectedCategoryProvider);
                
                return ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: subCategories.length,
                  itemBuilder: (context, index) {
                    final title = subCategories[index];
                    final isSelected = selected == (title == 'الكل' ? null : title);
                    return Padding(
                      padding: const EdgeInsets.only(left: 16, top: 8),
                      child: InkWell(
                        onTap: () => ref.read(selectedCategoryProvider.notifier).state = title == 'الكل' ? null : title,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                                width: 70, height: 70,
                                decoration: BoxDecoration(
                                  color: isSelected ? const Color(0xFFB87333) : const Color(0xFFF4F6F8),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(Icons.flash_on, color: isSelected ? Colors.white : Colors.grey),
                              ),
                              const SizedBox(height: 8),
                              Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: isSelected ? const Color(0xFFB87333) : Colors.black)),
                          ]
                        ),
                      ),
                    );
                  }
                );
              }),
            ),
          ),

          // Section 2: Title "منتجات مقترحة"
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Text('منتجات مقترحة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          ref.watch(searchResultsProvider).when(
            data: (products) {
              if (products.isEmpty) {
                 return const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(40), child: Center(child: Text('عفوا، لا توجد نتائج مطابقة', style: TextStyle(fontSize: 16, color: Colors.grey)))));
              }
              
              return SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    mainAxisExtent: 260, // Fixed height logic
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => ProductCard(product: products[index]),
                    childCount: products.length,
                  ),
                ),
              );
            },
            loading: () => const SliverToBoxAdapter(child: SizedBox(height: 536, child: Center(child: CircularProgressIndicator()))),
            error: (e, s) => const SliverToBoxAdapter(child: SizedBox(height: 536, child: Center(child: Text('خطأ في الاتصال')))),
          ),

          // Section 3: Merchant Cards Vertical List (Filtered by Search Query)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Text('تجار وشركات', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          Builder(
            builder: (context) {
              // Mock real merchants that would normally be fetched from the DB
              final List<Map<String, dynamic>> allMerchants = [
                {'name': 'شركة الأغذية الوطنية', 'id': 1, 'rating': 4.8},
                {'name': 'مخازن المنظفات الكبرى', 'id': 2, 'rating': 4.5},
                {'name': 'أسواق التجزئة الذهبية', 'id': 3, 'rating': 4.2},
                {'name': 'شركة الشرق الأوسط للألبان', 'id': 4, 'rating': 4.9},
                {'name': 'موزع حلويات وسكاكر الجملة', 'id': 5, 'rating': 4.0},
              ];
              
              var displayedMerchants = allMerchants;
              if (currentQuery.isNotEmpty) {
                 displayedMerchants = allMerchants.where((m) => m['name'].toString().toLowerCase().contains(currentQuery)).toList();
              }
              
              if (displayedMerchants.isEmpty) {
                return const SliverToBoxAdapter(
                  child: Padding(
                     padding: EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                     child: Text('لا توجد شركات مسجلة تطابق هذا البحث', style: TextStyle(color: Colors.grey)),
                  ),
                );
              }

              return SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final m = displayedMerchants[index];
                    return MerchantCard(
                      name: m['name'],
                      imageUrl: 'https://via.placeholder.com/600x300',
                      rating: m['rating'],
                      id: m['id'],
                    );
                  },
                  childCount: displayedMerchants.length,
                ),
              );
            }
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }
}
