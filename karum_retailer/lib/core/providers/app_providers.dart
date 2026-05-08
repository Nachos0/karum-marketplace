import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/product_model.dart';
import '../models/local_cart_item.dart';
import '../models/merchant_model.dart';
import '../services/api_service.dart';

// ── Tab navigation ─────────────────────────────────────────────────────────
final tabIndexProvider = StateProvider<int>((ref) => 0);

// ── Language ───────────────────────────────────────────────────────────────
class LanguageNotifier extends StateNotifier<String> {
  LanguageNotifier() : super('en') {
    _load();
  }
  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getString('app_lang') ?? 'en';
  }
  Future<void> setLang(String lang) async {
    state = lang;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_lang', lang);
  }
}

final languageProvider = StateNotifierProvider<LanguageNotifier, String>((ref) => LanguageNotifier());

// ── Auth ───────────────────────────────────────────────────────────────────
class AuthNotifier extends StateNotifier<Map<String, dynamic>?> {
  AuthNotifier() : super(null) {
    _load();
  }
  Future<void> _load() async {
    await ApiService.init();
    if (ApiService.isLoggedIn) {
      final prefs = await SharedPreferences.getInstance();
      final id = prefs.getString('user_id');
      final name = prefs.getString('user_name');
      final phone = prefs.getString('user_phone');
      if (id != null) {
        state = {'id': id, 'fullName': name ?? '', 'phoneNumber': phone ?? ''};
      }
    }
  }

  Future<void> loginWithOtp({
    required String phone,
    required String code,
    String? fullName,
    String? storeName,
  }) async {
    final res = await ApiService.verifyOtp(phone: phone, code: code, fullName: fullName, storeName: storeName);
    await ApiService.setToken(res['token']);
    final user = res['user'] as Map<String, dynamic>;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_id', user['id']?.toString() ?? '');
    await prefs.setString('user_name', user['fullName'] ?? '');
    await prefs.setString('user_phone', user['phoneNumber'] ?? phone);
    state = user;
  }

  Future<void> logout() async {
    await ApiService.clearToken();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
    await prefs.remove('user_name');
    await prefs.remove('user_phone');
    state = null;
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, Map<String, dynamic>?>((ref) => AuthNotifier());

// ── Cart ───────────────────────────────────────────────────────────────────
class CartNotifier extends StateNotifier<Map<String, LocalCartItem>> {
  CartNotifier() : super({});

  void add(ProductModel product, {int delta = 1}) {
    final existing = state[product.id];
    final newQty = (existing?.quantity ?? 0) + delta;
    if (newQty <= 0) {
      final next = Map<String, LocalCartItem>.from(state);
      next.remove(product.id);
      state = next;
    } else {
      state = {
        ...state,
        product.id: LocalCartItem(product: product, quantity: newQty),
      };
    }
  }

  void remove(String productId) {
    final next = Map<String, LocalCartItem>.from(state);
    next.remove(productId);
    state = next;
  }

  void clearMerchant(String merchantId) {
    state = Map.from(state)
      ..removeWhere((_, v) => v.product.merchantId == merchantId);
  }

  void clearAll() => state = {};

  int qty(String productId) => state[productId]?.quantity ?? 0;

  int get totalCount => state.values.fold(0, (s, i) => s + i.quantity);

  List<CartGroup> get groups {
    final Map<String, List<LocalCartItem>> byMerchant = {};
    for (final item in state.values) {
      byMerchant.putIfAbsent(item.product.merchantId, () => []).add(item);
    }
    return byMerchant.entries.map((e) {
      final first = e.value.first;
      return CartGroup(
        merchantId: e.key,
        merchantName: first.product.merchantName ?? 'Merchant',
        merchantLogoUrl: first.product.merchantLogoUrl,
        merchantColor: first.product.merchantColor,
        items: e.value,
        minimumOrderIQD: 50000,
      );
    }).toList();
  }
}

final cartProvider = StateNotifierProvider<CartNotifier, Map<String, LocalCartItem>>((ref) => CartNotifier());

// ── Merchants ──────────────────────────────────────────────────────────────
final merchantsProvider = FutureProvider<List<MerchantModel>>((ref) async {
  final list = await ApiService.getMerchants();
  return list.map((j) => MerchantModel.fromJson(j)).toList();
});

// ── Products ───────────────────────────────────────────────────────────────
// Key is "category|merchantId|search" — string equality is safe for FutureProvider.family
final productsProvider = FutureProvider.family<List<ProductModel>, String>((ref, key) async {
  final parts = key.split('|');
  final category  = parts.length > 0 && parts[0].isNotEmpty ? parts[0] : null;
  final merchantId = parts.length > 1 && parts[1].isNotEmpty ? parts[1] : null;
  final search    = parts.length > 2 && parts[2].isNotEmpty ? parts[2] : null;
  final data = await ApiService.getProducts(
    category: category,
    merchantId: merchantId,
    search: search,
  );
  final items = data['data'] as List? ?? [];
  return items.map((j) => ProductModel.fromJson(j)).toList();
});

// ── Categories ─────────────────────────────────────────────────────────────
final categoriesProvider = FutureProvider<List<String>>((ref) => ApiService.getCategories());

// ── Exchange rate ──────────────────────────────────────────────────────────
final exchangeRateProvider = FutureProvider<double>((ref) => ApiService.getExchangeRate());

// ── Promotions ─────────────────────────────────────────────────────────────
final promotionsProvider = FutureProvider<List<dynamic>>((ref) => ApiService.getActivePromotions());

// ── Reorder suggestions ────────────────────────────────────────────────────
final reorderSuggestionsProvider = FutureProvider<List<dynamic>>((ref) => ApiService.getReorderSuggestions());

// ── Retailer profile ───────────────────────────────────────────────────────
final retailerProfileProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return ApiService.getRetailerProfile();
});

// ── Points ─────────────────────────────────────────────────────────────────
final pointsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return ApiService.getPoints();
});

// ── Order stats ─────────────────────────────────────────────────────────────
final orderStatsProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  return ApiService.getOrderStats();
});

// ── Active order ────────────────────────────────────────────────────────────
final activeOrderProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  return ApiService.getActiveOrder();
});

// ── New products ─────────────────────────────────────────────────────────────
final newProductsProvider = FutureProvider<List<ProductModel>>((ref) async {
  final list = await ApiService.getNewProducts();
  return list.map((j) => ProductModel.fromJson(j as Map<String, dynamic>)).toList();
});

// ── Special products (best sellers / featured) ───────────────────────────────
final specialProductsProvider = FutureProvider<List<ProductModel>>((ref) async {
  final list = await ApiService.getSpecialProducts();
  return list.map((j) => ProductModel.fromJson(j as Map<String, dynamic>)).toList();
});
