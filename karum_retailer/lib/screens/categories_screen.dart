import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/config/runtime_config.dart';
import '../data/repository.dart' show CATS, SUBCATS;
import '../data/models.dart';
import '../data/api_models.dart';
import '../providers/api_providers.dart';
import '../theme.dart';
import '../widgets/item_card.dart';
import '../widgets/cat_icon.dart';
import '../widgets/pressable.dart';

enum _Sort { priceAsc, priceDesc, ratingDesc }

class CategoriesScreen extends ConsumerStatefulWidget {
  final String? initialCatId;
  const CategoriesScreen({super.key, this.initialCatId});

  @override
  ConsumerState<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends ConsumerState<CategoriesScreen>
    with TickerProviderStateMixin {
  late String _activeCat;
  String _activeSub = 'all';
  _Sort _sort = _Sort.priceAsc;
  bool _inStockOnly = false;
  final _scrollCtrl = ScrollController();
  late AnimationController _fadeCtrl;

  @override
  void initState() {
    super.initState();
    _activeCat = widget.initialCatId ?? '';
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    )..forward();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  List<String> get _subs =>
      RuntimeConfig.isDemoMode ? (SUBCATS[_activeCat] ?? ['الكل']) : ['الكل'];

  List<ApiProduct> _filterSortApi(List<ApiProduct>? apiList) {
    var list = apiList ?? <ApiProduct>[];
    if (_inStockOnly) list = list.where((p) => p.stockQuantity > 0).toList();
    switch (_sort) {
      case _Sort.priceAsc:
        list.sort((a, b) => a.priceIQD.compareTo(b.priceIQD));
      case _Sort.priceDesc:
        list.sort((a, b) => b.priceIQD.compareTo(a.priceIQD));
      case _Sort.ratingDesc:
        list.sort((a, b) => a.merchantName.compareTo(b.merchantName));
    }
    return list;
  }

  void _selectCat(String id) {
    setState(() {
      _activeCat = id;
      _activeSub = 'all';
    });
    _fadeCtrl.reset();
    _fadeCtrl.forward();
    _scrollCtrl.jumpTo(0);
  }

  void _selectSub(String id) {
    setState(() => _activeSub = id);
    _fadeCtrl.reset();
    _fadeCtrl.forward();
  }

  void _cycleSortPrice() {
    setState(() {
      _sort = _sort == _Sort.priceAsc ? _Sort.priceDesc : _Sort.priceAsc;
    });
    _fadeCtrl.reset();
    _fadeCtrl.forward();
  }

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _FilterSheet(
        sort: _sort,
        inStockOnly: _inStockOnly,
        onApply: (sort, inStock) {
          setState(() {
            _sort = sort;
            _inStockOnly = inStock;
          });
          _fadeCtrl.reset();
          _fadeCtrl.forward();
        },
      ),
    );
  }

  String get _sortLabel {
    switch (_sort) {
      case _Sort.priceAsc:
        return 'الأقل سعراً';
      case _Sort.priceDesc:
        return 'الأعلى سعراً';
      case _Sort.ratingDesc:
        return 'الأعلى تقييماً';
    }
  }

  bool get _filterActive => _inStockOnly || _sort == _Sort.ratingDesc;

  @override
  Widget build(BuildContext context) {
    final catsAsync = ref.watch(categoriesProvider);
    final cats =
        catsAsync.valueOrNull?.map((c) => c.toCategory()).toList() ??
        (RuntimeConfig.isDemoMode ? CATS : <Category>[]);

    // When API cats first load and no initialCatId was given, select the first API cat
    if (catsAsync.hasValue && widget.initialCatId == null) {
      final apiCatIds = cats.map((c) => c.id).toSet();
      if ((!apiCatIds.contains(_activeCat) || _activeCat.isEmpty) &&
          cats.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _activeCat = cats.first.id);
        });
      }
    }
    if (catsAsync.isLoading && cats.isEmpty) {
      return Scaffold(
        backgroundColor: AppTheme.bg,
        body: const Center(
          child: CircularProgressIndicator(color: AppTheme.brand),
        ),
      );
    }
    if (catsAsync.hasError && cats.isEmpty) {
      return Scaffold(
        backgroundColor: AppTheme.bg,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'تعذّر تحميل الفئات',
                  style: AppTheme.cairo(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Pressable(
                  onTap: () => ref.invalidate(categoriesProvider),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.line),
                    ),
                    child: Text(
                      'إعادة المحاولة',
                      style: AppTheme.cairo(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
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
    if (cats.isEmpty) {
      return Scaffold(
        backgroundColor: AppTheme.bg,
        body: Center(
          child: Text(
            'لا توجد فئات متاحة حالياً',
            style: AppTheme.cairo(fontSize: 12, color: AppTheme.ink3),
          ),
        ),
      );
    }
    final cat = cats.firstWhere(
      (c) => c.id == _activeCat,
      orElse: () => cats.first,
    );

    final apiProductsAsync = ref.watch(productsByCatProvider(cat.name));
    final apiProducts = _filterSortApi(apiProductsAsync.valueOrNull);
    final isAll = _activeSub == 'all';

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              color: AppTheme.bg,
              child: Row(
                children: [
                  Pressable(
                    onTap: () {
                      if (Navigator.of(context).canPop()) {
                        context.pop();
                        return;
                      }
                      context.go('/home');
                    },
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        border: Border.all(color: AppTheme.line),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.arrow_forward,
                        size: 16,
                        color: AppTheme.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'الفئات',
                          style: AppTheme.cairo(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${arnFormat(cats.length)} فئة · ١٢٠٠+ منتج',
                          style: AppTheme.cairo(
                            fontSize: 10.5,
                            color: AppTheme.ink3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Pressable(
                    onTap: () => context.push('/search'),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        border: Border.all(color: AppTheme.line),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.search,
                        size: 16,
                        color: AppTheme.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Category strip
            SizedBox(
              height: 106,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
                itemCount: cats.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, i) {
                  final c = cats[i];
                  return _CatStripItem(
                    cat: c,
                    isActive: c.id == _activeCat,
                    onTap: () => _selectCat(c.id),
                  );
                },
              ),
            ),

            // Sub-category chips
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
                itemCount: _subs.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (context, i) {
                  final s = _subs[i];
                  final id = i == 0 ? 'all' : s;
                  final isActive = _activeSub == id;
                  return Pressable(
                    onTap: () => _selectSub(id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: isActive ? AppTheme.ink : AppTheme.surface,
                        border: Border.all(
                          color: isActive ? AppTheme.ink : AppTheme.line,
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        s,
                        style: AppTheme.cairo(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isActive ? Colors.white : AppTheme.ink2,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Filter bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: cat.fg,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        cat.name,
                        style: AppTheme.cairo(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        ' · ${arnFormat(apiProducts.length)} منتج',
                        style: AppTheme.cairo(
                          fontSize: 11,
                          color: AppTheme.ink3,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      // Sort button — cycles price asc/desc
                      Pressable(
                        onTap: _cycleSortPrice,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _sort != _Sort.ratingDesc
                                ? AppTheme.ink
                                : AppTheme.surface,
                            border: Border.all(
                              color: _sort != _Sort.ratingDesc
                                  ? AppTheme.ink
                                  : AppTheme.line,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _sort == _Sort.priceAsc
                                    ? Icons.arrow_upward
                                    : Icons.arrow_downward,
                                size: 11,
                                color: _sort != _Sort.ratingDesc
                                    ? Colors.white
                                    : AppTheme.ink2,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _sortLabel,
                                style: AppTheme.cairo(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: _sort != _Sort.ratingDesc
                                      ? Colors.white
                                      : AppTheme.ink2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      // Filter sheet button
                      Pressable(
                        onTap: _showFilterSheet,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: _filterActive
                                ? AppTheme.brand
                                : AppTheme.surface,
                            border: Border.all(
                              color: _filterActive
                                  ? AppTheme.brand
                                  : AppTheme.line,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.tune,
                                size: 12,
                                color: _filterActive
                                    ? Colors.white
                                    : AppTheme.ink2,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'تصفية',
                                style: AppTheme.cairo(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: _filterActive
                                      ? Colors.white
                                      : AppTheme.ink2,
                                ),
                              ),
                              if (_filterActive) ...[
                                const SizedBox(width: 4),
                                Container(
                                  width: 14,
                                  height: 14,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: Text(
                                      '!',
                                      style: AppTheme.mono(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                        color: AppTheme.brand,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Products
            Expanded(
              child: apiProductsAsync.isLoading && apiProducts.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(color: AppTheme.brand),
                    )
                  : apiProducts.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Text(
                          'لا توجد منتجات في هذه الفئة',
                          style: AppTheme.cairo(
                            fontSize: 12,
                            color: AppTheme.ink3,
                          ),
                        ),
                      ),
                    )
                  : isAll
                  ? _AnimatedGrid(
                      key: ValueKey('all-$_activeCat-$_sort-$_inStockOnly'),
                      apiProducts: apiProducts,
                      scrollController: _scrollCtrl,
                    )
                  : _StaticGrid(
                      key: ValueKey(
                        'sub-$_activeCat-$_activeSub-$_sort-$_inStockOnly',
                      ),
                      apiProducts: apiProducts,
                      scrollController: _scrollCtrl,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Filter bottom sheet ─────────────────────────────────────────────────────

class _FilterSheet extends StatefulWidget {
  final _Sort sort;
  final bool inStockOnly;
  final void Function(_Sort sort, bool inStock) onApply;

  const _FilterSheet({
    required this.sort,
    required this.inStockOnly,
    required this.onApply,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late _Sort _sort;
  late bool _inStock;

  @override
  void initState() {
    super.initState();
    _sort = widget.sort;
    _inStock = widget.inStockOnly;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.line,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'ترتيب النتائج',
            style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          ...[
            (_Sort.priceAsc, 'الأقل سعراً', Icons.arrow_upward),
            (_Sort.priceDesc, 'الأعلى سعراً', Icons.arrow_downward),
            (_Sort.ratingDesc, 'الأعلى تقييماً', Icons.star_outline_rounded),
          ].map(
            (t) => Pressable(
              onTap: () => setState(() => _sort = t.$1),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: _sort == t.$1 ? AppTheme.brandTint : AppTheme.surface,
                  border: Border.all(
                    color: _sort == t.$1 ? AppTheme.brand : AppTheme.line,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      t.$3,
                      size: 16,
                      color: _sort == t.$1 ? AppTheme.brand : AppTheme.ink2,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      t.$2,
                      style: AppTheme.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: _sort == t.$1 ? AppTheme.brand : AppTheme.ink,
                      ),
                    ),
                    const Spacer(),
                    if (_sort == t.$1)
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 18,
                        color: AppTheme.brand,
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Divider(color: AppTheme.line),
          const SizedBox(height: 6),
          Text(
            'تصفية',
            style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Pressable(
            onTap: () => setState(() => _inStock = !_inStock),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: _inStock ? AppTheme.greenSoft : AppTheme.surface,
                border: Border.all(
                  color: _inStock ? AppTheme.green : AppTheme.line,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 16,
                    color: _inStock ? AppTheme.green : AppTheme.ink2,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'متوفر في المخزن فقط',
                    style: AppTheme.cairo(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: _inStock ? AppTheme.green : AppTheme.ink,
                    ),
                  ),
                  const Spacer(),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: _inStock ? AppTheme.green : Colors.transparent,
                      border: Border.all(
                        color: _inStock ? AppTheme.green : AppTheme.line,
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: _inStock
                        ? const Icon(
                            Icons.check_rounded,
                            size: 13,
                            color: Colors.white,
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Pressable(
                  onTap: () {
                    setState(() {
                      _sort = _Sort.priceAsc;
                      _inStock = false;
                    });
                  },
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      border: Border.all(color: AppTheme.line),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Center(
                      child: Text(
                        'إعادة ضبط',
                        style: AppTheme.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.ink2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: Pressable(
                  onTap: () {
                    widget.onApply(_sort, _inStock);
                    Navigator.of(context).pop();
                  },
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppTheme.brand,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Center(
                      child: Text(
                        'تطبيق',
                        style: AppTheme.cairo(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── Grids ───────────────────────────────────────────────────────────────────

class _AnimatedGrid extends StatefulWidget {
  final List<ApiProduct> apiProducts;
  final ScrollController scrollController;
  const _AnimatedGrid({
    super.key,
    required this.apiProducts,
    required this.scrollController,
  });
  @override
  State<_AnimatedGrid> createState() => _AnimatedGridState();
}

class _AnimatedGridState extends State<_AnimatedGrid>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rows = _toRows(widget.apiProducts);
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) => ListView.separated(
        controller: widget.scrollController,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        itemCount: rows.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, rowIdx) {
          final delay = (rowIdx * 70.0 / 1000.0).clamp(0.0, 0.65);
          final anim = Tween(begin: 0.0, end: 1.0).animate(
            CurvedAnimation(
              parent: _ctrl,
              curve: Interval(
                delay,
                (delay + 0.35).clamp(0.0, 1.0),
                curve: Curves.easeOut,
              ),
            ),
          );
          return FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.07),
                end: Offset.zero,
              ).animate(anim),
              child: _RowWidget(row: rows[rowIdx]),
            ),
          );
        },
      ),
    );
  }
}

class _StaticGrid extends StatefulWidget {
  final List<ApiProduct> apiProducts;
  final ScrollController scrollController;
  const _StaticGrid({
    super.key,
    required this.apiProducts,
    required this.scrollController,
  });
  @override
  State<_StaticGrid> createState() => _StaticGridState();
}

class _StaticGridState extends State<_StaticGrid>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    )..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _ctrl,
    child: ListView.separated(
      controller: widget.scrollController,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: _toRows(widget.apiProducts).length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) =>
          _RowWidget(row: _toRows(widget.apiProducts)[i]),
    ),
  );
}

class _RowWidget extends StatelessWidget {
  final List<ApiProduct> row;
  const _RowWidget({required this.row});
  @override
  Widget build(BuildContext context) {
    Merchant _merchantFor(ApiProduct ap) => ApiMerchant(
      id: ap.merchantId,
      storeName: ap.merchantName,
      minimumOrderValueIQD: ap.merchantMinimumOrderIQD > 0
          ? ap.merchantMinimumOrderIQD
          : 50000,
      verificationStatus: '',
      isPremier: false,
      isVerified: true,
    ).toMerchant();
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ItemCard(
              product: row[0].toProduct(),
              merchant: _merchantFor(row[0]),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: row.length > 1
                ? ItemCard(
                    product: row[1].toProduct(),
                    merchant: _merchantFor(row[1]),
                  )
                : const SizedBox(),
          ),
        ],
      ),
    );
  }
}

List<List<ApiProduct>> _toRows(List<ApiProduct> products) {
  final rows = <List<ApiProduct>>[];
  for (int i = 0; i < products.length; i += 2) {
    rows.add([products[i], if (i + 1 < products.length) products[i + 1]]);
  }
  return rows;
}

// ─── Strip item ───────────────────────────────────────────────────────────────

class _CatStripItem extends StatelessWidget {
  final Category cat;
  final bool isActive;
  final VoidCallback onTap;
  const _CatStripItem({
    required this.cat,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    child: SizedBox(
      width: 64,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: isActive ? cat.fg.withValues(alpha: 0.1) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isActive ? cat.fg : Colors.transparent,
                width: 2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isActive ? 0.1 : 0.05),
                  blurRadius: isActive ? 10 : 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Center(
              child: CatIcon(catId: cat.id, size: 36, fg: cat.fg),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            cat.name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.cairo(
              fontSize: 9.5,
              fontWeight: isActive ? FontWeight.w800 : FontWeight.w600,
              color: isActive ? cat.fg : AppTheme.ink3,
            ),
          ),
        ],
      ),
    ),
  );
}

class _FilterChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _FilterChip({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: AppTheme.surface,
      border: Border.all(color: AppTheme.line),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: AppTheme.ink2),
        const SizedBox(width: 4),
        Text(
          label,
          style: AppTheme.cairo(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.ink2,
          ),
        ),
      ],
    ),
  );
}
