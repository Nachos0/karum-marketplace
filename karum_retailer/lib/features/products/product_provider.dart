import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'product_model.dart';
import '../../core/services/api_service.dart';

final productsProvider = FutureProvider<List<Product>>((ref) async {
  try {
    final res = await ApiService.get('/products');
    final data = res['data'];
    if (data is List) return data.map((j) => Product.fromJson(j as Map<String, dynamic>)).toList();
    return <Product>[];
  } catch (_) {
    return <Product>[];
  }
});

// Promotions (flash deals) from /api/promotions/active
final activePromotionsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  try {
    final res = await ApiService.get('/promotions/active');
    final data = res['data'];
    if (data is List) return data.cast<Map<String, dynamic>>();
    return [];
  } catch (_) {
    return [];
  }
});

// Reorder suggestions
final reorderSuggestionsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  try {
    final res = await ApiService.get('/retailers/me/reorder-suggestions');
    final data = res['data'];
    if (data is List) return data.cast<Map<String, dynamic>>();
    return [];
  } catch (_) {
    return [];
  }
});
