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
  final String city;
  final bool isVerified;
  final String verificationStatus;

  const Merchant({
    required this.id,
    required this.businessName,
    this.photoUrl = '',
    this.logoUrl = '',
    this.bannerUrl = '',
    this.minimumOrderValueIQD = 50000,
    this.city = 'البصرة',
    this.isVerified = false,
    this.verificationStatus = 'Unverified',
  });

  factory Merchant.fromJson(Map<String, dynamic> json) {
    final vs = (json['verificationStatus'] ?? '').toString();
    return Merchant(
      id: (json['id'] ?? '').toString(),
      businessName: (json['storeName'] ?? json['businessName'] ?? json['BusinessName'] ?? '').toString(),
      photoUrl: (json['photoUrl'] ?? json['PhotoUrl'] ?? '').toString(),
      logoUrl: (json['logoUrl'] ?? json['LogoUrl'] ?? '').toString(),
      bannerUrl: (json['bannerUrl'] ?? json['BannerUrl'] ?? '').toString(),
      minimumOrderValueIQD: (json['minimumOrderValueIQD'] as num?)?.toDouble() ?? 50000,
      city: (json['city'] ?? 'البصرة').toString(),
      isVerified: vs == 'Verified' || vs == 'Premium',
      verificationStatus: vs,
    );
  }
}

final merchantsProvider = FutureProvider<List<Merchant>>((ref) async {
  try {
    final res = await ApiService.get('/merchants');
    final data = res['data'];
    if (data is List) return data.map((j) => Merchant.fromJson(j as Map<String, dynamic>)).toList();
    return <Merchant>[];
  } catch (_) {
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
