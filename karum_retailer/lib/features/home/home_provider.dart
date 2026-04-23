import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/services/api_service.dart';

// Home Data Model
class HomeData {
  final double exchangeRateIQD;
  final UserOverview? userOverview;
  final List<FlashDeal> flashDeals;
  final List<TopMerchant> topMerchants;
  final List<ReorderSuggestion> reorderSuggestions;

  HomeData({
    required this.exchangeRateIQD,
    this.userOverview,
    required this.flashDeals,
    required this.topMerchants,
    required this.reorderSuggestions,
  });

  factory HomeData.fromJson(Map<String, dynamic> json) {
    return HomeData(
      exchangeRateIQD: (json['exchangeRateIQD'] ?? 1310).toDouble(),
      userOverview: json['userOverview'] != null ? UserOverview.fromJson(json['userOverview']) : null,
      flashDeals: (json['flashDeals'] as List?)?.map((e) => FlashDeal.fromJson(e)).toList() ?? [],
      topMerchants: (json['topMerchants'] as List?)?.map((e) => TopMerchant.fromJson(e)).toList() ?? [],
      reorderSuggestions: (json['reorderSuggestions'] as List?)?.map((e) => ReorderSuggestion.fromJson(e)).toList() ?? [],
    );
  }
}

class UserOverview {
  final String fullName;
  final double walletBalanceIQD;
  final double creditLimitIQD;
  final double availableCreditIQD;
  final double reputationScore;

  UserOverview({
    required this.fullName,
    required this.walletBalanceIQD,
    required this.creditLimitIQD,
    required this.availableCreditIQD,
    required this.reputationScore,
  });

  factory UserOverview.fromJson(Map<String, dynamic> json) {
    return UserOverview(
      fullName: json['fullName'] ?? '',
      walletBalanceIQD: (json['walletBalanceIQD'] ?? 0).toDouble(),
      creditLimitIQD: (json['creditLimitIQD'] ?? 0).toDouble(),
      availableCreditIQD: (json['availableCreditIQD'] ?? 0).toDouble(),
      reputationScore: (json['reputationScore'] ?? 0).toDouble(),
    );
  }
}

class FlashDeal {
  final String productId;
  final String nameAr;
  final double basePriceIQD;
  final String merchantName;
  final String imageUrl;

  FlashDeal({
    required this.productId,
    required this.nameAr,
    required this.basePriceIQD,
    required this.merchantName,
    required this.imageUrl,
  });

  factory FlashDeal.fromJson(Map<String, dynamic> json) {
    return FlashDeal(
      productId: json['productId'] ?? '',
      nameAr: json['nameAr'] ?? '',
      basePriceIQD: (json['basePriceIQD'] ?? 0).toDouble(),
      merchantName: json['merchantName'] ?? '',
      imageUrl: json['imageUrl'] ?? '',
    );
  }
}

class TopMerchant {
  final String id;
  final String storeName;
  final String bannerUrl;
  final String logoUrl;
  final String city;

  TopMerchant({
    required this.id,
    required this.storeName,
    required this.bannerUrl,
    required this.logoUrl,
    required this.city,
  });

  factory TopMerchant.fromJson(Map<String, dynamic> json) {
    return TopMerchant(
      id: json['id'] ?? '',
      storeName: json['storeName'] ?? '',
      bannerUrl: json['bannerUrl'] ?? '',
      logoUrl: json['logoUrl'] ?? '',
      city: json['city'] ?? '',
    );
  }
}

class ReorderSuggestion {
  final String id;
  final String nameAr;
  final double basePriceIQD;
  final String imageUrl;
  final String merchantId;

  ReorderSuggestion({
    required this.id,
    required this.nameAr,
    required this.basePriceIQD,
    required this.imageUrl,
    required this.merchantId,
  });

  factory ReorderSuggestion.fromJson(Map<String, dynamic> json) {
    return ReorderSuggestion(
      id: json['id'] ?? '',
      nameAr: json['nameAr'] ?? '',
      basePriceIQD: (json['basePriceIQD'] ?? 0).toDouble(),
      imageUrl: json['imageUrl'] ?? '',
      merchantId: json['merchantId'] ?? '',
    );
  }
}

final homeDataProvider = FutureProvider<HomeData>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('auth_token') ?? '';

  final response = await http.get(
    Uri.parse('${ApiService.baseUrl}/home'),
    headers: {
      'Content-Type': 'application/json',
      if (token.isNotEmpty) 'Authorization': 'Bearer $token',
    },
  );

  if (response.statusCode == 200) {
    return HomeData.fromJson(jsonDecode(response.body));
  } else {
    throw Exception('Failed to load home data');
  }
});
