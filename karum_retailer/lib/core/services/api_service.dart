import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/runtime_config.dart';

class ApiService {
  static final String _baseUrl = RuntimeConfig.apiBaseUrl;
  static String? _token;

  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString('auth_token');
  }

  static Future<void> setToken(String token) async {
    _token = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
  }

  static Future<void> clearToken() async {
    _token = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  static bool get isLoggedIn => _token != null && _token!.isNotEmpty;

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  // ── Auth ───────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> sendOtp(String phone) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/auth/send-otp'),
      headers: _headers,
      body: jsonEncode({'phoneNumber': phone}),
    );
    return _parse(res);
  }

  static Future<Map<String, dynamic>> verifyOtp({
    required String phone,
    required String code,
    String? fullName,
    String? storeName,
    String? referralCode,
  }) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/auth/verify-otp'),
      headers: _headers,
      body: jsonEncode({
        'phoneNumber': phone,
        'code': code,
        if (fullName != null) 'fullName': fullName,
        if (storeName != null) 'storeName': storeName,
        if (referralCode != null) 'referralCode': referralCode,
      }),
    );
    return _parse(res);
  }

  // ── Merchants ──────────────────────────────────────────────────────────────
  static Future<List<dynamic>> getMerchants() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/merchants'),
      headers: _headers,
    );
    final data = _parse(res);
    return data['data'] ?? data;
  }

  static Future<Map<String, dynamic>> getMerchant(String id) async {
    final res = await http.get(
      Uri.parse('$_baseUrl/merchants/$id'),
      headers: _headers,
    );
    return _parse(res);
  }

  // ── Categories ─────────────────────────────────────────────────────────────
  static Future<List<String>> getCategories() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/products/categories'),
      headers: _headers,
    );
    final data = _parse(res);
    return (data['data'] as List? ?? []).map((e) => e.toString()).toList();
  }

  // ── Products ───────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getProducts({
    int page = 1,
    int pageSize = 20,
    String? category,
    String? merchantId,
    String? search,
  }) async {
    final params = {
      'page': page.toString(),
      'pageSize': pageSize.toString(),
      if (category != null) 'category': category,
      if (merchantId != null) 'merchantId': merchantId,
      if (search != null) 'search': search,
    };
    final uri = Uri.parse(
      '$_baseUrl/products',
    ).replace(queryParameters: params);
    final res = await http.get(uri, headers: _headers);
    return _parse(res);
  }

  static Future<Map<String, dynamic>> getProduct(String id) async {
    final res = await http.get(
      Uri.parse('$_baseUrl/products/$id'),
      headers: _headers,
    );
    return _parse(res);
  }

  static Future<List<dynamic>> getNewProducts() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/products/new'),
      headers: _headers,
    );
    final body = _parse(res);
    return body['data'] as List? ?? [];
  }

  static Future<List<dynamic>> getSpecialProducts() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/products/specials'),
      headers: _headers,
    );
    final body = _parse(res);
    return body['data'] as List? ?? [];
  }

  // ── Search ─────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> search(String q) async {
    final uri = Uri.parse(
      '$_baseUrl/search',
    ).replace(queryParameters: {'q': q});
    final res = await http.get(uri, headers: _headers);
    return _parse(res);
  }

  // ── Orders ─────────────────────────────────────────────────────────────────
  static Future<List<dynamic>> getMyOrders({String? status}) async {
    final params = {if (status != null) 'status': status};
    final uri = Uri.parse(
      '$_baseUrl/orders/me',
    ).replace(queryParameters: params);
    final res = await http.get(uri, headers: _headers);
    final data = _parse(res);
    return data['data'] ?? data;
  }

  static Future<Map<String, dynamic>> placeOrder(
    Map<String, dynamic> body,
  ) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/orders'),
      headers: _headers,
      body: jsonEncode(body),
    );
    return _parse(res);
  }

  // ── Settings ───────────────────────────────────────────────────────────────
  static Future<double> getExchangeRate() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/settings/exchange-rate'),
      headers: _headers,
    );
    final data = _parse(res);
    return (data['rate'] ?? 1310).toDouble();
  }

  // ── Notifications ──────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getNotifications({int page = 1}) async {
    final uri = Uri.parse(
      '$_baseUrl/notifications/me',
    ).replace(queryParameters: {'page': page.toString()});
    final res = await http.get(uri, headers: _headers);
    return _parse(res);
  }

  static Future<void> markAllNotificationsRead() async {
    await http.post(
      Uri.parse('$_baseUrl/notifications/me/read-all'),
      headers: _headers,
    );
  }

  // ── User profile ───────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getProfile() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/retailers/me'),
      headers: _headers,
    );
    final body = _parse(res);
    return body['data'] as Map<String, dynamic>? ?? body;
  }

  static Future<Map<String, dynamic>> getRetailerProfile() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/retailers/me'),
      headers: _headers,
    );
    final body = _parse(res);
    return body['data'] as Map<String, dynamic>? ?? body;
  }

  // ── Promotions ─────────────────────────────────────────────────────────────
  static Future<List<dynamic>> getActivePromotions() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/promotions/active'),
      headers: _headers,
    );
    final data = _parse(res);
    return data['data'] ?? data;
  }

  // ── Reorder suggestions ────────────────────────────────────────────────────
  static Future<List<dynamic>> getReorderSuggestions() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/retailers/me/reorder-suggestions'),
      headers: _headers,
    );
    final data = _parse(res);
    return data['data'] ?? data;
  }

  // ── Points ─────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getPoints() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/retailers/me/points'),
      headers: _headers,
    );
    final body = _parse(res);
    return body['data'] as Map<String, dynamic>? ?? body;
  }

  // ── Order stats ─────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getOrderStats() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/orders/me/stats'),
      headers: _headers,
    );
    final body = _parse(res);
    return body['data'] as Map<String, dynamic>? ?? body;
  }

  // ── Active order ────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>?> getActiveOrder() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/retailers/me/active-order'),
      headers: _headers,
    );
    final body = _parse(res);
    return body['data'] as Map<String, dynamic>?;
  }

  // ── Order detail ────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getOrder(String id) async {
    final res = await http.get(
      Uri.parse('$_baseUrl/orders/$id'),
      headers: _headers,
    );
    final body = _parse(res);
    return body['data'] as Map<String, dynamic>? ?? body;
  }

  // ── Wallet / Credit ────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getCredit() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/retailers/me/credit'),
      headers: _headers,
    );
    final body = _parse(res);
    return body['data'] as Map<String, dynamic>? ?? body;
  }

  static Future<Map<String, dynamic>> getWallet() async {
    final res = await http.get(
      Uri.parse('$_baseUrl/retailers/me/wallet'),
      headers: _headers,
    );
    final body = _parse(res);
    return body['data'] as Map<String, dynamic>? ?? body;
  }

  // ── Helpers ────────────────────────────────────────────────────────────────
  static Map<String, dynamic> _parse(http.Response res) {
    Map<String, dynamic> body;
    try {
      body = jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      if (res.statusCode == 401) throw Exception('session_expired');
      throw Exception('Request failed (${res.statusCode})');
    }
    if (res.statusCode == 401) throw Exception('session_expired');
    if (res.statusCode >= 400) {
      throw Exception(body['message'] ?? 'Request failed (${res.statusCode})');
    }
    return body;
  }
}
