import 'package:flutter/material.dart';
import '../../shared/widgets/custom_header.dart';
import '../../core/widgets/product_card.dart';
import '../../core/widgets/merchant_card.dart';
import '../category/category_screen.dart';
import 'dart:async';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _pageController = PageController();
  Timer? _timer;
  int _currentPage = 0;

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
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: 5,
                itemBuilder: (context, index) {
                  final titles = ['الكل', 'مطاعم', 'ماركات', 'لحوم', 'خضار'];
                  return Padding(
                    padding: const EdgeInsets.only(left: 16),
                    child: GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CategoryScreen()));
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 65,
                            height: 65,
                            decoration: const BoxDecoration(
                              color: Color(0xFFF4F6F8),
                              borderRadius: BorderRadius.zero,
                            ),
                            child: const Icon(Icons.image, color: Colors.grey),
                          ),
                          const SizedBox(height: 8),
                          Text(titles[index], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        ],
                      ),
                    ),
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
                itemCount: 5,
                itemBuilder: (context, index) {
                  final subTitles = ['ألبان', 'مخبوزات', 'سكاكر', 'مشروبات', 'منظفات'];
                  return Padding(
                    padding: const EdgeInsets.only(left: 16),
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
                        Text(subTitles[index], style: const TextStyle(fontSize: 12)),
                      ],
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
            child: SizedBox(
              height: 260,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(right: 16),
                itemCount: 5,
                itemBuilder: (context, index) => ProductCard(product: const {'name': 'منتج مشهور جداً', 'basePriceUSD': 11.45, 'id': '1', 'merchantId': '1'}),
              ),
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
            child: SizedBox(
              height: 260,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(right: 16),
                itemCount: 5,
                itemBuilder: (context, index) => ProductCard(product: const {'name': 'منتج مختار مميز', 'basePriceUSD': 19.08, 'id': '2', 'merchantId': '1'}),
              ),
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
