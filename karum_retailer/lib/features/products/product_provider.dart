import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'product_model.dart';
import '../../core/services/api_service.dart';

final productsProvider = FutureProvider<List<Product>>((ref) async {
  try {
    final response = await http.get(Uri.parse('${ApiService.baseUrl}/products'));
    if (response.statusCode == 200) {
      final List<dynamic> jsonList = jsonDecode(response.body);
      return jsonList.map((j) => Product.fromJson(j)).toList();
    }
    return <Product>[];
  } catch (e) {
    return <Product>[];
  }
});
