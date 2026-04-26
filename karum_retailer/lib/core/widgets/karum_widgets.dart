import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_colors.dart';
import '../../constants/app_strings.dart';
import '../models/product_model.dart';
import '../models/merchant_model.dart';
import '../providers/app_providers.dart';

// ── Pill Tab Bar ─────────────────────────────────────────────────────────────
class PillTabBar extends StatelessWidget {
  final List<String> tabs;
  final int activeIndex;
  final ValueChanged<int> onChanged;

  const PillTabBar({super.key, required this.tabs, required this.activeIndex, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: tabs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final active = i == activeIndex;
          return GestureDetector(
            onTap: () => onChanged(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: active ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: active
                    ? [BoxShadow(color: AppColors.primary.withOpacity(0.35), blurRadius: 10, offset: const Offset(0, 3))]
                    : [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4)],
              ),
              child: Text(
                tabs[i],
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: active ? Colors.white : AppColors.textSec,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Section Header ────────────────────────────────────────────────────────────
class SectionHeader extends StatelessWidget {
  final String title;
  final String? seeAllLabel;
  final VoidCallback? onSeeAll;

  const SectionHeader({super.key, required this.title, this.seeAllLabel, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text, letterSpacing: -0.3)),
          if (onSeeAll != null)
            GestureDetector(
              onTap: onSeeAll,
              child: Text(seeAllLabel ?? 'See all', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
            ),
        ],
      ),
    );
  }
}

// ── Merchant Card (horizontal scroll) ─────────────────────────────────────────
class MerchantCardWidget extends StatelessWidget {
  final MerchantModel merchant;
  final String lang;
  final VoidCallback onTap;

  const MerchantCardWidget({super.key, required this.merchant, required this.lang, required this.onTap});

  Color get _cardColor {
    try {
      final hex = merchant.color.replaceAll('#', '');
      return Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = merchant.storeName;
    final tagline = lang == 'ar' ? (merchant.taglineAr ?? merchant.taglineEn ?? '') : (merchant.taglineEn ?? '');
    final cardBg = _cardColor.withOpacity(0.12);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 220,
        height: 160,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [_cardColor, _cardColor.withOpacity(0.7), _cardColor.withOpacity(0.4)],
          ),
          boxShadow: [BoxShadow(color: _cardColor.withOpacity(0.35), blurRadius: 16, offset: const Offset(0, 6))],
        ),
        child: Stack(
          children: [
            // Decorative circles
            Positioned(top: -30, right: -30, child: _circle(110, 0.12)),
            Positioned(bottom: -20, left: -20, child: _circle(80, 0.07)),

            // Verified badge
            if (merchant.isVerified)
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(20)),
                  child: Text(AppStrings.t(lang, 'verified'), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white)),
                ),
              ),

            // Content
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  // Logo initial
                  Container(
                    width: 46, height: 46,
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.3), borderRadius: BorderRadius.circular(14)),
                    child: (merchant.logoUrl != null && merchant.logoUrl!.isNotEmpty)
                        ? ClipRRect(borderRadius: BorderRadius.circular(14), child: Image.network(merchant.logoUrl!, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Center(child: Text(name.isNotEmpty ? name[0].toUpperCase() : '🏪', style: const TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.w900)))))
                        : Center(child: Text(name.isNotEmpty ? name[0].toUpperCase() : '🏪', style: const TextStyle(fontSize: 22, color: Colors.white, fontWeight: FontWeight.w900))),
                  ),
                  const SizedBox(height: 10),
                  Text(name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Colors.white)),
                  if (tagline.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(tagline, style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(0.8)), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _badge('⭐ ${merchant.rating.toStringAsFixed(1)}'),
                      const SizedBox(width: 6),
                      _badge('🚚 ${merchant.deliveryDays}d'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circle(double size, double opacity) => Container(
    width: size, height: size,
    decoration: BoxDecoration(color: Colors.white.withOpacity(opacity), shape: BoxShape.circle),
  );

  Widget _badge(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: Colors.white.withOpacity(0.25), borderRadius: BorderRadius.circular(20)),
    child: Text(text, style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600)),
  );
}

// ── Category Chip ─────────────────────────────────────────────────────────────
class CategoryChip extends StatelessWidget {
  final String emoji;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const CategoryChip({super.key, required this.emoji, required this.label, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 60, height: 60,
            decoration: BoxDecoration(
              color: isActive ? AppColors.primary : AppColors.primaryPale,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: isActive ? AppColors.primary : Colors.transparent, width: 2),
              boxShadow: isActive ? [BoxShadow(color: AppColors.primary.withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 3))] : [],
            ),
            child: Center(child: Text(emoji, style: const TextStyle(fontSize: 26))),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 60,
            child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: isActive ? AppColors.primary : AppColors.textSec), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

// ── Product Card (grid) ───────────────────────────────────────────────────────
class ProductCard extends ConsumerWidget {
  final ProductModel product;
  final String lang;
  final VoidCallback onTap;

  const ProductCard({super.key, required this.product, required this.lang, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartQty = ref.watch(cartProvider.select((m) => m[product.id]?.quantity ?? 0));
    void onAddDelta(int delta) => ref.read(cartProvider.notifier).add(product, delta: delta);
    final name = lang == 'ar' ? product.nameAr : (product.nameEn ?? product.nameAr);
    final price = product.effectivePrice;
    final hasDiscount = (product.discount ?? 0) > 0;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Image area
            Expanded(
              child: Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                      gradient: LinearGradient(colors: [AppColors.primaryPale, AppColors.divider], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    ),
                    child: product.imageUrl != null && product.imageUrl!.isNotEmpty
                        ? ClipRRect(
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                            child: Image.network(product.imageUrl!, fit: BoxFit.cover, width: double.infinity,
                              errorBuilder: (_, __, ___) => _placeholder()),
                          )
                        : _placeholder(),
                  ),
                  if (hasDiscount)
                    Positioned(top: 8, left: 8, child: _badge('-${product.discount}%', AppColors.primary)),
                  if (product.isNew && !hasDiscount)
                    Positioned(top: 8, left: 8, child: _badge('NEW', AppColors.accent)),
                  if (!product.inStock)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.75),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                      ),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                          child: Text(AppStrings.t(lang, 'outOfStock'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.error)),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Info
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.text, height: 1.3), maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (hasDiscount)
                            Text(
                              _fmtIQD(price / (1 - (product.discount ?? 0) / 100)),
                              style: const TextStyle(fontSize: 11, color: AppColors.textSec, decoration: TextDecoration.lineThrough),
                            ),
                          Text(_fmtIQD(price), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primary)),
                        ],
                      ),
                      if (product.inStock) _addButton(cartQty, onAddDelta),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() => Center(child: Opacity(opacity: 0.35, child: Text('📦', style: TextStyle(fontSize: 36))));

  Widget _badge(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
    child: Text(text, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.white)),
  );

  Widget _addButton(int qty, void Function(int) addDelta) {
    if (qty > 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(color: AppColors.primaryPale, borderRadius: BorderRadius.circular(20)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _qtyBtn('−', () => addDelta(-1)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text('$qty', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.text)),
            ),
            _qtyBtn('+', () => addDelta(1)),
          ],
        ),
      );
    }
    return GestureDetector(
      onTap: () => addDelta(1),
      child: Container(
        width: 32, height: 32,
        decoration: BoxDecoration(
          color: AppColors.primary,
          shape: BoxShape.circle,
          boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 3))],
        ),
        child: const Center(child: Text('+', style: TextStyle(fontSize: 20, color: Colors.white, fontWeight: FontWeight.w300, height: 1))),
      ),
    );
  }

  Widget _qtyBtn(String label, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 26, height: 26,
      decoration: BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
      child: Center(child: Text(label, style: const TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.w700, height: 1))),
    ),
  );

  String _fmtIQD(double v) => '${v.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} د.ع';
}

// ── Bottom Nav Bar ─────────────────────────────────────────────────────────────
class KarumBottomNav extends StatelessWidget {
  final int activeIndex;
  final ValueChanged<int> onTap;
  final String lang;
  final int cartCount;

  const KarumBottomNav({super.key, required this.activeIndex, required this.onTap, required this.lang, required this.cartCount});

  @override
  Widget build(BuildContext context) {
    final items = [
      {'icon': CupertinoIcons.house_fill, 'label': AppStrings.t(lang, 'home')},
      {'icon': CupertinoIcons.search, 'label': AppStrings.t(lang, 'search')},
      {'icon': CupertinoIcons.cart_fill, 'label': AppStrings.t(lang, 'cart')},
      {'icon': CupertinoIcons.doc_text_fill, 'label': AppStrings.t(lang, 'orders')},
      {'icon': CupertinoIcons.person_fill, 'label': AppStrings.t(lang, 'profile')},
    ];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.96),
        border: Border(top: BorderSide(color: AppColors.border, width: 1)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (i) {
              final active = i == activeIndex;
              return GestureDetector(
                onTap: () => onTap(i),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(items[i]['icon'] as IconData, size: 22, color: active ? AppColors.primary : AppColors.textTer),
                          const SizedBox(height: 3),
                          Text(items[i]['label'] as String, style: TextStyle(fontSize: 10, fontWeight: active ? FontWeight.w700 : FontWeight.w500, color: active ? AppColors.primary : AppColors.textTer)),
                        ],
                      ),
                      if (i == 2 && cartCount > 0)
                        Positioned(
                          top: -4, right: -6,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
                            child: Text('$cartCount', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white)),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ── Back Header ────────────────────────────────────────────────────────────────
class KarumBackHeader extends StatelessWidget {
  final String? title;
  final VoidCallback onBack;
  final Widget? trailing;
  final bool light;

  const KarumBackHeader({super.key, this.title, required this.onBack, this.trailing, this.light = false});

  @override
  Widget build(BuildContext context) {
    final color = light ? Colors.white : AppColors.text;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          GestureDetector(
            onTap: onBack,
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: light ? Colors.white.withOpacity(0.2) : AppColors.surface,
                shape: BoxShape.circle,
                border: light ? null : Border.all(color: AppColors.border),
              ),
              child: Icon(CupertinoIcons.chevron_back, size: 18, color: color),
            ),
          ),
          const SizedBox(width: 10),
          if (title != null)
            Expanded(child: Text(title!, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color))),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

// ── Toast ─────────────────────────────────────────────────────────────────────
class KarumToast extends StatelessWidget {
  final String message;
  const KarumToast({super.key, required this.message});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
    decoration: BoxDecoration(color: AppColors.text, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 20)]),
    child: Text(message, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
  );
}

// ── Helpers ───────────────────────────────────────────────────────────────────
String fmtIQD(double v) => '${v.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} د.ع';
