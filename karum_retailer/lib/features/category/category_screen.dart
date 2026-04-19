import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../shared/widgets/custom_header.dart';
import '../../core/widgets/product_card.dart';
import '../products/product_provider.dart';

class CategoryScreen extends ConsumerStatefulWidget {
  final String? initialSubCategory;
  
  const CategoryScreen({super.key, this.initialSubCategory});

  @override
  ConsumerState<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends ConsumerState<CategoryScreen> {
  String? _selectedSubCategory;

  final List<String> subCategories = [
    'الكل', 'منتجات الألبان', 'المعلبات', 'المشروبات', 
    'السكاكر والحلويات', 'الاجباس والمكسرات', 'الزيوت', 'ايسكريم', 
    'صلصات وتتبيلات', 'المنتجات المثلجة', 'المنضفات', 'الكوزمتك'
  ];

  @override
  void initState() {
    super.initState();
    _selectedSubCategory = widget.initialSubCategory;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(
            child: CustomHeader(showBackButton: true),
          ),
          
          // Mega Tabs: 3 Rows of Subcategories (12 items)
          SliverToBoxAdapter(
            child: Container(
              height: 360, // 3 rows * 120
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: List.generate(
                  3,
                  (rowIndex) => Expanded(
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: List.generate(
                        4,
                        (colIndex) {
                          final itemIndex = (rowIndex * 4) + colIndex;
                          if (itemIndex >= subCategories.length) return const SizedBox();
                          
                          final currentId = subCategories[itemIndex];
                          final isSelected = (_selectedSubCategory == currentId) || (_selectedSubCategory == null && currentId == 'الكل');
                          
                          return Padding(
                            padding: const EdgeInsets.only(left: 16, top: 16),
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  _selectedSubCategory = currentId == 'الكل' ? null : currentId;
                                });
                              },
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 70,
                                    height: 70,
                                    decoration: BoxDecoration(
                                      color: isSelected ? const Color(0xFFB87333) : const Color(0xFFF4F6F8),
                                      borderRadius: BorderRadius.circular(16), 
                                    ),
                                    child: Icon(Icons.fastfood, color: isSelected ? Colors.white : Colors.grey),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    currentId,
                                    style: TextStyle(
                                      fontSize: 12, 
                                      fontWeight: isSelected ? FontWeight.w900 : FontWeight.bold,
                                      color: isSelected ? const Color(0xFFB87333) : Colors.black
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 16)),
          
          // Matrix Products List (Filtered)
          ref.watch(productsProvider).when(
            data: (products) {
              if (products.isEmpty) {
                return const SliverToBoxAdapter(
                  child: Padding(padding: EdgeInsets.all(40), child: Center(child: Text('عفوا، لا توجد منتجات'))),
                );
              }
              
              if (_selectedSubCategory == null) {
                // RTL rows grouped by category
                final grouped = <String, List<dynamic>>{};
                for (var p in products) {
                  grouped.putIfAbsent(p.category, () => []).add(p);
                }
                
                final keys = grouped.keys.toList();
                
                return SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final categoryText = keys[index];
                      final catProducts = grouped[categoryText]!;
                      
                      return Directionality(
                        textDirection: TextDirection.rtl, // RTL enforced for "الكل" mode
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              child: Text(
                                categoryText,
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                            ),
                            SizedBox(
                              height: 260,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                padding: const EdgeInsets.only(right: 16),
                                itemCount: catProducts.length,
                                itemBuilder: (context, i) => ProductCard(product: catProducts[i]),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                        ),
                      );
                    },
                    childCount: keys.length,
                  ),
                );
              } else {
                // 2 Column Grid for selected sub category
                final filtered = products.where((p) => p.category == _selectedSubCategory).toList();
                if (filtered.isEmpty) {
                   return const SliverToBoxAdapter(
                    child: Padding(padding: EdgeInsets.all(40), child: Center(child: Text('عفوا، لا توجد منتجات لهذا القسم'))),
                  );
                }
                
                return SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverGrid(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      mainAxisExtent: 260, // matches product card height
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => ProductCard(product: filtered[index]),
                      childCount: filtered.length,
                    ),
                  ),
                );
              }
            },
            loading: () => const SliverToBoxAdapter(child: SizedBox(height: 260, child: Center(child: CircularProgressIndicator()))),
            error: (e, s) => const SliverToBoxAdapter(child: SizedBox(height: 260, child: Center(child: Text('خطأ في الاتصال')))),
          ),
          
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }
}
