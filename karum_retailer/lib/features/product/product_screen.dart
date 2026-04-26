import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/models/product_model.dart';
import '../../core/widgets/karum_widgets.dart';
import '../../constants/app_strings.dart';

class ProductScreen extends ConsumerStatefulWidget {
  final ProductModel product;
  const ProductScreen({super.key, required this.product});

  @override
  ConsumerState<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends ConsumerState<ProductScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  int _qty = 1;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _qty = widget.product.minOrderQuantity.clamp(1, 999);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  double get _effectiveUnitPrice {
    final p = widget.product;
    if (p.priceTiers.isEmpty) return p.effectivePrice;
    PriceTier? best;
    for (final tier in p.priceTiers) {
      if (_qty >= tier.minQuantity) best = tier;
    }
    return best?.priceIQD ?? p.effectivePrice;
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final s = (String k) => AppStrings.t(lang, k);
    final p = widget.product;
    final cartQty = ref.watch(cartProvider.select((m) => m[p.id]?.quantity ?? 0));
    final name = lang == 'ar' ? p.nameAr : (p.nameEn ?? p.nameAr);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          _buildImageAppBar(context, p, name),
          SliverToBoxAdapter(child: _buildInfo(p, name, s)),
          if (p.priceTiers.isNotEmpty)
            SliverToBoxAdapter(child: _buildPriceTiers(p, s)),
          SliverToBoxAdapter(child: _buildTabs(p, lang, s)),
          const SliverPadding(padding: EdgeInsets.only(bottom: 120)),
        ],
      ),
      bottomSheet: _buildBottomBar(context, p, cartQty, s),
    );
  }

  Widget _buildImageAppBar(BuildContext context, ProductModel p, String name) {
    return SliverAppBar(
      expandedHeight: 280,
      pinned: true,
      backgroundColor: AppColors.surface,
      leading: GestureDetector(
        onTap: () => Navigator.pop(context),
        child: Container(
          margin: const EdgeInsets.all(8),
          decoration: const BoxDecoration(color: Colors.white70, shape: BoxShape.circle),
          child: const Icon(Icons.arrow_back, color: AppColors.text),
        ),
      ),
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          color: AppColors.surface,
          child: (p.imageUrl != null && p.imageUrl!.isNotEmpty)
              ? Image.network(p.imageUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: AppColors.primaryPale))
              : Container(
                  color: AppColors.primaryPale,
                  child: Center(
                    child: Text(
                      p.nameAr.isNotEmpty ? p.nameAr[0] : '📦',
                      style: const TextStyle(fontSize: 80),
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _buildInfo(ProductModel p, String name, String Function(String) s) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if ((p.discount ?? 0) > 0)
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.error,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('-${p.discount}%', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
                ),
              if (p.isNew)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.accentDark,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('NEW', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text, height: 1.2)),
          const SizedBox(height: 4),
          Row(
            children: [
              Text('${s('unit')}: ${p.unit}', style: const TextStyle(fontSize: 13, color: AppColors.textSec)),
              if (p.sku != null) ...[
                const Text(' · ', style: TextStyle(color: AppColors.textTer)),
                Text('SKU: ${p.sku}', style: const TextStyle(fontSize: 13, color: AppColors.textSec)),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                fmtIQD(_effectiveUnitPrice),
                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
              const Text(' / unit', style: TextStyle(fontSize: 13, color: AppColors.textSec)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Container(
                width: 8, height: 8,
                decoration: BoxDecoration(
                  color: p.inStock ? AppColors.success : AppColors.error,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                p.inStock ? '${p.stockQuantity} ${s('in_stock')}' : s('out_of_stock'),
                style: TextStyle(
                  fontSize: 13,
                  color: p.inStock ? AppColors.success : AppColors.error,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          if (p.minOrderQuantity > 1) ...[
            const SizedBox(height: 4),
            Text(
              'Min. order: ${p.minOrderQuantity} ${p.unit}',
              style: const TextStyle(fontSize: 12, color: AppColors.textSec),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildPriceTiers(ProductModel p, String Function(String) s) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(s('bulk_pricing'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text)),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: List.generate(p.priceTiers.length, (i) {
                final tier = p.priceTiers[i];
                final isActive = _qty >= tier.minQuantity &&
                    (i == p.priceTiers.length - 1 || _qty < p.priceTiers[i + 1].minQuantity);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isActive ? AppColors.primaryPale : Colors.transparent,
                    borderRadius: i == 0
                        ? const BorderRadius.vertical(top: Radius.circular(14))
                        : i == p.priceTiers.length - 1
                            ? const BorderRadius.vertical(bottom: Radius.circular(14))
                            : BorderRadius.zero,
                    border: i < p.priceTiers.length - 1
                        ? const Border(bottom: BorderSide(color: AppColors.border))
                        : null,
                  ),
                  child: Row(
                    children: [
                      if (isActive)
                        const Icon(Icons.check_circle, color: AppColors.primary, size: 16)
                      else
                        const SizedBox(width: 16),
                      const SizedBox(width: 8),
                      Text(
                        '${tier.minQuantity}+ ${p.unit}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                          color: isActive ? AppColors.primary : AppColors.text,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        fmtIQD(tier.priceIQD),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: isActive ? AppColors.primary : AppColors.text,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs(ProductModel p, String lang, String Function(String) s) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TabBar(
            controller: _tabCtrl,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSec,
            indicatorColor: AppColors.primary,
            indicatorSize: TabBarIndicatorSize.label,
            tabs: [Tab(text: s('description')), Tab(text: s('specs'))],
          ),
        ),
        SizedBox(
          height: 160,
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  p.description ?? 'No description available.',
                  style: const TextStyle(fontSize: 14, color: AppColors.textSec, height: 1.6),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SpecRow(label: 'Category', value: p.category),
                    _SpecRow(label: 'Unit', value: p.unit),
                    if (p.sku != null) _SpecRow(label: 'SKU', value: p.sku!),
                    _SpecRow(label: 'Min Order', value: '${p.minOrderQuantity} ${p.unit}'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context, ProductModel p, int cartQty, String Function(String) s) {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove, size: 18),
                        onPressed: _qty > (p.minOrderQuantity.clamp(1, 999))
                            ? () => setState(() => _qty--)
                            : null,
                        color: AppColors.text,
                      ),
                      Text('$_qty', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      IconButton(
                        icon: const Icon(Icons.add, size: 18),
                        onPressed: () => setState(() => _qty++),
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: p.inStock ? () {
                      ref.read(cartProvider.notifier).add(p, delta: _qty - cartQty);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Added to cart'),
                          backgroundColor: AppColors.primary,
                          duration: const Duration(seconds: 2),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    } : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: p.inStock ? AppColors.primary : AppColors.border,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Center(
                        child: Text(
                          p.inStock ? s('add_to_cart') : s('out_of_stock'),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SpecRow extends StatelessWidget {
  final String label;
  final String value;
  const _SpecRow({required this.label, required this.value});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSec)),
          ),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text)),
        ],
      ),
    );
  }
}
