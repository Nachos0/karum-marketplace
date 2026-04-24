import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'dart:async';
import '../auth/auth_service.dart';
import '../cart/cart_provider.dart';
import '../products/product_provider.dart';
import '../merchants/merchant_provider.dart';
import '../profile/notifications_screen.dart';
import '../search/search_screen.dart';
import '../../core/models/local_cart_item.dart';
import '../../core/widgets/product_card.dart';
import '../root/root_screen.dart';

// Filter tabs state
final _homeFilterProvider = StateProvider<int>((ref) => 0);

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final PageController _bannerCtrl = PageController();
  Timer? _bannerTimer;
  int _bannerPage = 0;

  @override
  void initState() {
    super.initState();
    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (_bannerCtrl.hasClients) {
        _bannerPage = (_bannerPage + 1) % 3;
        _bannerCtrl.animateToPage(
          _bannerPage,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider);
    final filterIndex = ref.watch(_homeFilterProvider);
    final cartState = ref.watch(cartProvider);
    final totalItems = cartState.values.expand((i) => i).fold(0, (s, i) => s + i.quantity);
    final productsAsync = ref.watch(productsProvider);
    final merchantsAsync = ref.watch(merchantsProvider);
    final dealsAsync = ref.watch(activePromotionsProvider);
    final reorderAsync = ref.watch(reorderSuggestionsProvider);

    final firstName = user?.fullName.split(' ').first ?? 'أهلاً';

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // ── Header ───────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFB87333), Color(0xFFDCA77C)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Row(
                    children: [
                      // Cart icon (left in RTL = visual right)
                      Stack(
                        children: [
                          IconButton(
                            icon: const Icon(Icons.shopping_basket_outlined, color: Colors.white),
                            onPressed: () => ref.read(rootNavProvider.notifier).state = 2,
                          ),
                          if (totalItems > 0)
                            Positioned(
                              right: 4,
                              top: 4,
                              child: Container(
                                padding: const EdgeInsets.all(3),
                                decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                child: Text('$totalItems',
                                    style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Color(0xFFB87333))),
                              ),
                            ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.notifications_outlined, color: Colors.white),
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen())),
                      ),
                      const Spacer(),
                      // Greeting
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('صباح الخير، $firstName',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                          const Text('اطلب من أفضل تجار البصرة',
                              style: TextStyle(color: Colors.white70, fontSize: 11)),
                        ],
                      ),
                      const SizedBox(width: 8),
                      // Logo
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Center(
                          child: Text('ك', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── Search bar ───────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: GestureDetector(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SearchScreen())),
              child: Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 8, offset: const Offset(0, 2))],
                ),
                child: const Row(
                  children: [
                    SizedBox(width: 14),
                    Icon(Icons.search, color: Colors.grey),
                    SizedBox(width: 10),
                    Text('ابحث عن منتج أو تاجر...', style: TextStyle(color: Colors.grey, fontSize: 14)),
                  ],
                ),
              ),
            ),
          ),

          // ── Filter tabs ──────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                children: [
                  _filterTab(ref, 0, filterIndex, 'الكل'),
                  _filterTab(ref, 1, filterIndex, 'الشركات'),
                  _filterTab(ref, 2, filterIndex, 'عروض اليوم'),
                  _filterTab(ref, 3, filterIndex, 'المفضلة'),
                ],
              ),
            ),
          ),

          // ── Flash Deals ──────────────────────────────────────────────────
          if (filterIndex == 0 || filterIndex == 2)
            SliverToBoxAdapter(
              child: dealsAsync.when(
                data: (deals) => deals.isEmpty
                    ? const SizedBox.shrink()
                    : _buildFlashDeals(context, ref, deals),
                loading: () => _buildHorizontalSkeleton(label: '⚡ عروض تنتهي قريباً', cardW: 160, cardH: 200),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ),

          // ── Reorder Suggestions ──────────────────────────────────────────
          if (filterIndex == 0)
            SliverToBoxAdapter(
              child: reorderAsync.when(
                data: (items) => items.isEmpty
                    ? const SizedBox.shrink()
                    : _buildReorderSection(context, ref, items),
                loading: () => _buildHorizontalSkeleton(label: '🔄 حان وقت إعادة الطلب', cardW: 140, cardH: 170),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ),

          // ── Banner Slideshow ─────────────────────────────────────────────
          if (filterIndex == 0)
            SliverToBoxAdapter(
              child: Container(
                height: 150,
                margin: const EdgeInsets.symmetric(vertical: 12),
                child: PageView.builder(
                  controller: _bannerCtrl,
                  itemCount: 3,
                  itemBuilder: (ctx, i) {
                    final banners = [
                      ('خصومات الجملة الحصرية', const Color(0xFFB87333)),
                      ('عروض الموسم', const Color(0xFF7A4A1E)),
                      ('توصيل مجاني على الطلبات الكبيرة', const Color(0xFF5C3317)),
                    ];
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: LinearGradient(
                          colors: [banners[i].$2, banners[i].$2.withOpacity(0.6)],
                          begin: Alignment.centerRight,
                          end: Alignment.centerLeft,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(banners[i].$1,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                    );
                  },
                ),
              ),
            ),

          // ── Merchants section ────────────────────────────────────────────
          if (filterIndex == 0 || filterIndex == 1)
            SliverToBoxAdapter(
              child: _sectionHeader('التجار', onViewAll: () {}),
            ),
          if (filterIndex == 0 || filterIndex == 1)
            SliverToBoxAdapter(
              child: merchantsAsync.when(
                data: (merchants) => merchants.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(child: Text('لا يوجد تجار مسجلون')))
                    : SizedBox(
                        height: 170,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: merchants.length,
                          itemBuilder: (_, i) => _MerchantCard(merchant: merchants[i]),
                        ),
                      ),
                loading: () => _buildHorizontalSkeleton(label: '', cardW: 280, cardH: 160, showLabel: false),
                error: (_, __) => const Padding(padding: EdgeInsets.all(16), child: Center(child: Text('تعذر تحميل التجار'))),
              ),
            ),

          // ── Products by category ─────────────────────────────────────────
          if (filterIndex == 0 || filterIndex == 1)
            SliverToBoxAdapter(child: _sectionHeader('المنتجات المشهورة', onViewAll: () {})),
          if (filterIndex == 0 || filterIndex == 1)
            SliverToBoxAdapter(
              child: productsAsync.when(
                data: (products) => products.isEmpty
                    ? const SizedBox(height: 100, child: Center(child: Text('لا توجد منتجات')))
                    : SizedBox(
                        height: 220,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.only(right: 16),
                          itemCount: products.take(10).length,
                          itemBuilder: (_, i) => ProductCard(product: products[i]),
                        ),
                      ),
                loading: () => _buildHorizontalSkeleton(label: '', cardW: 150, cardH: 220, showLabel: false),
                error: (_, __) => const SizedBox(height: 80, child: Center(child: Text('خطأ في الاتصال'))),
              ),
            ),

          // ── Categories section ───────────────────────────────────────────
          if (filterIndex == 0)
            SliverToBoxAdapter(child: _sectionHeader('التصفح حسب الفئة', onViewAll: null)),
          if (filterIndex == 0)
            SliverToBoxAdapter(
              child: productsAsync.when(
                data: (products) {
                  final cats = products.map((p) => p.category).toSet().toList();
                  return SizedBox(
                    height: 50,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: cats.length,
                      itemBuilder: (_, i) => Container(
                        margin: const EdgeInsets.only(left: 10),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFB87333)),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(cats[i],
                            style: const TextStyle(color: Color(0xFFB87333), fontWeight: FontWeight.w600, fontSize: 13)),
                      ),
                    ),
                  );
                },
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  Widget _filterTab(WidgetRef ref, int index, int current, String label) {
    final isSelected = index == current;
    return GestureDetector(
      onTap: () => ref.read(_homeFilterProvider.notifier).state = index,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(left: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFB87333) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFFB87333) : Colors.grey.shade300,
          ),
        ),
        child: Text(label,
            style: TextStyle(
              color: isSelected ? Colors.white : Colors.grey[600],
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              fontSize: 13,
            )),
      ),
    );
  }

  Widget _buildFlashDeals(BuildContext context, WidgetRef ref, List<Map<String, dynamic>> deals) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('⚡ عروض تنتهي قريباً', onViewAll: null),
        SizedBox(
          height: 210,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: deals.length,
            itemBuilder: (_, i) => _DealCard(deal: deals[i], ref: ref),
          ),
        ),
      ],
    );
  }

  Widget _buildReorderSection(BuildContext context, WidgetRef ref, List<Map<String, dynamic>> items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader('🔄 حان وقت إعادة الطلب', onViewAll: null),
        SizedBox(
          height: 175,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            itemBuilder: (_, i) => _ReorderCard(item: items[i], ref: ref),
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(String title, {required VoidCallback? onViewAll}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (onViewAll != null)
            GestureDetector(
              onTap: onViewAll,
              child: const Text('عرض الكل', style: TextStyle(color: Color(0xFFB87333), fontSize: 13)),
            ),
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildHorizontalSkeleton({required String label, required double cardW, required double cardH, bool showLabel = true}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showLabel) _sectionHeader(label, onViewAll: null),
        SizedBox(
          height: cardH,
          child: Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: 4,
              itemBuilder: (_, __) => Container(
                width: cardW,
                height: cardH,
                margin: const EdgeInsets.only(left: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ── Deal Card ────────────────────────────────────────────────────────────────

class _DealCard extends StatefulWidget {
  final Map<String, dynamic> deal;
  final WidgetRef ref;
  const _DealCard({required this.deal, required this.ref});

  @override
  State<_DealCard> createState() => _DealCardState();
}

class _DealCardState extends State<_DealCard> {
  Timer? _timer;
  int _secondsLeft = 0;

  @override
  void initState() {
    super.initState();
    final endsAt = DateTime.tryParse(widget.deal['endsAt'] ?? '');
    if (endsAt != null) {
      _secondsLeft = endsAt.difference(DateTime.now()).inSeconds.clamp(0, 999999);
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_secondsLeft > 0) setState(() => _secondsLeft--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _countdown {
    final h = _secondsLeft ~/ 3600;
    final m = (_secondsLeft % 3600) ~/ 60;
    final s = _secondsLeft % 60;
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final deal = widget.deal;
    final price = (deal['discountedPriceIQD'] as num?)?.toDouble() ??
        (deal['basePriceIQD'] as num?)?.toDouble() ?? 0;
    final original = (deal['basePriceIQD'] as num?)?.toDouble() ?? 0;
    final nameAr = (deal['productNameAr'] ?? deal['nameAr'] ?? '').toString();
    final imageUrl = (deal['imageUrl'] ?? '').toString();
    final productId = (deal['productId'] ?? '').toString();
    final merchantId = (deal['merchantId'] ?? '').toString();
    final unit = (deal['unit'] ?? 'حبة').toString();

    return Container(
      width: 160,
      margin: const EdgeInsets.only(left: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: imageUrl.isNotEmpty
                ? Image.network(imageUrl, height: 95, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(height: 95, color: Colors.grey[200],
                        child: const Icon(Icons.image_not_supported, color: Colors.grey)))
                : Container(height: 95, color: Colors.grey[200],
                    child: const Icon(Icons.local_offer, color: Color(0xFFB87333), size: 40)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nameAr, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                const SizedBox(height: 4),
                if (original > 0 && original > price)
                  Text('${original.toInt()} د.ع',
                      style: const TextStyle(decoration: TextDecoration.lineThrough, color: Colors.grey, fontSize: 11)),
                Text('${price.toInt()} د.ع',
                    style: const TextStyle(color: Color(0xFFB87333), fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(6)),
                  child: Text(_countdown,
                      style: TextStyle(color: Colors.red[700], fontSize: 11, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 8),
                if (productId.isNotEmpty && merchantId.isNotEmpty)
                  SizedBox(
                    width: double.infinity,
                    height: 28,
                    child: ElevatedButton(
                      onPressed: () {
                        widget.ref.read(cartProvider.notifier).addItem(LocalCartItem(
                          productId: productId,
                          name: nameAr,
                          basePriceUSD: price,
                          merchantId: merchantId,
                          quantity: 1,
                          unit: unit,
                        ));
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text('تم الإضافة للسلة'),
                          backgroundColor: Color(0xFFB87333),
                          duration: Duration(seconds: 1),
                        ));
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFB87333),
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.zero,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        elevation: 0,
                      ),
                      child: const Text('أضف للسلة', style: TextStyle(fontSize: 11)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Reorder Card ─────────────────────────────────────────────────────────────

class _ReorderCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final WidgetRef ref;
  const _ReorderCard({required this.item, required this.ref});

  @override
  Widget build(BuildContext context) {
    final nameAr = item['nameAr'] ?? '';
    final merchantName = item['merchantName'] ?? '';
    final price = (item['basePriceIQD'] as num?)?.toDouble() ?? 0;
    final imageUrl = item['imageUrl'] ?? '';
    final isOverdue = ((item['urgencyScore'] as num?)?.toDouble() ?? 0) >= 1.0;
    final productId = item['productId'] ?? '';
    final merchantId = item['merchantId'] ?? '';
    final unit = item['unit'] ?? 'حبة';

    return Container(
      width: 140,
      margin: const EdgeInsets.only(left: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 6)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                child: imageUrl.isNotEmpty
                    ? Image.network(imageUrl, height: 90, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(height: 90, color: Colors.grey[200]))
                    : Container(height: 90, color: Colors.grey[200],
                        child: const Icon(Icons.shopping_bag, color: Colors.grey)),
              ),
              if (isOverdue)
                Positioned(
                  top: 8, right: 8,
                  child: Container(
                    width: 10, height: 10,
                    decoration: const BoxDecoration(color: Color(0xFFB87333), shape: BoxShape.circle),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nameAr, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                Text(merchantName, style: TextStyle(color: Colors.grey[600], fontSize: 10)),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  height: 28,
                  child: ElevatedButton(
                    onPressed: () {
                      ref.read(cartProvider.notifier).addItem(LocalCartItem(
                        productId: productId,
                        name: nameAr,
                        basePriceUSD: price,
                        merchantId: merchantId,
                        quantity: 1,
                        unit: unit,
                      ));
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('تم الإضافة للسلة'),
                        backgroundColor: Color(0xFFB87333),
                        duration: Duration(seconds: 1),
                      ));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFB87333),
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: const Text('أضف للسلة', style: TextStyle(fontSize: 11)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Merchant Card (glassmorphism style) ──────────────────────────────────────

class _MerchantCard extends StatelessWidget {
  final Merchant merchant;
  const _MerchantCard({required this.merchant});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        width: 280,
        height: 160,
        margin: const EdgeInsets.only(left: 12, bottom: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: Stack(
            children: [
              // Banner background
              merchant.bannerUrl.isNotEmpty
                  ? Image.network(merchant.bannerUrl, width: 280, height: 160, fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                          width: 280, height: 160,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(colors: [Color(0xFFB87333), Color(0xFF7A4A1E)]),
                          )))
                  : Container(
                      width: 280, height: 160,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(colors: [Color(0xFFB87333), Color(0xFF7A4A1E)]),
                      )),
              // Glassmorphism bottom strip
              Positioned(
                bottom: 0, left: 0, right: 0,
                child: Container(
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(width: 12),
                      // Logo
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: Colors.white,
                        backgroundImage: merchant.logoUrl.isNotEmpty ? NetworkImage(merchant.logoUrl) : null,
                        child: merchant.logoUrl.isEmpty
                            ? const Icon(Icons.store, color: Color(0xFFB87333), size: 18)
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(merchant.businessName,
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                                overflow: TextOverflow.ellipsis),
                            Text(merchant.city.isNotEmpty ? merchant.city : 'البصرة',
                                style: const TextStyle(color: Colors.white70, fontSize: 11)),
                          ],
                        ),
                      ),
                      if (merchant.isVerified)
                        const Padding(
                          padding: EdgeInsets.only(left: 12),
                          child: Icon(Icons.verified, color: Color(0xFFB87333), size: 18),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
