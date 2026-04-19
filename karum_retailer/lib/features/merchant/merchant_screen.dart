import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/widgets/product_card.dart';
import '../../features/products/product_model.dart';
import '../merchants/merchant_provider.dart';

class MerchantScreen extends ConsumerStatefulWidget {
  final String merchantId;
  final String merchantName;
  final String bannerUrl;
  final String logoUrl;

  const MerchantScreen({
    super.key,
    required this.merchantId,
    required this.merchantName,
    this.bannerUrl = '',
    this.logoUrl = '',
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
    final productsAsync = ref.watch(merchantProductsProvider(widget.merchantId));

    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 220.0,
            floating: false,
            pinned: true,
            iconTheme: const IconThemeData(color: Colors.white),
            flexibleSpace: FlexibleSpaceBar(
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.logoUrl.isNotEmpty)
                    CircleAvatar(
                      radius: 14,
                      backgroundImage: NetworkImage(widget.logoUrl),
                      backgroundColor: Colors.white24,
                    ),
                  if (widget.logoUrl.isNotEmpty) const SizedBox(width: 8),
                  Text(
                    widget.merchantName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      shadows: [Shadow(color: Colors.black54, blurRadius: 6)],
                    ),
                  ),
                ],
              ),
              background: widget.bannerUrl.isNotEmpty
                  ? Image.network(
                      widget.bannerUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) =>
                          Container(color: const Color(0xFFB87333)),
                    )
                  : Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Color(0xFFB87333), Color(0xFF7A4A1E)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                      ),
                    ),
            ),
          ),

          // Search bar
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F6F8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextField(
                  onChanged: (v) => setState(() => _searchQuery = v.toLowerCase()),
                  decoration: const InputDecoration(
                    hintText: 'البحث في المتجر...',
                    prefixIcon: Icon(Icons.search, color: Colors.grey),
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ),
          ),

          // Sub-categories row
          SliverToBoxAdapter(
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: SizedBox(
                height: 90,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: subCategories.length,
                  itemBuilder: (context, index) {
                    final title = subCategories[index];
                    final isSelected = (_selectedCategory == title) ||
                        (_selectedCategory == null && title == 'الكل');
                    return Padding(
                      padding: const EdgeInsets.only(left: 12),
                      child: InkWell(
                        onTap: () => setState(
                            () => _selectedCategory = title == 'الكل' ? null : title),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? const Color(0xFFB87333)
                                    : const Color(0xFFF4F6F8),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(Icons.category,
                                  color: isSelected ? Colors.white : Colors.grey),
                            ),
                            const SizedBox(height: 4),
                            Text(title,
                                style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: isSelected
                                        ? FontWeight.w900
                                        : FontWeight.normal,
                                    color: isSelected
                                        ? const Color(0xFFB87333)
                                        : Colors.black87)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

          // Products grid — scoped to this merchant only
          productsAsync.when(
            data: (rawProducts) {
              var products = rawProducts
                  .map((j) => Product.fromJson(Map<String, dynamic>.from(j)))
                  .toList();

              if (_searchQuery.isNotEmpty) {
                products = products
                    .where((p) => p.name.toLowerCase().contains(_searchQuery))
                    .toList();
              }
              if (_selectedCategory != null) {
                products = products
                    .where((p) => p.category == _selectedCategory)
                    .toList();
              }

              if (products.isEmpty) {
                return const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(60),
                    child: Center(child: Text('لا توجد منتجات في هذا القسم')),
                  ),
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverGrid(
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    mainAxisExtent: 260,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => ProductCard(product: products[index]),
                    childCount: products.length,
                  ),
                ),
              );
            },
            loading: () => const SliverToBoxAdapter(
              child: SizedBox(
                  height: 200,
                  child: Center(child: CircularProgressIndicator())),
            ),
            error: (e, s) => const SliverToBoxAdapter(
              child: SizedBox(
                  height: 200,
                  child: Center(child: Text('خطأ في الاتصال'))),
            ),
          ),
        ],
      ),
    );
  }
}
