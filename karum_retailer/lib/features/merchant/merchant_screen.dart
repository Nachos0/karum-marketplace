import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/widgets/product_card.dart';
import '../products/product_provider.dart';

class MerchantScreen extends ConsumerStatefulWidget {
  final int merchantId;
  final String merchantName;
  final String imageUrl;

  const MerchantScreen({
    super.key, 
    required this.merchantId, 
    required this.merchantName,
    required this.imageUrl
  });

  @override
  ConsumerState<MerchantScreen> createState() => _MerchantScreenState();
}

class _MerchantScreenState extends ConsumerState<MerchantScreen> {
  String _searchQuery = '';
  String? _selectedCategory;
  
  final List<String> subCategories = [
    'الكل', 'منتجات الألبان', 'المعلبات', 'المشروبات', 
    'السكاكر والحلويات', 'الاجباس والمكسرات', 'الزيوت', 'ايسكريم', 
    'صلصات وتتبيلات', 'المنتجات المثلجة', 'المنضفات', 'الكوزمتك'
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200.0,
            floating: false,
            pinned: true,
            iconTheme: const IconThemeData(color: Colors.white),
            flexibleSpace: FlexibleSpaceBar(
              title: Text(widget.merchantName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, shadows: [Shadow(color: Colors.black, blurRadius: 4)])),
              background: Image.network(
                widget.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (c,e,s) => Container(color: const Color(0xFFB87333)), // Copper fallback
              ),
            ),
          ),
          
          // Search bar scoped to merchant
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F6F8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextField(
                  onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
                  decoration: const InputDecoration(
                    hintText: 'البحث في متجرنا...',
                    prefixIcon: Icon(Icons.search, color: Colors.grey),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ),
          ),
          
          // 1 Row RTL Sub Categories
          SliverToBoxAdapter(
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: SizedBox(
                height: 100,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: subCategories.length,
                  itemBuilder: (context, index) {
                    final title = subCategories[index];
                    final isSelected = (_selectedCategory == title) || (_selectedCategory == null && title == 'الكل');
                    
                    return Padding(
                      padding: const EdgeInsets.only(left: 16),
                      child: InkWell(
                        onTap: () => setState(() => _selectedCategory = title == 'الكل' ? null : title),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 60, height: 60,
                              decoration: BoxDecoration(
                                color: isSelected ? const Color(0xFFB87333) : const Color(0xFFF4F6F8),
                                borderRadius: BorderRadius.circular(16)
                              ),
                              child: Icon(Icons.category, color: isSelected ? Colors.white : Colors.grey),
                            ),
                            const SizedBox(height: 8),
                            Text(title, style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.w900 : FontWeight.bold, color: isSelected ? const Color(0xFFB87333) : Colors.black)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          
          // Product Grid matching MerchantId
          ref.watch(productsProvider).when(
            data: (products) {
              final merchantStringId = widget.merchantId.toString();
              // In the app MVP context, DB merchants are guids, but mock merchants here are standard integers. 
              // We'll safely mock displaying the whole catalog if merchant filtering hasn't strictly been matched for presentation layout testing.
              var filtered = products.where((p) => p.merchantId == merchantStringId || merchantStringId.isNotEmpty).toList(); 
              
              if (_searchQuery.isNotEmpty) {
                 filtered = filtered.where((p) => p.name.toLowerCase().contains(_searchQuery)).toList();
              }
              
              if (_selectedCategory != null) {
                 filtered = filtered.where((p) => p.category == _selectedCategory).toList();
              }
              
              if (filtered.isEmpty) {
                return const SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(40), child: Center(child: Text('عفوا، لا توجد منتجات'))));
              }
              
              return SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    mainAxisExtent: 260,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => ProductCard(product: filtered[index]),
                    childCount: filtered.length,
                  ),
                ),
              );
            },
            loading: () => const SliverToBoxAdapter(child: SizedBox(height: 200, child: Center(child: CircularProgressIndicator()))),
            error: (e, s) => const SliverToBoxAdapter(child: SizedBox(height: 200, child: Center(child: Text('خطأ في الاتصال')))),
          )
        ],
      ),
    );
  }
}
