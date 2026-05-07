import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/models/product_model.dart';
import '../../core/widgets/karum_widgets.dart';
import '../../constants/app_strings.dart';
import '../product/product_screen.dart';

class CategoryScreen extends ConsumerStatefulWidget {
  final String? initialCategory;

  const CategoryScreen({super.key, this.initialCategory});

  @override
  ConsumerState<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends ConsumerState<CategoryScreen> {
  String? _selectedCategory;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final s = (String k) => AppStrings.t(lang, k);
    final categoriesAsync = ref.watch(categoriesProvider);
    final key = '${_selectedCategory ?? ''}||';
    final productsAsync = ref.watch(productsProvider(key));

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          // App bar
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.border),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.text),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _selectedCategory ?? s('categories'),
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // 2-row category grid
          SliverToBoxAdapter(
            child: categoriesAsync.when(
              data: (cats) => _CategoryGrid(
                categories: cats,
                selected: _selectedCategory,
                onSelect: (c) => setState(() => _selectedCategory = c == _selectedCategory ? null : c),
              ),
              loading: () => const SizedBox(height: 140, child: Center(child: CircularProgressIndicator())),
              error: (_, __) => const SizedBox(height: 8),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 12)),

          // Section title
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text(
                _selectedCategory ?? s('category_products'),
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text),
              ),
            ),
          ),

          // Products with slide+fade animation
          productsAsync.when(
            data: (list) => _AnimatedProductsGrid(products: list, lang: lang, onTap: _openProduct),
            loading: () => const SliverToBoxAdapter(child: _ShimmerGrid()),
            error: (_, __) => const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ),

          const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
        ],
      ),
    );
  }

  void _openProduct(ProductModel p) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => ProductScreen(product: p)));
  }
}

// ── 2-row horizontal category grid ────────────────────────────────────────────
class _CategoryGrid extends StatelessWidget {
  final List<String> categories;
  final String? selected;
  final ValueChanged<String> onSelect;

  const _CategoryGrid({required this.categories, required this.selected, required this.onSelect});

  static const _categoryEmojis = <String, String>{
    'beverages': '🥤',
    'مشروبات': '🥤',
    'snacks': '🍬',
    'وجبات خفيفة': '🍬',
    'household': '🧴',
    'منزلية': '🧴',
    'cleaning': '🧹',
    'تنظيف': '🧹',
    'canned': '🥫',
    'معلبات': '🥫',
    'frozen': '🧊',
    'مجمدات': '🧊',
    'dairy': '🥛',
    'ألبان': '🥛',
    'bakery': '🍞',
    'مخبوزات': '🍞',
    'meat': '🥩',
    'لحوم': '🥩',
    'produce': '🥦',
    'خضروات': '🥦',
    'sweets': '🍭',
    'حلويات': '🍭',
    'personal care': '🧼',
    'عناية شخصية': '🧼',
    'electronics': '📱',
    'إلكترونيات': '📱',
    'عام': '🛒',
    'general': '🛒',
  };

  String _emoji(String cat) {
    return _categoryEmojis[cat.toLowerCase()] ?? _categoryEmojis[cat] ?? '📦';
  }

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox(height: 8);
    return SizedBox(
      height: 160,
      child: GridView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 0.85,
        ),
        itemCount: categories.length,
        itemBuilder: (ctx, i) {
          final cat = categories[i];
          final isActive = selected == cat;
          return GestureDetector(
            onTap: () => onSelect(cat),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                color: isActive ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: isActive ? AppColors.primary : AppColors.border),
                boxShadow: isActive
                    ? [BoxShadow(color: AppColors.primary.withOpacity(0.3), blurRadius: 10, offset: const Offset(0, 3))]
                    : [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 6)],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(_emoji(cat), style: const TextStyle(fontSize: 24)),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      cat,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isActive ? Colors.white : AppColors.text,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Products grid with slide+fade animation ────────────────────────────────────
class _AnimatedProductsGrid extends StatefulWidget {
  final List<ProductModel> products;
  final String lang;
  final ValueChanged<ProductModel> onTap;

  const _AnimatedProductsGrid({required this.products, required this.lang, required this.onTap});

  @override
  State<_AnimatedProductsGrid> createState() => _AnimatedProductsGridState();
}

class _AnimatedProductsGridState extends State<_AnimatedProductsGrid> {
  @override
  Widget build(BuildContext context) {
    if (widget.products.isEmpty) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: Text('No products found', style: TextStyle(color: AppColors.textSec))),
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.72,
        ),
        delegate: SliverChildBuilderDelegate(
          (ctx, i) => _FadeSlideItem(
            index: i,
            child: ProductCard(
              product: widget.products[i],
              lang: widget.lang,
              onTap: () => widget.onTap(widget.products[i]),
            ),
          ),
          childCount: widget.products.length,
        ),
      ),
    );
  }
}

// ── Single fade+slide animated item ───────────────────────────────────────────
class _FadeSlideItem extends StatefulWidget {
  final int index;
  final Widget child;

  const _FadeSlideItem({required this.index, required this.child});

  @override
  State<_FadeSlideItem> createState() => _FadeSlideItemState();
}

class _FadeSlideItemState extends State<_FadeSlideItem> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.18), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));

    Future.delayed(Duration(milliseconds: 40 * (widget.index % 10)), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: _fade,
        child: SlideTransition(position: _slide, child: widget.child),
      );
}

// ── Shimmer placeholder ────────────────────────────────────────────────────────
class _ShimmerGrid extends StatelessWidget {
  const _ShimmerGrid();
  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.72,
      ),
      itemCount: 6,
      itemBuilder: (_, __) => Container(
        decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}
