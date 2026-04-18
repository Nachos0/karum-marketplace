import 'package:flutter/material.dart';
import '../../core/widgets/product_card.dart';
import '../../core/widgets/merchant_card.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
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
                  child: const TextField(
                    autofocus: true,
                    decoration: InputDecoration(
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
              height: 240, // 2 rows of 120
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: List.generate(
                  2,
                  (rowIndex) => Expanded(
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: List.generate(
                        5,
                        (colIndex) => Padding(
                          padding: const EdgeInsets.only(left: 16, top: 8),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 70,
                                height: 70,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF4F6F8),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(Icons.flash_on, color: Colors.grey),
                              ),
                              const SizedBox(height: 8),
                              Text('تصنيف ${rowIndex}-${colIndex}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Section 2: Title "منتجات مقترحة"
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Text('منتجات مقترحة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          SliverToBoxAdapter(
            child: Column(
              children: [
                SizedBox(
                  height: 260,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(right: 16),
                    itemCount: 4,
                    itemBuilder: (context, i) => ProductCard(product: {'name': 'منتج مقترح $i', 'basePriceUSD': 5.0, 'id': 'p1_$i', 'merchantId': '1'}),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 260,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(right: 16),
                    itemCount: 4,
                    itemBuilder: (context, i) => ProductCard(product: {'name': 'منتج إضافي $i', 'basePriceUSD': 7.0, 'id': 'p2_$i', 'merchantId': '2'}),
                  ),
                ),
              ],
            ),
          ),

          // Section 3: Merchant Cards Vertical List
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Text('تجار مقترحون', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
          ),
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => MerchantCard(
                name: 'تاجر ممتاز ${index + 1}',
                imageUrl: 'https://via.placeholder.com/600x300',
                rating: 4.5 + (index * 0.1),
                id: index + 10,
              ),
              childCount: 3,
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }
}
