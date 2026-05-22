import 'package:flutter/material.dart';
import 'models.dart';

// ── Auth ─────────────────────────────────────────────────────────────────────

class ApiUser {
  final String id;
  final String fullName;
  final String shopName;
  final String phone;
  final String email;
  final String? photoUrl;
  final String? city;

  const ApiUser({
    required this.id,
    required this.fullName,
    required this.shopName,
    required this.phone,
    required this.email,
    this.photoUrl,
    this.city,
  });

  factory ApiUser.fromJson(Map<String, dynamic> j) => ApiUser(
    id: j['id']?.toString() ?? '',
    fullName: j['fullName'] ?? '',
    shopName: j['shopName'] ?? j['storeName'] ?? '',
    phone: j['phoneNumber'] ?? j['phone'] ?? '',
    email: j['email'] ?? '',
    photoUrl: j['photoUrl'],
    city: j['city'],
  );
}

// ── Retailer stats ────────────────────────────────────────────────────────────

class ApiRetailerStats {
  final int thisMonthOrders;
  final String thisMonthOrdersTrend;
  final int totalPointsBalance;
  final String loyaltyTier;
  final double totalSavingsIQD;
  final double totalSpendingIQD;
  final int thisMonthDistributors;
  final int thisMonthProducts;

  const ApiRetailerStats({
    required this.thisMonthOrders,
    required this.thisMonthOrdersTrend,
    required this.totalPointsBalance,
    required this.loyaltyTier,
    required this.totalSavingsIQD,
    required this.totalSpendingIQD,
    required this.thisMonthDistributors,
    required this.thisMonthProducts,
  });

  factory ApiRetailerStats.fromJson(Map<String, dynamic> j) => ApiRetailerStats(
    thisMonthOrders: j['thisMonthOrders'] ?? 0,
    thisMonthOrdersTrend: j['thisMonthOrdersTrend'] ?? '',
    totalPointsBalance: j['totalPointsBalance'] ?? 0,
    loyaltyTier: j['loyaltyTier'] ?? 'برونزي',
    totalSavingsIQD: (j['totalSavingsIQD'] ?? 0).toDouble(),
    totalSpendingIQD: (j['totalSpendingIQD'] ?? 0).toDouble(),
    thisMonthDistributors: j['thisMonthDistributors'] ?? 0,
    thisMonthProducts: j['thisMonthProducts'] ?? 0,
  );
}

// ── Product (API) ─────────────────────────────────────────────────────────────

class ApiProduct {
  final String id;
  final String nameAr;
  final String? nameEn;
  final String? description;
  final String category;
  final String? subCategory;
  final double priceIQD;
  final String unit;
  final String? imageUrl;
  final String merchantId;
  final String merchantName;
  final String? merchantLogoUrl;
  final int stockQuantity;
  final int minOrderQuantity;
  final bool isFeatured;
  final bool isNew;
  final int discount;
  final String stockStatus;
  final List<ApiPriceTier> priceTiers;

  const ApiProduct({
    required this.id,
    required this.nameAr,
    this.nameEn,
    this.description,
    required this.category,
    this.subCategory,
    required this.priceIQD,
    required this.unit,
    this.imageUrl,
    required this.merchantId,
    required this.merchantName,
    this.merchantLogoUrl,
    required this.stockQuantity,
    required this.minOrderQuantity,
    required this.isFeatured,
    required this.isNew,
    required this.discount,
    required this.stockStatus,
    required this.priceTiers,
  });

  factory ApiProduct.fromJson(Map<String, dynamic> j) {
    final price = (j['basePriceIQD'] ?? j['priceIQD'] ?? j['BasePriceIQD'] ?? 0).toDouble();
    final tiers = (j['priceTiers'] ?? j['PriceTiers'] ?? []) as List<dynamic>;
    return ApiProduct(
      id: j['id']?.toString() ?? '',
      nameAr: j['nameAr'] ?? j['NameAr'] ?? '',
      nameEn: j['nameEn'] ?? j['NameEn'],
      description: j['description'] ?? j['Description'],
      category: j['category'] ?? j['Category'] ?? '',
      subCategory: j['subCategory'] ?? j['SubCategory'],
      priceIQD: price,
      unit: j['unit'] ?? j['Unit'] ?? '',
      imageUrl: j['imageUrl'] ?? j['ImageUrl'],
      merchantId: (j['merchantId'] ?? j['MerchantId'] ?? '').toString(),
      merchantName: j['merchantName'] ?? j['MerchantName'] ?? '',
      merchantLogoUrl: j['merchantLogoUrl'] ?? j['MerchantLogoUrl'],
      stockQuantity: j['stockQuantity'] ?? j['StockQuantity'] ?? 0,
      minOrderQuantity: j['minOrderQuantity'] ?? j['MinOrderQuantity'] ?? 1,
      isFeatured: j['isFeatured'] ?? j['IsFeatured'] ?? false,
      isNew: j['isNew'] ?? j['IsNew'] ?? false,
      discount: j['discount'] ?? j['Discount'] ?? 0,
      stockStatus: j['stockStatus'] ?? j['StockStatus'] ?? 'متوفر',
      priceTiers: tiers.map((t) => ApiPriceTier.fromJson(t as Map<String, dynamic>)).toList(),
    );
  }

  Product toProduct() => Product(
    id: id,
    name: nameAr,
    brand: merchantName,
    cat: category,
    merchant: merchantId,
    unit: unit,
    emoji: _categoryEmoji(category),
    price: priceIQD.round(),
    was: null,
    discount: discount > 0 ? discount : null,
    stock: stockQuantity,
    hot: isFeatured,
    isNew: isNew,
    rating: 4.5,
    desc: description ?? nameAr,
    sku: id,
    tiers: priceTiers.map((t) => PriceTier(
      qty: '≥${t.minQuantity} ${unit}',
      price: t.priceIQD.round(),
      best: t == priceTiers.last && priceTiers.length > 1,
    )).toList(),
  );

  static String _categoryEmoji(String cat) {
    const map = {
      'حبوب وأرز': '🍚',
      'زيوت وسمن': '🫒',
      'معلبات': '🥫',
      'ألبان وأجبان': '🥛',
      'شاي وقهوة': '☕',
      'سكر وملح': '🧂',
      'منظفات': '🧴',
      'مشروبات': '🥤',
      'وجبات خفيفة': '🍫',
      'مستلزمات الأطفال': '🍼',
      'بهارات وتوابل': '🌶️',
      'ورقيات': '🧻',
    };
    return map[cat] ?? '📦';
  }
}

class ApiPriceTier {
  final int minQuantity;
  final double priceIQD;

  const ApiPriceTier({required this.minQuantity, required this.priceIQD});

  factory ApiPriceTier.fromJson(Map<String, dynamic> j) => ApiPriceTier(
    minQuantity: j['minQuantity'] ?? j['MinQuantity'] ?? 1,
    priceIQD: (j['priceIQD'] ?? j['PriceIQD'] ?? 0).toDouble(),
  );
}

// ── Merchant (API) ────────────────────────────────────────────────────────────

class ApiMerchant {
  final String id;
  final String storeName;
  final String? logoUrl;
  final String? bannerUrl;
  final String? phoneNumber;
  final String? city;
  final double minimumOrderValueIQD;
  final String verificationStatus;
  final bool isPremier;
  final bool isVerified;

  const ApiMerchant({
    required this.id,
    required this.storeName,
    this.logoUrl,
    this.bannerUrl,
    this.phoneNumber,
    this.city,
    required this.minimumOrderValueIQD,
    required this.verificationStatus,
    required this.isPremier,
    required this.isVerified,
  });

  factory ApiMerchant.fromJson(Map<String, dynamic> j) {
    final vs = j['verificationStatus'] ?? j['VerificationStatus'] ?? '';
    return ApiMerchant(
      id: j['id']?.toString() ?? '',
      storeName: j['storeName'] ?? '',
      logoUrl: j['logoUrl'],
      bannerUrl: j['bannerUrl'],
      phoneNumber: j['phoneNumber'],
      city: j['city'],
      minimumOrderValueIQD: (j['minimumOrderValueIQD'] ?? 0).toDouble(),
      verificationStatus: vs,
      isPremier: vs == 'Premium' || j['isPremier'] == true,
      isVerified: j['isVerified'] == true || vs == 'Verified' || vs == 'Premium',
    );
  }

  Merchant toMerchant() => Merchant(
    id: id,
    name: storeName,
    short: storeName.length > 12 ? storeName.substring(0, 12) : storeName,
    initial: storeName.isNotEmpty ? storeName.substring(0, 1) : 'م',
    city: city ?? 'العراق',
    rating: 4.7,
    reviews: 0,
    delivery: '٢٤–٤٨ ساعة',
    minOrder: minimumOrderValueIQD.round(),
    tags: const [],
    verified: isVerified,
    premier: isPremier,
    deliveryFee: 0,
    freeDeliveryAt: 200000,
    color: const Color(0xFFB85A2C),
  );
}

// ── Category (API) ────────────────────────────────────────────────────────────

class ApiCategory {
  final String id;
  final String nameAr;
  final Color tint;
  final Color fg;
  final int count;

  const ApiCategory({
    required this.id,
    required this.nameAr,
    required this.tint,
    required this.fg,
    required this.count,
  });

  factory ApiCategory.fromJson(Map<String, dynamic> j) {
    Color parseHex(String? hex, Color fallback) {
      if (hex == null) return fallback;
      try { return Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16)); }
      catch (_) { return fallback; }
    }
    return ApiCategory(
      id: j['id']?.toString() ?? '',
      nameAr: j['nameAr'] ?? '',
      tint: parseHex(j['tint'], const Color(0xFFF4E4C8)),
      fg: parseHex(j['fg'], const Color(0xFFA6691A)),
      count: j['count'] ?? 0,
    );
  }

  Category toCategory() => Category(
    id: id,
    name: nameAr,
    emoji: ApiProduct._categoryEmoji(nameAr),
    tint: tint,
    fg: fg,
    count: count,
  );
}

// ── Order (API) ───────────────────────────────────────────────────────────────

class ApiOrder {
  final String id;
  final String orderNumber;
  final String orderDate;
  final double totalAmountIQD;
  final double finalTotalIQD;
  final String status;
  final String paymentMethod;
  final String merchantName;
  final String? merchantLogoUrl;
  final int itemCount;
  final List<ApiOrderItem> items;

  const ApiOrder({
    required this.id,
    required this.orderNumber,
    required this.orderDate,
    required this.totalAmountIQD,
    required this.finalTotalIQD,
    required this.status,
    required this.paymentMethod,
    required this.merchantName,
    this.merchantLogoUrl,
    required this.itemCount,
    required this.items,
  });

  factory ApiOrder.fromJson(Map<String, dynamic> j) {
    final itemsRaw = (j['items'] ?? j['Items'] ?? []) as List<dynamic>;
    return ApiOrder(
      id: j['id']?.toString() ?? '',
      orderNumber: j['orderNumber'] ?? '',
      orderDate: j['orderDate'] ?? '',
      totalAmountIQD: (j['totalAmountIQD'] ?? 0).toDouble(),
      finalTotalIQD: (j['finalTotalIQD'] ?? 0).toDouble(),
      status: j['status'] ?? 'Pending',
      paymentMethod: j['paymentMethod'] ?? 'COD',
      merchantName: j['merchantName'] ?? '',
      merchantLogoUrl: j['merchantLogoUrl'],
      itemCount: j['itemCount'] ?? itemsRaw.length,
      items: itemsRaw.map((i) => ApiOrderItem.fromJson(i as Map<String, dynamic>)).toList(),
    );
  }

  OrderStatus get orderStatus {
    switch (status.toLowerCase()) {
      case 'delivered': return OrderStatus.delivered;
      case 'preparing':
      case 'accepted': return OrderStatus.preparing;
      case 'outfordelivery': return OrderStatus.ontheway;
      case 'cancelled': return OrderStatus.cancelled;
      default: return OrderStatus.pending;
    }
  }

  String get statusLabel {
    switch (status.toLowerCase()) {
      case 'delivered': return 'تم التسليم';
      case 'preparing': return 'قيد التجهيز';
      case 'accepted': return 'تم القبول';
      case 'outfordelivery': return 'في الطريق';
      case 'cancelled': return 'ملغي';
      default: return 'بانتظار التأكيد';
    }
  }

  Order toOrder() => Order(
    id: id,
    merchant: merchantName,
    items: itemCount,
    total: finalTotalIQD.round(),
    status: orderStatus,
    statusLabel: statusLabel,
    date: orderDate.length >= 10 ? orderDate.substring(0, 10) : orderDate,
    products: items.map((i) => OrderProduct(
      productId: i.productId,
      qty: i.quantity,
      lineTotal: i.subtotalIQD.round(),
    )).toList(),
  );
}

class ApiOrderItem {
  final String? id;
  final String productId;
  final String productName;
  final String unit;
  final int quantity;
  final double unitPriceIQD;
  final double subtotalIQD;
  final String? imageUrl;

  const ApiOrderItem({
    this.id,
    required this.productId,
    required this.productName,
    required this.unit,
    required this.quantity,
    required this.unitPriceIQD,
    required this.subtotalIQD,
    this.imageUrl,
  });

  factory ApiOrderItem.fromJson(Map<String, dynamic> j) => ApiOrderItem(
    id: j['id']?.toString(),
    productId: (j['productId'] ?? '').toString(),
    productName: j['productName'] ?? '',
    unit: j['unit'] ?? j['Unit'] ?? '',
    quantity: j['quantity'] ?? 0,
    unitPriceIQD: (j['unitPriceIQD'] ?? 0).toDouble(),
    subtotalIQD: (j['subtotalIQD'] ?? 0).toDouble(),
    imageUrl: j['imageUrl'],
  );
}

// ── Home feed ─────────────────────────────────────────────────────────────────

class ApiHomeFeed {
  final List<ApiBanner> bannerSlides;
  final List<ApiMerchant> featuredMerchants;
  final List<ApiProduct> topSellers;
  final List<ApiProduct> newArrivals;

  const ApiHomeFeed({
    required this.bannerSlides,
    required this.featuredMerchants,
    required this.topSellers,
    required this.newArrivals,
  });

  factory ApiHomeFeed.fromJson(Map<String, dynamic> j) {
    List<T> parseList<T>(String key, T Function(Map<String, dynamic>) fn) {
      final raw = j[key];
      if (raw is! List) return [];
      return raw.whereType<Map<String, dynamic>>().map(fn).toList();
    }
    return ApiHomeFeed(
      bannerSlides: parseList('bannerSlides', ApiBanner.fromJson),
      featuredMerchants: parseList('featuredMerchants', ApiMerchant.fromJson),
      topSellers: parseList('topSellers', ApiProduct.fromJson),
      newArrivals: parseList('newArrivals', ApiProduct.fromJson),
    );
  }
}

class ApiBanner {
  final String id;
  final String bg;
  final String eyebrow;
  final String title;
  final String sub;
  final String cta;
  final String icon;

  const ApiBanner({
    required this.id,
    required this.bg,
    required this.eyebrow,
    required this.title,
    required this.sub,
    required this.cta,
    required this.icon,
  });

  factory ApiBanner.fromJson(Map<String, dynamic> j) => ApiBanner(
    id: j['id']?.toString() ?? '',
    bg: j['bg'] ?? '#B85A2C',
    eyebrow: j['eyebrow'] ?? '',
    title: j['title'] ?? '',
    sub: j['sub'] ?? '',
    cta: j['cta'] ?? '',
    icon: j['icon'] ?? '📦',
  );
}

// ── Active order ──────────────────────────────────────────────────────────────

class ApiActiveOrder {
  final String id;
  final String orderNumber;
  final String status;
  final String merchantName;
  final double finalTotalIQD;

  const ApiActiveOrder({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.merchantName,
    required this.finalTotalIQD,
  });

  factory ApiActiveOrder.fromJson(Map<String, dynamic> j) => ApiActiveOrder(
    id: j['id']?.toString() ?? '',
    orderNumber: j['orderNumber'] ?? '',
    status: j['status'] ?? 'Pending',
    merchantName: j['merchantName'] ?? '',
    finalTotalIQD: (j['finalTotalIQD'] ?? 0).toDouble(),
  );

  String get statusLabel {
    switch (status.toLowerCase()) {
      case 'accepted': return 'تم القبول';
      case 'preparing': return 'قيد التجهيز';
      case 'outfordelivery': return 'في الطريق إليك';
      default: return 'بانتظار التأكيد';
    }
  }
}
