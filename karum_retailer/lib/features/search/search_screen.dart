import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../theme/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/services/api_service.dart';
import '../../core/models/product_model.dart';
import '../../core/models/merchant_model.dart';
import '../../core/widgets/karum_widgets.dart';
import '../../constants/app_strings.dart';
import '../merchant/merchant_screen.dart';
import '../product/product_screen.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  bool _loading = false;
  String _query = '';
  List<ProductModel> _products = [];
  List<MerchantModel> _merchants = [];
  List<String> _recent = [];

  static const _popularCategories = [
    ('🥤', 'Beverages'),
    ('🍬', 'Snacks'),
    ('🧴', 'Household'),
    ('🧹', 'Cleaning'),
    ('🥫', 'Canned'),
    ('🧊', 'Frozen'),
    ('🥛', 'Dairy'),
    ('🫙', 'Grains'),
  ];

  Future<void> _search(String q) async {
    if (q.trim().isEmpty) {
      setState(() { _query = ''; _products = []; _merchants = []; });
      return;
    }
    setState(() { _query = q; _loading = true; });
    try {
      final res = await ApiService.search(q);
      final prods = (res['products'] as List? ?? []).map((j) => ProductModel.fromJson(j)).toList();
      final mercs = (res['merchants'] as List? ?? []).map((j) => MerchantModel.fromJson(j)).toList();
      if (!_recent.contains(q)) {
        _recent = [q, ..._recent].take(5).toList();
      }
      setState(() { _products = prods; _merchants = mercs; _loading = false; });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final s = (String k) => AppStrings.t(lang, k);

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildSearchBar(s),
            Expanded(
              child: _query.isEmpty ? _buildDiscover(s, lang) : _buildResults(lang),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(String Function(String) s) {
    return Container(
      color: AppColors.bg,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: TextField(
                controller: _ctrl,
                focusNode: _focus,
                onSubmitted: _search,
                onChanged: (v) {
                  if (v.isEmpty) setState(() { _query = ''; _products = []; _merchants = []; });
                },
                decoration: InputDecoration(
                  hintText: s('search_hint'),
                  hintStyle: const TextStyle(color: AppColors.textTer, fontSize: 14),
                  prefixIcon: const Icon(Icons.search, color: AppColors.textSec, size: 20),
                  suffixIcon: _ctrl.text.isNotEmpty
                      ? GestureDetector(
                          onTap: () { _ctrl.clear(); setState(() { _query = ''; _products = []; _merchants = []; }); },
                          child: const Icon(Icons.close, color: AppColors.textSec, size: 18),
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiscover(String Function(String) s, String lang) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_recent.isNotEmpty) ...[
            _SectionLabel(text: s('recent_searches')),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _recent.map((r) => GestureDetector(
                onTap: () { _ctrl.text = r; _search(r); },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.history, size: 14, color: AppColors.textSec),
                      const SizedBox(width: 6),
                      Text(r, style: const TextStyle(fontSize: 13, color: AppColors.text)),
                    ],
                  ),
                ),
              )).toList(),
            ),
            const SizedBox(height: 20),
          ],
          _SectionLabel(text: s('categories')),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.85,
            ),
            itemCount: _popularCategories.length,
            itemBuilder: (ctx, i) {
              final cat = _popularCategories[i];
              return GestureDetector(
                onTap: () { _ctrl.text = cat.$2; _search(cat.$2); },
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(cat.$1, style: const TextStyle(fontSize: 28)),
                      const SizedBox(height: 4),
                      Text(
                        cat.$2,
                        style: const TextStyle(fontSize: 11, color: AppColors.textSec, fontWeight: FontWeight.w500),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildResults(String lang) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (_products.isEmpty && _merchants.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🔍', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            Text('No results for "$_query"', style: const TextStyle(color: AppColors.textSec, fontSize: 15)),
          ],
        ),
      );
    }
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_merchants.isNotEmpty) ...[
            _SectionLabel(text: 'Merchants (${_merchants.length})'),
            ..._merchants.map((m) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MerchantCardWidget(
                merchant: m,
                lang: lang,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MerchantScreen(merchant: m))),
              ),
            )),
          ],
          if (_products.isNotEmpty) ...[
            _SectionLabel(text: 'Products (${_products.length})'),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.72,
              ),
              itemCount: _products.length,
              itemBuilder: (ctx, i) => ProductCard(
                product: _products[i],
                lang: lang,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ProductScreen(product: _products[i]))),
              ),
            ),
          ],
          const SizedBox(height: 100),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel({required this.text});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 12),
      child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.text)),
    );
  }
}
