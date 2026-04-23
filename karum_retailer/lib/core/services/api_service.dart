import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/local_cart_item.dart';

class ApiService {
  static const String baseUrl = 'http://192.168.10.176:5091/api';

  // ── Auth header ────────────────────────────────────────────────────────────

  static Future<Map<String, String>> _authHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token') ?? '';
    return {
      'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  // ── Generic helpers ────────────────────────────────────────────────────────

  static Future<dynamic> get(String path) async {
    final res = await http.get(
      Uri.parse('$baseUrl$path'),
      headers: await _authHeaders(),
    );
    return _decode(res);
  }

  static Future<dynamic> post(String path, [Map<String, dynamic>? body]) async {
    final res = await http.post(
      Uri.parse('$baseUrl$path'),
      headers: await _authHeaders(),
      body: body != null ? jsonEncode(body) : null,
    );
    return _decode(res);
  }

  static Future<dynamic> patch(String path, [Map<String, dynamic>? body]) async {
    final res = await http.patch(
      Uri.parse('$baseUrl$path'),
      headers: await _authHeaders(),
      body: body != null ? jsonEncode(body) : null,
    );
    return _decode(res);
  }

  static Future<dynamic> delete(String path) async {
    final res = await http.delete(
      Uri.parse('$baseUrl$path'),
      headers: await _authHeaders(),
    );
    return _decode(res);
  }

  static dynamic _decode(http.Response res) {
    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (res.body.isEmpty) return null;
      return jsonDecode(res.body);
    }
    String msg = 'خطأ في الاتصال';
    try {
      final b = jsonDecode(res.body);
      msg = b['message'] ?? msg;
    } catch (_) {}
    throw Exception(msg);
  }

  // ── Legacy methods (kept for backward compat) ──────────────────────────────

  Future<List<dynamic>> fetchCatalog() async {
    try {
      final res = await get('/products');
      final data = res['data'];
      if (data is List) return data;
      return [];
    } catch (_) {
      return [];
    }
  }

  Future<bool> checkout(String merchantId, List<LocalCartItem> items) async {
    try {
      await post('/orders', {
        'merchantId': merchantId,
        'items': items.map((i) => {
          'productId': i.productId,
          'quantity': i.quantity,
        }).toList(),
        'paymentMethod': 'COD',
        'deliveryAddress': '',
      });
      return true;
    } catch (_) {
      return false;
    }
  }
}
