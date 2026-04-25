import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

import '../../constants/app_strings.dart';
import '../../core/models/local_cart_item.dart';
import '../../theme/app_colors.dart';
import '../auth/auth_service.dart';
import '../cart/cart_provider.dart';
import '../merchant/merchant_screen.dart';
import '../merchants/merchant_provider.dart';
import '../products/product_model.dart';
import '../products/product_provider.dart';
import '../profile/notifications_screen.dart';
import '../root/root_screen.dart';
import '../search/search_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user        = ref.watch(authProvider);
    final cartState   = ref.watch(cartProvider);
    final totalItems  = cartState.values.expand((i) => i).fold(0, (s, i) => s + i.quantity);
    final dealsAsync  = ref.watch(activePromotionsProvider);
    final reorderAsync= ref.watch(reorderSuggestionsProvider);
    final merchantsAsync = ref.watch(merchantsProvider);
    final productsAsync  = ref.watch(productsProvider);

    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? AppStrings.greetingMorning
        : hour < 18
            ? AppStrings.greetingAfternoon
            : AppStrings.greetingEvening;
    final firstName = user?.fullName.split(' ').first ?? 'أهلاً';

    return Scaffold(
      backgroundColor: AppColors.warmWhite,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // ── 1. Header ─────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: _HomeHeader(
              greeting: greeting,
              firstName: firstName,
              totalItems: totalItems,
              onCartTap: () => ref.read(rootNavProvider.notifier).state = 2,
              onNotifTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const NotificationsScreen()),
              ),
            ),
          ),

          // ── 2. Search bar ─────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: Semantics(
              button: true,
              label: AppStrings.searchHint,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SearchScreen()),
                ),
                child: const _SearchBar(),
              ),
            ),
          ),

          // ── 3. Flash Deals ────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: dealsAsync.when(
              data: (deals) => deals.isEmpty
                  ? const SizedBox.shrink()
                  : _FlashDealsSection(deals: deals),
              loading: () => const _SectionSkeleton(
                label: AppStrings.flashDealsLabel,
                cardWidth: 200,
                cardHeight: 130,
              ),
              error: (e, _) => const SizedBox.shrink(),
            ),
          ),

          // ── 4. Reorder ────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: reorderAsync.when(
              data: (items) => items.isEmpty
                  ? const SizedBox.shrink()
                  : _ReorderSection(items: items),
              loading: () => const _SectionSkeleton(
                label: AppStrings.reorderSection,
                cardWidth: 160,
                cardHeight: 80,
              ),
              error: (e, _) => const SizedBox.shrink(),
            ),
          ),

          // ── 5. Merchants ──────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: merchantsAsync.when(
              data: (merchants) => merchants.isEmpty
                  ? const SizedBox.shrink()
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionHeader(context, AppStrings.merchants),
                        _MerchantsRow(merchants: merchants),
                      ],
                    ),
              loading: () => const _SectionSkeleton(
                label: AppStrings.merchants,
                cardWidth: 280,
                cardHeight: 170,
              ),
              error: (e, _) => _ErrorRetry(
                message: AppStrings.loadError,
                onRetry: () => ref.invalidate(merchantsProvider),
              ),
            ),
          ),

          // ── 6. Products per category ──────────────────────────────────────
          SliverToBoxAdapter(
            child: productsAsync.when(
              data: (products) {
                if (products.isEmpty) return const SizedBox.shrink();
                final categories = products.map((p) => p.category).toSet().toList();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: categories.map((cat) {
                    final catProducts = products.where((p) => p.category == cat).toList();
                    return _ProductCategoryRow(category: cat, products: catProducts);
                  }).toList(),
                );
              },
              loading: () => Column(
                children: [
                  const _SectionSkeleton(
                    label: AppStrings.popularProducts,
                    cardWidth: 150,
                    cardHeight: 240,
                  ),
                  const _SectionSkeleton(
                    cardWidth: 150,
                    cardHeight: 240,
                    showLabel: false,
                  ),
                ],
              ),
              error: (e, _) => _ErrorRetry(
                message: AppStrings.networkError,
                onRetry: () => ref.invalidate(productsProvider),
              ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }

  Widget _sectionHeader(BuildContext context, String title, {VoidCallback? onViewAll}) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Title first → rightmost position in RTL (correct Arabic reading order)
          Text(title, style: tt.titleLarge),
          if (onViewAll != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onViewAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
                child: Text(
                  AppStrings.viewAll,
                  style: tt.labelMedium?.copyWith(color: AppColors.copper),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 1. Header
// ─────────────────────────────────────────────────────────────────────────────

class _HomeHeader extends StatelessWidget {
  final String greeting;
  final String firstName;
  final int totalItems;
  final VoidCallback onCartTap;
  final VoidCallback onNotifTap;

  const _HomeHeader({
    required this.greeting,
    required this.firstName,
    required this.totalItems,
    required this.onCartTap,
    required this.onNotifTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.copperGradient),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 60,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                // ── Left side: cart + notif ──────────────────────────────
                _IconBtn(
                  icon: Icons.notifications_outlined,
                  onTap: onNotifTap,
                  semanticLabel: 'الإشعارات',
                ),
                const SizedBox(width: 4),
                _CartIconBtn(totalItems: totalItems, onTap: onCartTap),

                const Spacer(),

                // ── Right side: greeting + logo ──────────────────────────
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$greeting $firstName',
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        height: 1.2,
                      ),
                    ),
                    Text(
                      AppStrings.homeSubtitle,
                      style: GoogleFonts.tajawal(
                        color: Color.fromRGBO(255, 255, 255, 0.7),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),
                // Logo mark
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Color.fromRGBO(255, 255, 255, 0.2),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Color.fromRGBO(255, 255, 255, 0.3)),
                  ),
                  child: Center(
                    child: Text(
                      'ك',
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 22,
                        height: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String semanticLabel;
  const _IconBtn({required this.icon, required this.onTap, this.semanticLabel = ''});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, color: Colors.white, size: 24),
        ),
      ),
    );
  }
}

class _CartIconBtn extends StatelessWidget {
  final int totalItems;
  final VoidCallback onTap;
  const _CartIconBtn({required this.totalItems, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'السلة${totalItems > 0 ? '، $totalItems منتجات' : ''}',
      child: GestureDetector(
        onTap: onTap,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const Center(
                child: Icon(Icons.shopping_basket_outlined, color: Colors.white, size: 24),
              ),
              if (totalItems > 0)
                Positioned(
                  top: 2,
                  left: 2,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$totalItems',
                      style: GoogleFonts.cairo(
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                        color: AppColors.copper,
                        height: 1,
                      ),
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

// ─────────────────────────────────────────────────────────────────────────────
// 2. Search bar
// ─────────────────────────────────────────────────────────────────────────────

class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(color: AppColors.shadowLight, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 16),
          const Icon(Icons.search, color: AppColors.inkLight, size: 20),
          const SizedBox(width: 10),
          Text(
            AppStrings.searchHint,
            style: GoogleFonts.tajawal(
              color: AppColors.inkLight,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 3. Flash Deals
// ─────────────────────────────────────────────────────────────────────────────

class _FlashDealsSection extends StatelessWidget {
  final List<Map<String, dynamic>> deals;
  const _FlashDealsSection({required this.deals});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
          child: Text(
            AppStrings.flashDeals,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        SizedBox(
          height: 130,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: deals.length,
            itemBuilder: (_, i) => _FlashDealCard(deal: deals[i]),
          ),
        ),
      ],
    );
  }
}

class _FlashDealCard extends ConsumerStatefulWidget {
  final Map<String, dynamic> deal;
  const _FlashDealCard({required this.deal});

  @override
  ConsumerState<_FlashDealCard> createState() => _FlashDealCardState();
}

class _FlashDealCardState extends ConsumerState<_FlashDealCard> {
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
      if (mounted && _secondsLeft > 0) setState(() => _secondsLeft--);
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
    final deal      = widget.deal;
    final price     = (deal['discountedPriceIQD'] as num?)?.toDouble() ??
                      (deal['basePriceIQD'] as num?)?.toDouble() ?? 0;
    final nameAr    = (deal['productNameAr'] ?? deal['nameAr'] ?? '').toString();
    final imageUrl  = (deal['imageUrl'] ?? '').toString();
    final productId = (deal['productId'] ?? '').toString();
    final merchantId= (deal['merchantId'] ?? '').toString();
    final unit      = (deal['unit'] ?? 'حبة').toString();

    return GestureDetector(
      onTap: () {
        if (productId.isEmpty || merchantId.isEmpty) return;
        HapticFeedback.mediumImpact();
        ref.read(cartProvider.notifier).addItem(LocalCartItem(
          productId: productId,
          name: nameAr,
          basePriceUSD: price,
          merchantId: merchantId,
          quantity: 1,
          unit: unit,
        ));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppStrings.addedToCart,
              style: GoogleFonts.tajawal(color: Colors.white)),
          backgroundColor: AppColors.copper,
          duration: const Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      },
      child: Container(
        width: 200,
        height: 130,
        margin: const EdgeInsets.only(left: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(color: AppColors.shadowMid, blurRadius: 10, offset: Offset(0, 4)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Background image
              imageUrl.isNotEmpty
                  ? Image.network(imageUrl, fit: BoxFit.cover,
                      errorBuilder: (ctx, err, st) => Container(color: AppColors.copperDark))
                  : Container(decoration: const BoxDecoration(gradient: AppColors.copperGradient)),

              // Dark overlay
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color.fromRGBO(0, 0, 0, 0.72)],
                    stops: const [0.35, 1.0],
                  ),
                ),
              ),

              // Content
              Positioned(
                bottom: 10,
                right: 12,
                left: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      nameAr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Countdown badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.danger,
                            borderRadius: BorderRadius.circular(50),
                          ),
                          child: Text(
                            _countdown,
                            style: GoogleFonts.cairo(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        // Price
                        Text(
                          '${_formatPrice(price)} د.ع',
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 4. Reorder
// ─────────────────────────────────────────────────────────────────────────────

class _ReorderSection extends StatelessWidget {
  final List<Map<String, dynamic>> items;
  const _ReorderSection({required this.items});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
          child: Text(
            AppStrings.reorderSection,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        SizedBox(
          height: 80,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: items.length,
            itemBuilder: (_, i) => _ReorderCard(item: items[i]),
          ),
        ),
      ],
    );
  }
}

class _ReorderCard extends ConsumerStatefulWidget {
  final Map<String, dynamic> item;
  const _ReorderCard({required this.item});

  @override
  ConsumerState<_ReorderCard> createState() => _ReorderCardState();
}

class _ReorderCardState extends ConsumerState<_ReorderCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    final isOverdue = ((widget.item['urgencyScore'] as num?)?.toDouble() ?? 0) >= 1.0;
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _pulse = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );
    if (isOverdue) _pulseCtrl.repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item       = widget.item;
    final nameAr     = item['nameAr'] ?? '';
    final price      = (item['basePriceIQD'] as num?)?.toDouble() ?? 0;
    final imageUrl   = item['imageUrl'] ?? '';
    final isOverdue  = ((item['urgencyScore'] as num?)?.toDouble() ?? 0) >= 1.0;
    final productId  = item['productId'] ?? '';
    final merchantId = item['merchantId'] ?? '';
    final unit       = item['unit'] ?? 'حبة';

    return GestureDetector(
      onTap: () {
        HapticFeedback.mediumImpact();
        ref.read(cartProvider.notifier).addItem(LocalCartItem(
          productId: productId,
          name: nameAr,
          basePriceUSD: price,
          merchantId: merchantId,
          quantity: 1,
          unit: unit,
        ));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppStrings.addedToCart,
              style: GoogleFonts.tajawal(color: Colors.white)),
          backgroundColor: AppColors.copper,
          duration: const Duration(seconds: 1),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      },
      child: Container(
        width: 160,
        height: 80,
        margin: const EdgeInsets.only(left: 12),
        decoration: BoxDecoration(
          color: AppColors.cardWhite,
          borderRadius: BorderRadius.circular(12),
          border: isOverdue
              ? const Border(right: BorderSide(color: AppColors.copper, width: 3))
              : null,
          boxShadow: const [
            BoxShadow(color: AppColors.shadowLight, blurRadius: 8, offset: Offset(0, 2)),
          ],
        ),
        child: Row(
          children: [
            // Image
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(right: Radius.circular(12)),
              child: imageUrl.isNotEmpty
                  ? Image.network(imageUrl, width: 72, height: 80, fit: BoxFit.cover,
                      errorBuilder: (ctx, err, st) => _imageFallback(72))
                  : _imageFallback(72),
            ),
            // Text
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      nameAr,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.tajawal(
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        color: AppColors.ink,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_formatPrice(price)} د.ع',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                        color: AppColors.copper,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Pulsing dot for overdue
            if (isOverdue)
              Padding(
                padding: const EdgeInsets.only(left: 10),
                child: AnimatedBuilder(
                  animation: _pulse,
                  builder: (ctx, child) => Opacity(
                    opacity: _pulse.value,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: AppColors.copper,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _imageFallback(double width) => Container(
        width: width,
        color: AppColors.bgGrey,
        child: const Icon(Icons.shopping_bag_outlined, color: AppColors.inkLight),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// 5. Merchants row
// ─────────────────────────────────────────────────────────────────────────────

class _MerchantsRow extends StatelessWidget {
  final List<Merchant> merchants;
  const _MerchantsRow({required this.merchants});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 170,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: merchants.length,
        itemBuilder: (_, i) => _MerchantCard(merchant: merchants[i]),
      ),
    );
  }
}

class _MerchantCard extends StatelessWidget {
  final Merchant merchant;
  const _MerchantCard({required this.merchant});

  @override
  Widget build(BuildContext context) {
    return Container(
        width: 280,
        height: 170,
        margin: const EdgeInsets.only(left: 12, bottom: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(color: AppColors.shadowMid, blurRadius: 12, offset: Offset(0, 4)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => MerchantScreen(
                  merchantId: merchant.id,
                  merchantName: merchant.businessName,
                  bannerUrl: merchant.bannerUrl,
                  logoUrl: merchant.logoUrl,
                ),
              )),
              splashColor: Color.fromRGBO(255, 255, 255, 0.15),
              highlightColor: Color.fromRGBO(255, 255, 255, 0.08),
              child: Stack(
            fit: StackFit.expand,
            children: [
              // Full-bleed banner
              merchant.bannerUrl.isNotEmpty
                  ? Image.network(
                      merchant.bannerUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (ctx, err, st) =>
                          Container(decoration: const BoxDecoration(gradient: AppColors.copperGradient)),
                    )
                  : Container(decoration: const BoxDecoration(gradient: AppColors.copperGradient)),

              // Glassmorphism strip — bottom 50px
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: 50,
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: Container(
                      color: const Color.fromRGBO(0, 0, 0, 0.45),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: [
                          // Logo circle 44px diameter = radius 22
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: Colors.white,
                            backgroundImage: merchant.logoUrl.isNotEmpty
                                ? NetworkImage(merchant.logoUrl)
                                : null,
                            child: merchant.logoUrl.isEmpty
                                ? const Icon(Icons.store, color: AppColors.copper, size: 20)
                                : null,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  merchant.businessName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.cairo(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                  ),
                                ),
                                Text(
                                  merchant.city.isNotEmpty ? merchant.city : AppStrings.basra,
                                  style: GoogleFonts.tajawal(
                                    color: Color.fromRGBO(255, 255, 255, 0.7),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (merchant.isVerified)
                            const Icon(Icons.verified, color: AppColors.copper, size: 18),
                          const SizedBox(width: 4),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),      // Stack
        ),        // InkWell
      ),          // Material
    ),            // ClipRRect
  );              // Container
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// 6. Product rows per category
// ─────────────────────────────────────────────────────────────────────────────

class _ProductCategoryRow extends StatelessWidget {
  final String category;
  final List<Product> products;
  const _ProductCategoryRow({required this.category, required this.products});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
          child: Text(
            category,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        SizedBox(
          height: 240,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: products.length,
            itemBuilder: (_, i) => _ProductCard(product: products[i]),
          ),
        ),
      ],
    );
  }
}

class _ProductCard extends ConsumerWidget {
  final Product product;
  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOutOfStock = product.stockQuantity == 0;

    return Container(
      width: 150,
      margin: const EdgeInsets.only(left: 12, bottom: 4),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [
          BoxShadow(color: AppColors.shadowLight, blurRadius: 8, offset: Offset(0, 2)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              if (isOutOfStock) return;
              if (product.priceTiers.isNotEmpty) {
                _showTierSheet(context, ref);
              } else {
                HapticFeedback.mediumImpact();
                _addToCart(ref, product.minOrderQuantity);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(AppStrings.addedToCart),
                  backgroundColor: AppColors.copper,
                  duration: const Duration(seconds: 1),
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ));
              }
            },
            splashColor: Color.fromRGBO(184, 115, 51, 0.08),
            highlightColor: Color.fromRGBO(184, 115, 51, 0.04),
            child: SizedBox(
              width: 150,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image — 65% of card height = 130px of 200px
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              child: ColorFiltered(
                colorFilter: isOutOfStock
                    ? const ColorFilter.matrix([
                        0.2126, 0.7152, 0.0722, 0, 0,
                        0.2126, 0.7152, 0.0722, 0, 0,
                        0.2126, 0.7152, 0.0722, 0, 0,
                        0, 0, 0, 1, 0,
                      ])
                    : const ColorFilter.mode(Colors.transparent, BlendMode.multiply),
                child: product.imageUrl.isNotEmpty
                    ? Image.network(
                        product.imageUrl,
                        height: 130,
                        fit: BoxFit.cover,
                        errorBuilder: (ctx, err, st) => _imgFallback(),
                      )
                    : _imgFallback(),
              ),
            ),

            // Info — bottom 35%
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.nameAr,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.tajawal(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: isOutOfStock ? AppColors.inkLight : AppColors.ink,
                        height: 1.3,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${_formatPrice(product.basePriceIQD)} د.ع / ${product.unit}',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                        color: isOutOfStock ? AppColors.inkLight : AppColors.copper,
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Add button (circular copper +)
                    if (!isOutOfStock)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Semantics(
                          button: true,
                          label: 'أضف للسلة',
                          child: GestureDetector(
                            onTap: () {
                              if (product.priceTiers.isNotEmpty) {
                                _showTierSheet(context, ref);
                              } else {
                                HapticFeedback.mediumImpact();
                                _addToCart(ref, product.minOrderQuantity);
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                  content: Text(AppStrings.addedToCart),
                                  backgroundColor: AppColors.copper,
                                  duration: const Duration(seconds: 1),
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                ));
                              }
                            },
                            child: SizedBox(
                              width: 44,
                              height: 44,
                              child: Center(
                                child: Container(
                                  width: 28,
                                  height: 28,
                                  decoration: const BoxDecoration(
                                    color: AppColors.copper,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(Icons.add, color: Colors.white, size: 18),
                                ),
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      Text(
                        AppStrings.outOfStock,
                        style: GoogleFonts.tajawal(
                          color: AppColors.danger,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),     // outer Column
      ),       // SizedBox
    ),         // InkWell
  ),           // Material
),             // ClipRRect
);             // Container
  }

  void _addToCart(WidgetRef ref, int qty) {
    ref.read(cartProvider.notifier).addItem(LocalCartItem(
      productId: product.id,
      name: product.nameAr,
      basePriceUSD: product.basePriceIQD,
      merchantId: product.merchantId,
      merchantName: product.merchantName,
      imageUrl: product.imageUrl,
      unit: product.unit,
      quantity: qty,
    ));
  }

  void _showTierSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.warmWhite,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _TierSheet(product: product, ref: ref),
    );
  }

  Widget _imgFallback() => Container(
        height: 130,
        color: AppColors.bgGrey,
        child: const Center(
          child: Icon(Icons.shopping_bag_outlined, color: AppColors.inkLight, size: 36),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Price Tier Bottom Sheet
// ─────────────────────────────────────────────────────────────────────────────

class _TierSheet extends StatelessWidget {
  final Product product;
  final WidgetRef ref;
  const _TierSheet({required this.product, required this.ref});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.bgGrey,
                borderRadius: BorderRadius.circular(50),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            product.nameAr,
            textAlign: TextAlign.right,
            style: GoogleFonts.cairo(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'اختر الكمية للحصول على أفضل سعر',
            textAlign: TextAlign.right,
            style: GoogleFonts.tajawal(
              fontSize: 13,
              color: AppColors.inkMuted,
            ),
          ),
          const SizedBox(height: 16),
          // Base tier
          _TierRow(
            label: 'أقل من ${product.priceTiers.first.minQuantity} ${product.unit}',
            price: product.basePriceIQD,
            onTap: () {
              HapticFeedback.mediumImpact();
              ref.read(cartProvider.notifier).addItem(LocalCartItem(
                productId: product.id,
                name: product.nameAr,
                basePriceUSD: product.basePriceIQD,
                merchantId: product.merchantId,
                merchantName: product.merchantName,
                imageUrl: product.imageUrl,
                unit: product.unit,
                quantity: product.minOrderQuantity,
              ));
              Navigator.pop(context);
            },
          ),
          // Price tiers
          ...product.priceTiers.map((tier) => _TierRow(
                label: '${tier.minQuantity}+ ${product.unit}',
                price: tier.priceIQD,
                isHighlighted: tier == product.priceTiers.last,
                onTap: () {
                  HapticFeedback.mediumImpact();
                  ref.read(cartProvider.notifier).addItem(LocalCartItem(
                    productId: product.id,
                    name: product.nameAr,
                    basePriceUSD: tier.priceIQD,
                    merchantId: product.merchantId,
                    merchantName: product.merchantName,
                    imageUrl: product.imageUrl,
                    unit: product.unit,
                    quantity: tier.minQuantity,
                  ));
                  Navigator.pop(context);
                },
              )),
        ],
      ),
    );
  }
}

class _TierRow extends StatelessWidget {
  final String label;
  final double price;
  final bool isHighlighted;
  final VoidCallback onTap;
  const _TierRow({
    required this.label,
    required this.price,
    required this.onTap,
    this.isHighlighted = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isHighlighted ? AppColors.copperTint : AppColors.bgGrey,
          borderRadius: BorderRadius.circular(12),
          border: isHighlighted
              ? Border.all(color: AppColors.copper, width: 1.5)
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            if (isHighlighted)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.copper,
                  borderRadius: BorderRadius.circular(50),
                ),
                child: Text(
                  'أفضل سعر',
                  style: GoogleFonts.cairo(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            Text(
              '${_formatPrice(price)} د.ع',
              style: GoogleFonts.cairo(
                color: AppColors.copper,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            Text(
              label,
              style: GoogleFonts.tajawal(
                color: AppColors.ink,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared: Section Skeleton
// ─────────────────────────────────────────────────────────────────────────────

class _SectionSkeleton extends StatelessWidget {
  final String label;
  final double cardWidth;
  final double cardHeight;
  final bool showLabel;

  const _SectionSkeleton({
    this.label = '',
    required this.cardWidth,
    required this.cardHeight,
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showLabel && label.isNotEmpty)
          Shimmer.fromColors(
            baseColor: AppColors.bgGrey,
            highlightColor: AppColors.cardWhite,
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 20, 16, 10),
              width: 140,
              height: 20,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        Shimmer.fromColors(
          baseColor: AppColors.bgGrey,
          highlightColor: AppColors.cardWhite,
          child: SizedBox(
            height: cardHeight,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: 4,
              itemBuilder: (ctx, i) => Container(
                width: cardWidth,
                height: cardHeight,
                margin: const EdgeInsets.only(left: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared: Error + Retry
// ─────────────────────────────────────────────────────────────────────────────

class _ErrorRetry extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorRetry({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 16, color: AppColors.copper),
            label: Text(
              AppStrings.retry,
              style: GoogleFonts.tajawal(color: AppColors.copper, fontWeight: FontWeight.w600),
            ),
          ),
          Flexible(
            child: Text(
              message,
              textAlign: TextAlign.right,
              style: GoogleFonts.tajawal(
                color: AppColors.inkMuted,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

String _formatPrice(double price) {
  return price
      .toInt()
      .toString()
      .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]},');
}
