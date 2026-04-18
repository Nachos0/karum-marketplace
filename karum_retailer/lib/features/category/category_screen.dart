import 'package:flutter/material.dart';
import '../../shared/widgets/custom_header.dart';
import '../../core/widgets/product_card.dart';

class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key});

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  String? _selectedSubCategory;

  @override
  Widget build(BuildContext context) {
    // Dummy titles representing products matching the Sub-Category filter
    final gridTitles = ['ألبان وأجبان', 'عصائر ومشروبات', 'منظفات وعناية', 'معلبات'];
    
    // Filter logic: if matched, show only the related grid row. If null, show all.
    final renderTitles = _selectedSubCategory != null 
        ? ['منتجات $_selectedSubCategory']
        : gridTitles;

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(
            child: CustomHeader(showBackButton: true),
          ),
          // Mega Tabs: 4 Rows of Subcategories
          SliverToBoxAdapter(
            child: Container(
              height: 480, // 120 per row * 4
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: List.generate(
                  4,
                  (rowIndex) => Expanded(
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: List.generate(
                        6,
                        (colIndex) {
                          final currentId = '${rowIndex + 1}-${colIndex + 1}';
                          final isSelected = _selectedSubCategory == currentId;
                          
                          return Padding(
                            padding: const EdgeInsets.only(left: 16, top: 16),
                            child: InkWell(
                              onTap: () {
                                setState(() {
                                  if (_selectedSubCategory == currentId) {
                                    _selectedSubCategory = null; // Toggle Off
                                  } else {
                                    _selectedSubCategory = currentId; // Toggle On
                                  }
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
                                    child: Icon(Icons.category, color: isSelected ? Colors.white : Colors.grey),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'تفرع $currentId',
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
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final categoryText = renderTitles[index];
                return Column(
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
                        itemCount: 4,
                        itemBuilder: (context, i) => ProductCard(
                          product: {
                            'name': 'منتج لـ $categoryText',
                            'basePriceUSD': 3.5 + i,
                            'id': '${index}_$i',
                            'merchantId': '1'
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                );
              },
              childCount: renderTitles.length,
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }
}
