import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../../core/services/api_service.dart';

class Merchant {
  final String id;
  final String businessName;
  final String photoUrl;
  final String logoUrl;
  final String bannerUrl;
  final double minimumOrderValueIQD;

  Merchant({
    required this.id,
    required this.businessName,
    this.photoUrl = '',
    this.logoUrl = '',
    this.bannerUrl = '',
    this.minimumOrderValueIQD = 50000,
  });

  factory Merchant.fromJson(Map<String, dynamic> json) {
    return Merchant(
      id: (json['id'] ?? '').toString(),
      businessName: json['businessName'] ?? json['BusinessName'] ?? '',
      photoUrl: json['photoUrl'] ?? json['PhotoUrl'] ?? '',
      logoUrl: json['logoUrl'] ?? json['LogoUrl'] ?? '',
      bannerUrl: json['bannerUrl'] ?? json['BannerUrl'] ?? '',
      minimumOrderValueIQD:
          (json['minimumOrderValueIQD'] as num?)?.toDouble() ?? 50000,
    );
  }
}

final merchantsProvider = FutureProvider<List<Merchant>>((ref) async {
  try {
    final response =
        await http.get(Uri.parse('${ApiService.baseUrl}/merchants'));
    if (response.statusCode == 200) {
      final List<dynamic> jsonList = jsonDecode(response.body);
      return jsonList.map((j) => Merchant.fromJson(j)).toList();
    }
    return <Merchant>[];
  } catch (e) {
    return <Merchant>[];
  }
});

// Products scoped to a specific merchant — used by MerchantScreen
final merchantProductsProvider =
    FutureProvider.family<List<dynamic>, String>((ref, merchantId) async {
  try {
    final response = await http
        .get(Uri.parse('${ApiService.baseUrl}/merchants/$merchantId/products'));
    if (response.statusCode == 200) {
      return jsonDecode(response.body) as List<dynamic>;
    }
    return [];
  } catch (e) {
    return [];
  }
});
