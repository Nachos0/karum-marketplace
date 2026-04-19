import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/local_cart_item.dart';

class ApiService {
  static const String baseUrl = 'http://192.168.10.176:5091/api';

  Future<List<dynamic>> fetchCatalog() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/products'));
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
      final prefs = await SharedPreferences.getInstance();
      final retailerId = prefs.getString('user_id') ?? '';
      final retailerName = prefs.getString('user_name') ?? 'زبون';

      final payload = {
        'retailerId': retailerId,
        'retailerName': retailerName,
        'merchantId': merchantId,
        'items': items.map((i) => {
          'productId': i.productId,
          'productName': i.name,
          'quantity': i.quantity,
        }).toList(),
      };
      
      final response = await http.post(
        Uri.parse('$baseUrl/orders'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );
      
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      return false;
    }
  }
}
