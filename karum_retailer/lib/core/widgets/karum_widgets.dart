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
class ProductCard extends ConsumerStatefulWidget {
  final ProductModel product;
  final String lang;
  final VoidCallback onTap;

  const ProductCard({super.key, required this.product, required this.lang, required this.onTap});

  @override
  ConsumerState<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends ConsumerState<ProductCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _addCtrl;
  late final Animation<double> _addScale;
  bool _showAdded = false;

  @override
  void initState() {
    super.initState();
    _addCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    _addScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.75).chain(CurveTween(curve: Curves.easeIn)), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 0.75, end: 1.1).chain(CurveTween(curve: Curves.easeOutBack)), weight: 60),
    ]).animate(_addCtrl);
  }

  @override
  void dispose() {
    _addCtrl.dispose();
    super.dispose();
  }

  void _handleAdd(void Function(int) addDelta) async {
    addDelta(1);
    setState(() => _showAdded = true);
    await _addCtrl.forward(from: 0);
    await Future.delayed(const Duration(milliseconds: 800));
    if (mounted) setState(() => _showAdded = false);
  }

  @override
  Widget build(BuildContext context) {
    final cartQty = ref.watch(cartProvider.select((m) => m[widget.product.id]?.quantity ?? 0));
    void onAddDelta(int delta) => ref.read(cartProvider.notifier).add(widget.product, delta: delta);
    final name = widget.lang == 'ar' ? widget.product.nameAr : (widget.product.nameEn ?? widget.product.nameAr);
    final price = widget.product.effectivePrice;
    final hasDiscount = (widget.product.discount ?? 0) > 0;

    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 12, offset: const Offset(0, 2))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                      gradient: LinearGradient(colors: [AppColors.primaryPale, AppColors.divider], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    ),
                    child: widget.product.imageUrl != null && widget.product.imageUrl!.isNotEmpty
                        ? ClipRRect(
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                            child: Image.network(widget.product.imageUrl!, fit: BoxFit.cover, width: double.infinity,
                              errorBuilder: (_, __, ___) => _placeholder()),
                          )
                        : _placeholder(),
                  ),
                  if (hasDiscount)
                    Positioned(top: 8, left: 8, child: _badge('-${widget.product.discount}%', AppColors.primary)),
                  if (widget.product.isNew && !hasDiscount)
                    Positioned(top: 8, left: 8, child: _badge('NEW', AppColors.accent)),
                  if (!widget.product.inStock)
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.75),
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                      ),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                          child: Text(AppStrings.t(widget.lang, 'outOfStock'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.error)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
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
                              _fmtIQD(price / (1 - (widget.product.discount ?? 0) / 100)),
                              style: const TextStyle(fontSize: 11, color: AppColors.textSec, decoration: TextDecoration.lineThrough),
                            ),
                          Text(_fmtIQD(price), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primary)),
                        ],
                      ),
                      if (widget.product.inStock) _addButton(cartQty, onAddDelta),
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

  Widget _placeholder() => const Center(child: Opacity(opacity: 0.35, child: Text('📦', style: TextStyle(fontSize: 36))));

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
    return AnimatedBuilder(
      animation: _addScale,
      builder: (ctx, child) => Transform.scale(scale: _addScale.value, child: child),
      child: GestureDetector(
        onTap: () => _handleAdd(addDelta),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          height: 32,
          padding: _showAdded ? const EdgeInsets.symmetric(horizontal: 10) : EdgeInsets.zero,
          width: _showAdded ? null : 32,
          decoration: BoxDecoration(
            color: _showAdded ? AppColors.success : AppColors.primary,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: (_showAdded ? AppColors.success : AppColors.primary).withOpacity(0.4), blurRadius: 10, offset: const Offset(0, 3))],
          ),
          child: Center(
            child: _showAdded
              ? const Text('✓ أضيف', style: TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w700))
              : const Text('+', style: TextStyle(fontSize: 20, color: Colors.white, fontWeight: FontWeight.w300, height: 1)),
          ),
        ),
      ),
    );
  }

  Widget _qtyBtn(String label, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 26, height: 26,
      decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
      child: Center(child: Text(label, style: const TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.w700, height: 1))),
    ),
  );

  String _fmtIQD(double v) => '${v.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} د.ع';
}

// ── Bottom Nav Bar ─────────────────────────────────────────────────────────────
class KarumBottomNav extends StatefulWidget {
  final int activeIndex;
  final ValueChanged<int> onTap;
  final String lang;
  final int cartCount;

  const KarumBottomNav({super.key, required this.activeIndex, required this.onTap, required this.lang, required this.cartCount});

  @override
  State<KarumBottomNav> createState() => _KarumBottomNavState();
}

class _KarumBottomNavState extends State<KarumBottomNav> with SingleTickerProviderStateMixin {
  late final AnimationController _badgeCtrl;
  late final Animation<double> _badgeScale;
  int _prevCount = 0;

  @override
  void initState() {
    super.initState();
    _badgeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
    _badgeScale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.4).chain(CurveTween(curve: Curves.easeOut)), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.4, end: 0.9).chain(CurveTween(curve: Curves.easeIn)), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.9, end: 1.0).chain(CurveTween(curve: Curves.easeOut)), weight: 30),
    ]).animate(_badgeCtrl);
    _prevCount = widget.cartCount;
  }

  @override
  void didUpdateWidget(KarumBottomNav old) {
    super.didUpdateWidget(old);
    if (widget.cartCount > _prevCount) {
      _badgeCtrl.forward(from: 0);
    }
    _prevCount = widget.cartCount;
  }

  @override
  void dispose() {
    _badgeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = [
      {'icon': CupertinoIcons.house_fill, 'label': AppStrings.t(widget.lang, 'home')},
      {'icon': CupertinoIcons.search, 'label': AppStrings.t(widget.lang, 'search')},
      {'icon': CupertinoIcons.cart_fill, 'label': AppStrings.t(widget.lang, 'cart')},
      {'icon': CupertinoIcons.doc_text_fill, 'label': AppStrings.t(widget.lang, 'orders')},
      {'icon': CupertinoIcons.person_fill, 'label': AppStrings.t(widget.lang, 'profile')},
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
              final active = i == widget.activeIndex;
              return GestureDetector(
                onTap: () => widget.onTap(i),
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
                      if (i == 2 && widget.cartCount > 0)
                        Positioned(
                          top: -4, right: -6,
                          child: AnimatedBuilder(
                            animation: _badgeScale,
                            builder: (ctx, child) => Transform.scale(scale: _badgeScale.value, child: child),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10)),
                              child: Text('${widget.cartCount}', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w900, color: Colors.white)),
                            ),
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

// ── Wedge Card ─────────────────────────────────────────────────────────────────
class WedgeCard extends StatefulWidget {
  final String text;
  final String icon;
  final VoidCallback? onDismiss;
  final VoidCallback? onTap;
  final String? buttonLabel;

  const WedgeCard({
    super.key,
    required this.text,
    required this.icon,
    this.onDismiss,
    this.onTap,
    this.buttonLabel,
  });

  @override
  State<WedgeCard> createState() => _WedgeCardState();
}

class _WedgeCardState extends State<WedgeCard> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<Offset> _slide;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    _slide = Tween<Offset>(begin: const Offset(0.3, 0), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _ctrl.forward();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border(left: BorderSide(color: AppColors.primary, width: 3)),
              boxShadow: [BoxShadow(color: AppColors.primary.withOpacity(0.08), blurRadius: 12, offset: const Offset(0, 3))],
            ),
            child: Row(
              children: [
                Text(widget.icon, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.text,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.text, height: 1.4)),
                      if (widget.buttonLabel != null) ...[
                        const SizedBox(height: 6),
                        Text(widget.buttonLabel!,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary)),
                      ],
                    ],
                  ),
                ),
                if (widget.onDismiss != null)
                  GestureDetector(
                    onTap: widget.onDismiss,
                    child: const Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: Icon(Icons.close, size: 16, color: AppColors.textTer),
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

// ── Animated Counter ────────────────────────────────────────────────────────────
class AnimatedCounter extends StatefulWidget {
  final int value;
  final TextStyle style;
  final String suffix;
  final Duration duration;

  const AnimatedCounter({
    super.key,
    required this.value,
    required this.style,
    this.suffix = '',
    this.duration = const Duration(milliseconds: 800),
  });

  @override
  State<AnimatedCounter> createState() => _AnimatedCounterState();
}

class _AnimatedCounterState extends State<AnimatedCounter> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration);
    _anim = Tween<double>(begin: 0, end: widget.value.toDouble())
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _ctrl.forward();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Text('${_anim.value.toInt()}${widget.suffix}', style: widget.style),
    );
  }
}

// ── Warm Shimmer Skeleton ─────────────────────────────────────────────────────
class KarumShimmer extends StatefulWidget {
  final double width;
  final double height;
  final double radius;
  final EdgeInsetsGeometry? margin;

  const KarumShimmer({
    super.key,
    required this.width,
    required this.height,
    this.radius = 12,
    this.margin,
  });

  @override
  State<KarumShimmer> createState() => _KarumShimmerState();
}

class _KarumShimmerState extends State<KarumShimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        width: widget.width,
        height: widget.height,
        margin: widget.margin,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          gradient: LinearGradient(
            colors: [
              Color.lerp(const Color(0xFFFDF6EC), const Color(0xFFF5E6D0), _anim.value)!,
              Color.lerp(const Color(0xFFF5E6D0), const Color(0xFFEDD9B8), _anim.value)!,
              Color.lerp(const Color(0xFFFDF6EC), const Color(0xFFF5E6D0), _anim.value)!,
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
      ),
    );
  }
}

// ── Fade-In List Item (scroll entrance) ──────────────────────────────────────
class FadeInListItem extends StatefulWidget {
  final Widget child;
  final int index;
  final int delayMs;

  const FadeInListItem({
    super.key,
    required this.child,
    this.index = 0,
    this.delayMs = 30,
  });

  @override
  State<FadeInListItem> createState() => _FadeInListItemState();
}

class _FadeInListItemState extends State<FadeInListItem> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));

    final delay = widget.index * widget.delayMs;
    if (delay == 0) {
      _ctrl.forward();
    } else {
      Future.delayed(Duration(milliseconds: delay), () {
        if (mounted) _ctrl.forward();
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

// ── Helpers ───────────────────────────────────────────────────────────────────
String fmtIQD(double v) => '${v.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (m) => '${m[1]},')} د.ع';
