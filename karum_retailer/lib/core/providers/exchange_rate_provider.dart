import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../services/api_service.dart';

/// Fetches the live IQD/USD exchange rate from the server.
/// Used by ProductCard to show IQD price and by cart to calculate totals.
final exchangeRateProvider = FutureProvider<double>((ref) async {
  try {
    final res = await http.get(
      Uri.parse('${ApiService.baseUrl}/settings/exchange-rate'),
    );
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      return (data['rate'] as num).toDouble();
    }
  } catch (_) {}
  return 1320.0; // safe fallback
});
