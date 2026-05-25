import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';
import '../core/network/api_client.dart';
import '../core/constants/api_endpoints.dart';
import '../data/api_models.dart';

class IraqDistrict {
  final int id;
  final String district;
  const IraqDistrict({required this.id, required this.district});
}

class IraqCityLocations {
  final String city;
  final List<IraqDistrict> districts;
  const IraqCityLocations({required this.city, required this.districts});
}

// ── Auth ──────────────────────────────────────────────────────────────────────

class AuthState {
  final ApiUser? user;
  final bool loading;
  final String? error;
  final bool requiresOnboarding;

  const AuthState({
    this.user,
    this.loading = false,
    this.error,
    this.requiresOnboarding = false,
  });
  AuthState copyWith({
    ApiUser? user,
    bool? loading,
    String? error,
    bool? requiresOnboarding,
  }) => AuthState(
    user: user ?? this.user,
    loading: loading ?? this.loading,
    error: error,
    requiresOnboarding: requiresOnboarding ?? this.requiresOnboarding,
  );
  AuthState cleared() =>
      const AuthState(loading: false, error: null, requiresOnboarding: false);
}

class AuthNotifier extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState();

  Future<String?> sendOtp(String phone) async {
    state = state.copyWith(loading: true, error: null);
    try {
      // Ensure account switching starts from a clean auth state.
      await deleteToken();
      final res = await apiPost(
        ApiEndpoints.sendOtp,
        body: {'phoneNumber': phone},
      );
      state = state.copyWith(loading: false);
      return res['devCode']?.toString();
    } on DioException catch (e) {
      final msg = _dioMessage(e, 'فشل إرسال الرمز');
      state = state.copyWith(loading: false, error: msg);
      return null;
    }
  }

  Future<bool> verifyOtp(
    String phone,
    String code, {
    String? fullName,
    String? storeName,
  }) async {
    state = state.copyWith(loading: true, error: null);
    try {
      await deleteToken();
      final res = await apiPost(
        ApiEndpoints.verifyOtp,
        body: {
          'phoneNumber': phone,
          'code': code,
          if (fullName != null) 'fullName': fullName,
          if (storeName != null) 'storeName': storeName,
        },
      );
      final payload = (res['data'] is Map<String, dynamic>)
          ? (res['data'] as Map<String, dynamic>)
          : res;
      final role = payload['role']?.toString();
      if (role != null && role != 'Retailer') {
        state = state.copyWith(
          loading: false,
          error: 'هذا التطبيق مخصص لحسابات البقالين فقط',
        );
        await deleteToken();
        return false;
      }

      final token = payload['token']?.toString() ?? res['token']?.toString();
      final isNewUser =
          res['isNewUser'] == true || payload['isNewUser'] == true;
      if (token == null || token.isEmpty) {
        state = state.copyWith(
          loading: false,
          error: 'استجابة غير صالحة من الخادم',
        );
        return false;
      }
      await saveToken(token);

      Map<String, dynamic>? userJson = res['user'] as Map<String, dynamic>?;
      userJson ??= payload['user'] as Map<String, dynamic>?;
      if (userJson == null) {
        final me = await apiGet(ApiEndpoints.retailerMe);
        userJson = (me['data'] as Map<String, dynamic>?) ?? me;
      }

      if (userJson != null) {
        state = state.copyWith(
          loading: false,
          user: ApiUser.fromJson(userJson),
          requiresOnboarding: isNewUser,
        );
      } else {
        state = state.copyWith(loading: false, requiresOnboarding: isNewUser);
      }
      return true;
    } on DioException catch (e) {
      final msg = _dioMessage(e, 'رمز التحقق غير صحيح');
      state = state.copyWith(loading: false, error: msg);
      return false;
    }
  }

  Future<void> logout() async {
    await deleteToken();
    state = const AuthState();
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

// ── Retailer profile ──────────────────────────────────────────────────────────

final retailerMeProvider = FutureProvider<ApiUser>((ref) async {
  final json = await apiGet(ApiEndpoints.retailerMe);
  final data = json['data'] as Map<String, dynamic>? ?? json;
  return ApiUser.fromJson(data);
});

final retailerStatsProvider = FutureProvider<ApiRetailerStats>((ref) async {
  final json = await apiGet(ApiEndpoints.retailerStats);
  final data = json['data'] as Map<String, dynamic>? ?? json;
  return ApiRetailerStats.fromJson(data);
});

final activeOrderProvider = FutureProvider<ApiActiveOrder?>((ref) async {
  try {
    final json = await apiGet(ApiEndpoints.retailerActiveOrder);
    final data = json['data'];
    if (data == null) return null;
    return ApiActiveOrder.fromJson(data as Map<String, dynamic>);
  } catch (_) {
    return null;
  }
});

// ── Home feed ─────────────────────────────────────────────────────────────────

final homeFeedProvider = FutureProvider<ApiHomeFeed>((ref) async {
  final json = await apiGet(ApiEndpoints.home);
  final data = json['data'] as Map<String, dynamic>? ?? json;
  return ApiHomeFeed.fromJson(data);
});

// ── Products ──────────────────────────────────────────────────────────────────

// Products by category name — use String key to avoid Map identity equality bug
final productsByCatProvider = FutureProvider.family<List<ApiProduct>, String>((
  ref,
  category,
) async {
  final json = await apiGet(
    ApiEndpoints.products,
    params: category.isEmpty ? null : {'category': category},
  );
  final data = json['data'];
  if (data is! List) return [];
  return data
      .whereType<Map<String, dynamic>>()
      .map(ApiProduct.fromJson)
      .toList();
});

// Generic products with arbitrary params (search etc.) — keep for search
final productsProvider =
    FutureProvider.family<List<ApiProduct>, Map<String, dynamic>>((
      ref,
      params,
    ) async {
      final json = await apiGet(
        ApiEndpoints.products,
        params: params.isEmpty ? null : params,
      );
      final data = json['data'];
      if (data is! List) return [];
      return data
          .whereType<Map<String, dynamic>>()
          .map(ApiProduct.fromJson)
          .toList();
    });

final productDetailProvider = FutureProvider.family<ApiProduct, String>((
  ref,
  id,
) async {
  final json = await apiGet(ApiEndpoints.product(id));
  final data = json['data'] as Map<String, dynamic>? ?? json;
  return ApiProduct.fromJson(data);
});

final categoriesProvider = FutureProvider<List<ApiCategory>>((ref) async {
  final json = await apiGet(ApiEndpoints.categories);
  final data = json['data'];
  if (data is! List) return [];
  return data
      .whereType<Map<String, dynamic>>()
      .map(ApiCategory.fromJson)
      .toList();
});

// ── Merchants ─────────────────────────────────────────────────────────────────

final merchantsProvider = FutureProvider<List<ApiMerchant>>((ref) async {
  final json = await apiGet(ApiEndpoints.merchants);
  final data = json['data'];
  if (data is! List) return [];
  return data
      .whereType<Map<String, dynamic>>()
      .map(ApiMerchant.fromJson)
      .toList();
});

final iraqLocationsProvider = FutureProvider<List<IraqCityLocations>>((
  ref,
) async {
  try {
    final json = await apiGet(ApiEndpoints.iraqLocations);
    final data = json['data'];
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map((c) {
          final districtsRaw = c['districts'];
          final districts = districtsRaw is List
              ? districtsRaw
                    .whereType<Map<String, dynamic>>()
                    .map(
                      (d) => IraqDistrict(
                        id: (d['id'] as num?)?.toInt() ?? 0,
                        district: (d['district'] ?? '').toString(),
                      ),
                    )
                    .where((d) => d.id > 0)
                    .toList()
              : <IraqDistrict>[];
          return IraqCityLocations(
            city: (c['city'] ?? '').toString(),
            districts: districts,
          );
        })
        .where((c) => c.city.trim().isNotEmpty)
        .toList();
  } catch (_) {
    return const [];
  }
});

final merchantDetailProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, id) async {
      final json = await apiGet(ApiEndpoints.merchant(id));
      final data = json['data'] as Map<String, dynamic>? ?? json;
      return data;
    });

final merchantProductsProvider =
    FutureProvider.family<List<ApiProduct>, String>((ref, merchantId) async {
      final json = await apiGet(ApiEndpoints.merchantProducts(merchantId));
      final data = (json['data'] is List)
          ? json['data']
          : (json is List ? json : null);
      if (data is! List) return [];
      return data
          .whereType<Map<String, dynamic>>()
          .map(ApiProduct.fromJson)
          .toList();
    });

// ── Orders ────────────────────────────────────────────────────────────────────

final ordersProvider = FutureProvider<List<ApiOrder>>((ref) async {
  final json = await apiGet(ApiEndpoints.myOrders);
  final data = json['data'];
  if (data is! List) return [];
  return data.whereType<Map<String, dynamic>>().map(ApiOrder.fromJson).toList();
});

final orderDetailApiProvider = FutureProvider.family<ApiOrder, String>((
  ref,
  id,
) async {
  final json = await apiGet(ApiEndpoints.orderDetail(id));
  final data = json['data'] as Map<String, dynamic>? ?? json;
  return ApiOrder.fromJson(data);
});

// ── Search ────────────────────────────────────────────────────────────────────

final searchQueryProvider = StateProvider<String>((ref) => '');

final searchResultsProvider = FutureProvider<List<ApiProduct>>((ref) async {
  final q = ref.watch(searchQueryProvider);
  if (q.trim().isEmpty) return [];
  final json = await apiGet(ApiEndpoints.products, params: {'search': q});
  final data = json['data'];
  if (data is! List) return [];
  return data
      .whereType<Map<String, dynamic>>()
      .map(ApiProduct.fromJson)
      .toList();
});

final searchTrendingProvider = FutureProvider<List<String>>((ref) async {
  try {
    final json = await apiGet(ApiEndpoints.searchTrending);
    final data = json['data'];
    if (data is! List) return const [];
    return data
        .whereType<dynamic>()
        .map((e) => e.toString().trim())
        .where((s) => s.isNotEmpty)
        .toList();
  } catch (_) {
    return const [];
  }
});

// ── Order submission ──────────────────────────────────────────────────────────

class OrderSubmitNotifier extends AsyncNotifier<Map<String, dynamic>?> {
  @override
  Future<Map<String, dynamic>?> build() async => null;

  Future<Map<String, dynamic>?> submit({
    required String merchantId,
    required List<Map<String, dynamic>> items,
    required String paymentMethod,
    String? idempotencyKey,
    String? deliveryAddress,
    String? notes,
  }) async {
    state = const AsyncLoading();
    try {
      final res = await apiPost(
        ApiEndpoints.orders,
        headers: (idempotencyKey != null && idempotencyKey.trim().isNotEmpty)
            ? {'X-Idempotency-Key': idempotencyKey.trim()}
            : null,
        body: {
          'merchantId': merchantId,
          'items': items,
          'paymentMethod': paymentMethod,
          if (deliveryAddress != null) 'deliveryAddress': deliveryAddress,
          if (notes != null && notes.isNotEmpty) 'notes': notes,
        },
      );
      state = AsyncData(res);
      return res;
    } on DioException catch (e) {
      final msg = _dioMessage(e, 'فشل إرسال الطلب');
      state = AsyncError(msg, StackTrace.current);
      return {'success': false, 'message': msg};
    }
  }
}

final orderSubmitProvider =
    AsyncNotifierProvider<OrderSubmitNotifier, Map<String, dynamic>?>(
      OrderSubmitNotifier.new,
    );

// ── Notification count ────────────────────────────────────────────────────────

final notificationCountProvider = FutureProvider<int>((ref) async {
  try {
    final json = await apiGet(ApiEndpoints.notificationsCount);
    return (json['count'] ?? json['data'] ?? 0) as int;
  } catch (_) {
    return 0;
  }
});

// ── Notifications list ────────────────────────────────────────────────────────

final notificationsProvider = FutureProvider<List<Map<String, dynamic>>>((
  ref,
) async {
  try {
    final json = await apiGet(ApiEndpoints.notifications);
    final data = json['data'] ?? json['items'] ?? json;
    if (data is List) return data.whereType<Map<String, dynamic>>().toList();
    return [];
  } catch (_) {
    return [];
  }
});

// ── Active promotions (flash deals) ──────────────────────────────────────────

final activePromotionsProvider = FutureProvider<List<ApiProduct>>((ref) async {
  try {
    final json = await apiGet(ApiEndpoints.activePromotions);
    final data = json['data'];
    if (data is! List) return [];
    // Promotions may embed a product or be a product list directly
    return data.whereType<Map<String, dynamic>>().map((j) {
      final product = j['product'] as Map<String, dynamic>? ?? j;
      return ApiProduct.fromJson(product);
    }).toList();
  } catch (_) {
    return [];
  }
});

// ── Active orders (all, auto-refreshing) ─────────────────────────────────────

final activeOrdersProvider = FutureProvider<List<ApiActiveOrder>>((ref) async {
  try {
    final json = await apiGet(
      ApiEndpoints.myOrders,
      params: {'pageSize': '50'},
    );
    final data = json['data'];
    if (data is! List) return [];
    const activeStatuses = {
      'Pending',
      'Accepted',
      'Preparing',
      'OutForDelivery',
    };
    return data
        .whereType<Map<String, dynamic>>()
        .where((j) => activeStatuses.contains((j['status'] ?? '').toString()))
        .map(ApiActiveOrder.fromJson)
        .toList();
  } catch (_) {
    return [];
  }
});

final addressesProvider = FutureProvider<List<ApiAddress>>((ref) async {
  try {
    final json = await apiGet(ApiEndpoints.retailerAddresses);
    final data = json['data'];
    if (data is! List) return [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(ApiAddress.fromJson)
        .toList();
  } catch (_) {
    return [];
  }
});

final supportTicketsProvider = FutureProvider<List<ApiSupportTicket>>((
  ref,
) async {
  try {
    final json = await apiGet(ApiEndpoints.supportTickets);
    final data = json['data'];
    if (data is! List) return [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(ApiSupportTicket.fromJson)
        .toList();
  } catch (_) {
    return [];
  }
});

final supportTicketMessagesProvider =
    FutureProvider.family<List<ApiSupportMessage>, String>((
      ref,
      ticketId,
    ) async {
      try {
        final json = await apiGet(ApiEndpoints.supportTicket(ticketId));
        final data = (json['data'] as Map<String, dynamic>?)?['messages'];
        if (data is! List) return [];
        return data
            .whereType<Map<String, dynamic>>()
            .map(ApiSupportMessage.fromJson)
            .toList();
      } catch (_) {
        return [];
      }
    });

// ── Helpers ───────────────────────────────────────────────────────────────────

String _dioMessage(DioException e, String fallback) {
  try {
    final data = e.response?.data;
    if (data is Map) {
      return data['message']?.toString() ??
          data['error']?.toString() ??
          fallback;
    }
  } catch (_) {}
  return fallback;
}
