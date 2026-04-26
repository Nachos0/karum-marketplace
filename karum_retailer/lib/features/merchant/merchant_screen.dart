import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/models/merchant_model.dart';
import '../../core/models/product_model.dart';
import '../../core/widgets/karum_widgets.dart';
import '../../constants/app_strings.dart';
import '../product/product_screen.dart';

class MerchantScreen extends ConsumerStatefulWidget {
  final MerchantModel merchant;
  const MerchantScreen({super.key, required this.merchant});

  @override
  ConsumerState<MerchantScreen> createState() => _MerchantScreenState();
}

class _MerchantScreenState extends ConsumerState<MerchantScreen> {
  String? _selectedCategory;

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final s = (String k) => AppStrings.t(lang, k);
    final m = widget.merchant;

    final products = ref.watch(productsProvider('${_selectedCategory ?? ''}|${m.id}|'));

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildHeader(context, m, lang, s),
          SliverToBoxAdapter(child: _buildStats(m, s)),
          SliverToBoxAdapter(child: _buildCategoryFilter(products, lang)),
          products.when(
            data: (list) {
              final filtered = _selectedCategory != null
                  ? list.where((p) => p.category == _selectedCategory).toList()
                  : list;
              if (filtered.isEmpty) {
                return const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(child: Text('No products found', style: TextStyle(color: AppColors.textSec))),
                  ),
                );
              }
              return SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.72,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => ProductCard(
                      product: filtered[i],
                      lang: lang,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => ProductScreen(product: filtered[i])),
                      ),
                    ),
                    childCount: filtered.length,
                  ),
                ),
              );
            },
            loading: () => const SliverToBoxAdapter(
              child: Center(child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(color: AppColors.primary),
              )),
            ),
            error: (_, __) => const SliverToBoxAdapter(child: SizedBox()),
          ),
          const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
        ],
      ),
      bottomSheet: _CartBar(merchantId: m.id, merchantName: m.storeName),
    );
  }

  Widget _buildHeader(BuildContext context, MerchantModel m, String lang, String Function(String) s) {
    final color = _hexColor(m.color);
    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      backgroundColor: color,
      leading: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(
          margin: const EdgeInsets.all(8),
          decoration: const BoxDecoration(
            color: Colors.white24,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.arrow_back, color: Colors.white),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color, color.withOpacity(0.7)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Stack(
            children: [
              // Decorative circles
              Positioned(right: -30, top: -30,
                child: Container(width: 150, height: 150,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.08)))),
              Positioned(right: 40, bottom: -20,
                child: Container(width: 100, height: 100,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(0.06)))),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 80, 20, 20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: (m.logoUrl != null && m.logoUrl!.isNotEmpty)
                          ? ClipOval(child: Image.network(m.logoUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Center(child: Text(m.storeName.isNotEmpty ? m.storeName[0].toUpperCase() : 'M', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white)))))
                          : Center(
                              child: Text(
                                m.storeName.isNotEmpty ? m.storeName[0].toUpperCase() : 'M',
                                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: Colors.white),
                              ),
                            ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Text(
                                m.storeName,
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.white),
                              ),
                              if (m.isVerified) ...[
                                const SizedBox(width: 6),
                                const Icon(Icons.verified, color: Colors.white, size: 18),
                              ],
                            ],
                          ),
                          if (m.taglineEn != null || m.taglineAr != null)
                            Text(
                              lang == 'ar' ? (m.taglineAr ?? m.taglineEn ?? '') : (m.taglineEn ?? ''),
                              style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.8)),
                            ),
                          Text(m.city, style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(0.7))),
                        ],
                      ),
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

  Widget _buildStats(MerchantModel m, String Function(String) s) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          _StatItem(label: s('min_order'), value: fmtIQD(m.minimumOrderValueIQD)),
          _divider(),
          _StatItem(label: s('delivery'), value: '${m.deliveryDays}d'),
          _divider(),
          _StatItem(label: 'Net', value: 'Net ${m.paymentTermsDays}'),
          _divider(),
          _StatItem(label: '⭐', value: m.rating.toStringAsFixed(1)),
        ],
      ),
    );
  }

  Widget _divider() => Container(width: 1, height: 36, color: AppColors.border, margin: const EdgeInsets.symmetric(horizontal: 8));

  Widget _buildCategoryFilter(AsyncValue<List<ProductModel>> products, String lang) {
    return products.when(
      data: (list) {
        final cats = list.map((p) => p.category).toSet().toList();
        if (cats.isEmpty) return const SizedBox();
        return SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _FilterChip(label: 'All', active: _selectedCategory == null, onTap: () => setState(() => _selectedCategory = null)),
              ...cats.map((c) => _FilterChip(
                label: c,
                active: _selectedCategory == c,
                onTap: () => setState(() => _selectedCategory = c == _selectedCategory ? null : c),
              )),
            ],
          ),
        );
      },
      loading: () => const SizedBox(height: 44),
      error: (_, __) => const SizedBox(),
    );
  }

  Color _hexColor(String hex) {
    try {
      return Color(int.parse(hex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AppColors.primary;
    }
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  const _StatItem({required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSec)),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _FilterChip({required this.label, required this.active, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? AppColors.primary : AppColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: active ? Colors.white : AppColors.textSec),
        ),
      ),
    );
  }
}

class _CartBar extends ConsumerWidget {
  final String merchantId;
  final String merchantName;
  const _CartBar({required this.merchantId, required this.merchantName});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final merchantItems = cart.values.where((i) => i.product.merchantId == merchantId).toList();
    if (merchantItems.isEmpty) return const SizedBox();
    final total = merchantItems.fold(0.0, (s, i) => s + i.subtotal);
    final count = merchantItems.fold(0, (s, i) => s + i.quantity);
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: SafeArea(
        top: false,
        child: GestureDetector(
          onTap: () {},
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('$count', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text('View Cart', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                ),
                Text(fmtIQD(total), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
