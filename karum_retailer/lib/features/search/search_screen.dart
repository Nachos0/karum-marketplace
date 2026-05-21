import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_typography.dart';
import '../../core/constants/arabic.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/utils/money_formatter.dart';
import '../../core/network/api_client.dart';
import '../../core/widgets/widgets.dart';
import '../../core/providers/app_providers.dart';
import '../home/home_providers.dart';

// ── Providers ──────────────────────────────────────────────────────────────────

final _queryProvider = StateProvider<String>((ref) => '');

final _recentSearchesProvider =
    StateNotifierProvider<_RecentNotifier, List<String>>(
  (_) => _RecentNotifier(),
);

class _RecentNotifier extends StateNotifier<List<String>> {
  _RecentNotifier() : super([]) {
    _load();
  }

  static const _key = 'karum_recent_searches';

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getStringList(_key) ?? [];
  }

  Future<void> add(String q) async {
    if (q.trim().isEmpty) return;
    final next = [q, ...state.where((s) => s != q)]
        .take(AppConstants.recentSearchMax)
        .toList();
    state = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, next);
  }

  Future<void> remove(String q) async {
    state = state.where((s) => s != q).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, state);
  }

  Future<void> clear() async {
    state = [];
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}

final _searchResultsProvider =
    FutureProvider.family<_SearchResults, String>((ref, query) async {
  if (query.trim().length < 2) return _SearchResults.empty();
  final raw = await apiGet(
    ApiEndpoints.search,
    params: {'q': query, 'pageSize': '20'},
  );
  final data = raw['data'];
  if (data == null) return _SearchResults.empty();

  final products = (data['products'] as List? ?? [])
      .map((e) => ProductItem.fromJson(e as Map<String, dynamic>))
      .toList();
  final merchants = (data['merchants'] as List? ?? [])
      .map((e) => MerchantItem.fromJson(e as Map<String, dynamic>))
      .toList();

  return _SearchResults(products: products, merchants: merchants);
});

class _SearchResults {
  final List<ProductItem> products;
  final List<MerchantItem> merchants;
  const _SearchResults({required this.products, required this.merchants});
  static _SearchResults empty() =>
      const _SearchResults(products: [], merchants: []);
  bool get isEmpty => products.isEmpty && merchants.isEmpty;
}

final _trendingProvider = FutureProvider<List<String>>((ref) async {
  try {
    final raw = await apiGet(ApiEndpoints.search,
        params: {'trending': 'true', 'pageSize': '8'});
    final list = raw['data'] as List? ?? [];
    return list.map((e) => e.toString()).toList();
  } catch (_) {
    return [];
  }
});

// ── Screen ─────────────────────────────────────────────────────────────────────

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() => _focused = _focus.hasFocus));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(
      Duration(milliseconds: AppConstants.searchDebounceMs),
      () => ref.read(_queryProvider.notifier).state = val.trim(),
    );
  }

  void _submit(String val) {
    final q = val.trim();
    if (q.isEmpty) return;
    ref.read(_queryProvider.notifier).state = q;
    ref.read(_recentSearchesProvider.notifier).add(q);
    _focus.unfocus();
    HapticFeedback.selectionClick();
  }

  void _selectQuery(String q) {
    _ctrl.text = q;
    _ctrl.selection = TextSelection.collapsed(offset: q.length);
    _submit(q);
  }

  void _clear() {
    _ctrl.clear();
    ref.read(_queryProvider.notifier).state = '';
    _focus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final query = ref.watch(_queryProvider);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenH, AppSpacing.md12,
                AppSpacing.screenH, AppSpacing.md10,
              ),
              child: _SearchBar(
                ctrl: _ctrl,
                focus: _focus,
                onChanged: _onChanged,
                onSubmit: _submit,
                onClear: _clear,
                focused: _focused,
                hasText: query.isNotEmpty,
              ),
            ),
            Expanded(
              child: query.isNotEmpty
                  ? _ResultsView(query: query)
                  : _IdleView(onSelect: _selectQuery),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Search bar ────────────────────────────────────────────────────────────────

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.ctrl,
    required this.focus,
    required this.onChanged,
    required this.onSubmit,
    required this.onClear,
    required this.focused,
    required this.hasText,
  });

  final TextEditingController ctrl;
  final FocusNode focus;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmit;
  final VoidCallback onClear;
  final bool focused;
  final bool hasText;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: Duration(milliseconds: AppConstants.pressMs * 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.input),
        border: Border.all(
          color: focused ? AppColors.brand : AppColors.line,
          width: focused ? 1.5 : 1,
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: AppSpacing.md12),
          Icon(Icons.search_rounded, size: 20,
            color: focused ? AppColors.brand : AppColors.ink4),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: TextField(
              controller: ctrl,
              focusNode: focus,
              onChanged: onChanged,
              onSubmitted: onSubmit,
              textInputAction: TextInputAction.search,
              style: GoogleFonts.cairo(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
              decoration: InputDecoration(
                hintText: Ar.searchHint,
                hintStyle: GoogleFonts.cairo(fontSize: 13, color: AppColors.ink4),
                border: InputBorder.none,
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 13),
              ),
            ),
          ),
          if (hasText)
            GestureDetector(
              onTap: onClear,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Container(
                  width: 18, height: 18,
                  decoration: const BoxDecoration(
                    color: AppColors.ink4,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, size: 11, color: Colors.white),
                ),
              ),
            )
          else
            const SizedBox(width: AppSpacing.md12),
        ],
      ),
    );
  }
}

// ── Idle view ─────────────────────────────────────────────────────────────────

class _IdleView extends ConsumerWidget {
  const _IdleView({required this.onSelect});
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(_recentSearchesProvider);
    final trendingAsync = ref.watch(_trendingProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenH),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (recent.isNotEmpty) ...[
            _SectionLabel(
              label: Ar.recentSearches,
              action: Ar.clearAll,
              onAction: () =>
                  ref.read(_recentSearchesProvider.notifier).clear(),
            ),
            const SizedBox(height: AppSpacing.md),
            ...recent.asMap().entries.map((e) => FadeInItem(
              index: e.key,
              child: _RecentRow(
                query: e.value,
                onTap: () => onSelect(e.value),
                onRemove: () =>
                    ref.read(_recentSearchesProvider.notifier).remove(e.value),
              ),
            )),
            const SizedBox(height: AppSpacing.sectionGap),
          ],

          trendingAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (err, st) => const SizedBox.shrink(),
            data: (trending) {
              if (trending.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionLabel(label: Ar.trendingToday),
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    children: trending.asMap().entries.map((e) => FadeInItem(
                      index: e.key,
                      child: _TrendingChip(
                        label: e.value,
                        onTap: () => onSelect(e.value),
                      ),
                    )).toList(),
                  ),
                  const SizedBox(height: AppSpacing.sectionGap),
                ],
              );
            },
          ),

          _SectionLabel(label: Ar.browseByCategory),
          const SizedBox(height: AppSpacing.md),
          _BrowseCategoryHint(onTap: () => ref.read(tabIndexProvider.notifier).state = 1),
          const SizedBox(height: 100),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label, this.action, this.onAction});
  final String label;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTypography.h3.copyWith(color: AppColors.ink2)),
        if (action != null && onAction != null)
          PressScale(
            onTap: onAction,
            child: Text(action!,
              style: AppTypography.metaSm.copyWith(color: AppColors.brand)),
          ),
      ],
    );
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({
    required this.query,
    required this.onTap,
    required this.onRemove,
  });
  final String query;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            const Icon(Icons.history_rounded, size: 16, color: AppColors.ink4),
            const SizedBox(width: AppSpacing.md10),
            Expanded(child: Text(query, style: AppTypography.bodyMd)),
            GestureDetector(
              onTap: onRemove,
              child: const Icon(Icons.close, size: 15, color: AppColors.ink4),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendingChip extends StatelessWidget {
  const _TrendingChip({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md12, vertical: 7),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.chip),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.trending_up_rounded,
              size: 13, color: AppColors.brand),
            const SizedBox(width: 5),
            Text(label, style: AppTypography.bodySm),
          ],
        ),
      ),
    );
  }
}

class _BrowseCategoryHint extends StatelessWidget {
  const _BrowseCategoryHint({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md12),
        decoration: BoxDecoration(
          color: AppColors.brandSoft,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.brandTint),
        ),
        child: Row(
          children: [
            Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: AppColors.brand,
                borderRadius: BorderRadius.circular(AppRadius.btn),
              ),
              child: const Icon(Icons.grid_view_rounded,
                size: 20, color: Colors.white),
            ),
            const SizedBox(width: AppSpacing.md12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(Ar.browseByCategory, style: AppTypography.h3),
                  const SizedBox(height: 2),
                  Text(Ar.categoriesTitle, style: AppTypography.meta),
                ],
              ),
            ),
            const Icon(Icons.chevron_left_rounded,
              size: 18, color: AppColors.ink4),
          ],
        ),
      ),
    );
  }
}

// ── Results view ──────────────────────────────────────────────────────────────

class _ResultsView extends ConsumerWidget {
  const _ResultsView({required this.query});
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (query.length < 2) {
      return Center(
        child: Text(Ar.searchHint, style: AppTypography.meta,
          textAlign: TextAlign.center),
      );
    }

    final async = ref.watch(_searchResultsProvider(query));
    return async.when(
      loading: () => ListView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenH),
        children: List.generate(5, (i) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.cardGap),
          child: ShimmerListItem(),
        )),
      ),
      error: (e, _) => AppErrorState(
        message: Ar.networkErrorSub,
        onRetry: () => ref.invalidate(_searchResultsProvider(query)),
      ),
      data: (results) => results.isEmpty
          ? AppEmptyState(
              emoji: '🔍',
              title: Ar.noResults,
              subtitle: Ar.noResultsSub,
            )
          : _ResultsList(results: results),
    );
  }
}

class _ResultsList extends StatelessWidget {
  const _ResultsList({required this.results});
  final _SearchResults results;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        if (results.merchants.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenH, 0, AppSpacing.screenH, AppSpacing.md),
              child: Text(Ar.distributors,
                style: AppTypography.h3.copyWith(color: AppColors.ink2)),
            ),
          ),
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (_, i) => Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenH, 0,
                  AppSpacing.screenH, AppSpacing.cardGap),
                child: FadeInItem(
                  index: i,
                  child: _MerchantRow(merchant: results.merchants[i]),
                ),
              ),
              childCount: results.merchants.length,
            ),
          ),
          const SliverToBoxAdapter(
            child: SizedBox(height: AppSpacing.sectionGap)),
        ],

        if (results.products.isNotEmpty) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenH, 0, AppSpacing.screenH, AppSpacing.md),
              child: Text(Ar.products,
                style: AppTypography.h3.copyWith(color: AppColors.ink2)),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenH),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate(
                (_, i) => FadeInItem(
                  index: results.merchants.length + i,
                  child: _ProductCard(product: results.products[i]),
                ),
                childCount: results.products.length,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: AppSpacing.cardGap,
                mainAxisSpacing: AppSpacing.cardGap,
                childAspectRatio: 0.72,
              ),
            ),
          ),
        ],

        const SliverToBoxAdapter(child: SizedBox(height: 120)),
      ],
    );
  }
}

class _MerchantRow extends StatelessWidget {
  const _MerchantRow({required this.merchant});
  final MerchantItem merchant;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          children: [
            MerchantLogo(
              logoUrl: merchant.logoUrl,
              name: merchant.name,
              size: 48, radius: 12,
            ),
            const SizedBox(width: AppSpacing.md12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(merchant.name, style: AppTypography.h2,
                          maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                      if (merchant.isVerified) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.brand,
                            borderRadius:
                                BorderRadius.circular(AppRadius.badge),
                          ),
                          child: Text('✓', style: GoogleFonts.cairo(
                            fontSize: 9, fontWeight: FontWeight.w800,
                            color: Colors.white,
                          )),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                        size: 12, color: AppColors.amber),
                      const SizedBox(width: 3),
                      Text(
                        MoneyFormatter.arn(
                          merchant.rating.toStringAsFixed(1)),
                        style: AppTypography.monoBadge,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      const Icon(Icons.access_time_rounded,
                        size: 12, color: AppColors.ink4),
                      const SizedBox(width: 3),
                      Text(
                        '${MoneyFormatter.arn(merchant.deliveryDays)}د',
                        style: AppTypography.metaSm,
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Text(
                        '${Ar.minOrderLabel}: '
                        '${MoneyFormatter.fmtIQDShort(merchant.minOrderIQD)}',
                        style: AppTypography.metaSm,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_left_rounded,
              size: 18, color: AppColors.ink4),
          ],
        ),
      ),
    );
  }
}

class _ProductCard extends ConsumerWidget {
  const _ProductCard({required this.product});
  final ProductItem product;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qty = ref.watch(
      cartProvider.select((m) => m[product.id]?.quantity ?? 0),
    );

    return PressScale(
      onTap: () => Navigator.of(context).pushNamed('/product', arguments: {'productId': product.id}),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.card)),
                  child: _Img(url: product.imageUrl, height: 110),
                ),
                if ((product.discountPct ?? 0) > 0)
                  Positioned(top: 7, right: 7,
                    child: ProductBadge.discount(percent: product.discountPct!))
                else if (product.isNew)
                  Positioned(top: 7, right: 7, child: ProductBadge.isNew()),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(product.nameAr, style: AppTypography.cardTitle,
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                    const Spacer(),
                    Row(
                      children: [
                        Expanded(
                          child: Text(MoneyFormatter.fmtIQDFull(product.price),
                            style: AppTypography.monoPrice),
                        ),
                        if (product.inStock && qty == 0)
                          PressScale(
                            onTap: () {},
                            child: Container(
                              width: 30, height: 30,
                              decoration: BoxDecoration(
                                color: AppColors.brand,
                                borderRadius:
                                    BorderRadius.circular(AppRadius.btn),
                              ),
                              child: const Icon(Icons.add,
                                size: 18, color: Colors.white),
                            ),
                          )
                        else if (product.inStock)
                          QtyStepper(
                            qty: qty,
                            onDecrement: () {},
                            onIncrement: () {},
                            size: QtyStepperSize.sm,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Img extends StatelessWidget {
  const _Img({this.url, required this.height});
  final String? url;
  final double height;

  @override
  Widget build(BuildContext context) {
    final u = url;
    if (u != null && u.isNotEmpty) {
      return Image.network(u,
        height: height, width: double.infinity, fit: BoxFit.cover,
        errorBuilder: (ctx, err, st) => _ph());
    }
    return _ph();
  }

  Widget _ph() => Container(
    height: height, width: double.infinity,
    color: AppColors.surface3,
    child: const Center(
      child: Text('📦', style: TextStyle(fontSize: 26))),
  );
}
