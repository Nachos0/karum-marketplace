import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../data/repository.dart';
import '../providers/api_providers.dart';
import '../theme.dart';
import '../widgets/item_card.dart';
import '../widgets/merchant_card.dart';
import '../widgets/category_tile.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  String _query = '';
  final _controller = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focus.requestFocus());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onSearch(String q) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      ref.read(searchQueryProvider.notifier).state = q;
      setState(() => _query = q);
    });
  }

  @override
  Widget build(BuildContext context) {
    final apiResults = ref.watch(searchResultsProvider).valueOrNull;
    final matches = _query.trim().isEmpty
        ? <dynamic>[]
        : (apiResults?.map((p) => p.toProduct()).toList() ??
            PRODUCTS.where((p) => p.name.contains(_query.trim()) || p.brand.contains(_query.trim())).take(12).toList());
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [
            // Search bar header
            Container(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              color: AppTheme.bg,
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        border: Border.all(color: AppTheme.line),
                        borderRadius: BorderRadius.circular(36 / 2.7),
                      ),
                      child: const Icon(Icons.arrow_forward, size: 16, color: AppTheme.ink),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        border: Border.all(color: AppTheme.line),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const SizedBox(width: 12),
                          const Icon(Icons.search, size: 16, color: AppTheme.ink3),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: _controller,
                              focusNode: _focus,
                              style: AppTheme.cairo(fontSize: 13, color: AppTheme.ink),
                              decoration: InputDecoration(
                                border: InputBorder.none,
                                hintText: 'ابحث عن منتج، علامة، موزّع…',
                                hintStyle: AppTheme.cairo(fontSize: 13, color: AppTheme.ink3),
                                contentPadding: EdgeInsets.zero,
                              ),
                              onChanged: _onSearch,
                            ),
                          ),
                          const Icon(Icons.mic_outlined, size: 15, color: AppTheme.ink3),
                          const SizedBox(width: 12),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                child: _query.isEmpty ? _buildEmpty(context) : _buildResults(matches),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Recent searches
        if (RECENT_SEARCHES.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('عمليات بحث سابقة', style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w800)),
              Text('مسح الكل', style: AppTheme.cairo(fontSize: 11, color: AppTheme.ink3, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surface,
              border: Border.all(color: AppTheme.line),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: RECENT_SEARCHES.asMap().entries.map((entry) {
                return GestureDetector(
                  onTap: () {
                    _controller.text = entry.value;
                    setState(() => _query = entry.value);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      border: entry.key > 0
                          ? const Border(top: BorderSide(color: AppTheme.line2))
                          : null,
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.history, size: 15, color: AppTheme.ink3),
                        const SizedBox(width: 10),
                        Expanded(child: Text(entry.value, style: AppTheme.cairo(fontSize: 12.5))),
                        const Icon(Icons.arrow_back_ios, size: 14, color: AppTheme.ink4),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Trending
        Row(
          children: [
            Container(
              width: 22, height: 22,
              decoration: BoxDecoration(color: AppTheme.brandTint, borderRadius: BorderRadius.circular(6)),
              child: const Icon(Icons.local_fire_department, size: 12, color: AppTheme.brand),
            ),
            const SizedBox(width: 6),
            Text('الأكثر بحثاً اليوم', style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w800)),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6, runSpacing: 6,
          children: TRENDING.asMap().entries.map((entry) {
            return GestureDetector(
              onTap: () {
                _controller.text = entry.value;
                setState(() => _query = entry.value);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  border: Border.all(color: AppTheme.line),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 16, height: 16,
                      decoration: BoxDecoration(color: AppTheme.brandTint, shape: BoxShape.circle),
                      child: Center(
                        child: Text(
                          arnFormat(entry.key + 1),
                          style: AppTheme.mono(fontSize: 9, fontWeight: FontWeight.w800, color: AppTheme.brand),
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(entry.value, style: AppTheme.cairo(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppTheme.ink2)),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 16),

        // Category grid
        Text('تصفح حسب الفئة', style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 4,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          childAspectRatio: 0.85,
          children: CATS.take(8).map((c) => CategoryTile(cat: c)).toList(),
        ),
        const SizedBox(height: 16),

        // Top merchants
        Text('الموزّعون', style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        ...MERCHANTS.take(3).map((m) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: MerchantCard(merchant: m, compact: true),
        )),
      ],
    );
  }

  Widget _buildResults(List matches) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            RichText(
              text: TextSpan(
                style: AppTheme.cairo(fontSize: 11, color: AppTheme.ink3),
                children: [
                  TextSpan(text: arnFormat(matches.length)),
                  const TextSpan(text: ' نتيجة لـ "'),
                  TextSpan(text: _query, style: AppTheme.cairo(fontSize: 11, color: AppTheme.ink, fontWeight: FontWeight.bold)),
                  const TextSpan(text: '"'),
                ],
              ),
            ),
            Row(
              children: [
                const Icon(Icons.filter_list, size: 12, color: AppTheme.ink2),
                const SizedBox(width: 4),
                Text('تصفية', style: AppTheme.cairo(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.ink2)),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (matches.isNotEmpty)
          ...matches.map((p) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ItemCard(product: p, variant: ItemCardVariant.list, merchantTag: true),
          ))
        else
          Container(
            padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              border: Border.all(color: AppTheme.line, style: BorderStyle.none),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              children: [
                const Text('🔍', style: TextStyle(fontSize: 32)),
                const SizedBox(height: 8),
                Text('لم نجد نتائج', style: AppTheme.cairo(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.ink2)),
                const SizedBox(height: 4),
                Text('جرّب كلمات بحث أخرى أو تصفّح الفئات', style: AppTheme.cairo(fontSize: 11, color: AppTheme.ink3)),
              ],
            ),
          ),
      ],
    );
  }
}
