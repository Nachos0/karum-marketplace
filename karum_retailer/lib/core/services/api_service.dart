import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/local_cart_item.dart';

class ApiService {
  static const String baseUrl = 'http://localhost:5091/api/retailer';

  Future<List<dynamic>> fetchCatalog() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/catalog'));
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as List<dynamic>;
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  Future<bool> checkout(String merchantId, List<LocalCartItem> items) async {
    try {
      final payload = {
        'retailerId': '00000000-0000-0000-0000-000000000003',
        'merchantId': merchantId,
        'items': items.map((i) => {
          'productId': i.productId,
          'quantity': i.quantity,
        }).toList(),
      };
      
      final response = await http.post(
        Uri.parse('$baseUrl/checkout'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );
      
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      return false;
    }
  }
}
