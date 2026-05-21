import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/network/api_client.dart';
import '../../core/constants/api_endpoints.dart';
import '../../core/models/product_model.dart';

// ── Banner (hero carousel) ────────────────────────────────────────────────────

class BannerItem {
  final String id;
  final String eyebrow;
  final String title;
  final String sub;
  final String cta;
  final String? bgColor;
  final String? imageUrl;

  const BannerItem({
    required this.id,
    required this.eyebrow,
    required this.title,
    required this.sub,
    required this.cta,
    this.bgColor,
    this.imageUrl,
  });

  factory BannerItem.fromJson(Map<String, dynamic> j) => BannerItem(
        id: j['id']?.toString() ?? '',
        eyebrow: j['eyebrow'] as String? ?? j['merchantName'] as String? ?? '',
        title: j['title'] as String? ?? j['productName'] as String? ?? '',
        sub: j['sub'] as String? ?? j['description'] as String? ?? '',
        cta: j['cta'] as String? ?? 'تسوّق الآن',
        bgColor: j['bgColor'] as String? ?? j['color'] as String?,
        imageUrl: j['imageUrl'] as String?,
      );

  static BannerItem fallback(int i) {
    const items = [
      BannerItem(
        id: 'f1',
        eyebrow: 'عروض اليوم',
        title: 'خصم ٢٠٪ على مشروبات ألبان',
        sub: 'متوفر لدى أكثر من ١٢ موزّع',
        cta: 'تسوّق الآن',
        bgColor: '#B85A2C',
      ),
      BannerItem(
        id: 'f2',
        eyebrow: 'جديد في كارم',
        title: 'توصيل مجاني هذا الأسبوع',
        sub: 'على الطلبات فوق ٥٠٠٠٠ د.ع',
        cta: 'استفد الآن',
        bgColor: '#1C5C3B',
      ),
      BannerItem(
        id: 'f3',
        eyebrow: 'الأكثر طلباً',
        title: 'زيت وسكر وشاي بأسعار الجملة',
        sub: 'وفّر أكثر عند الشراء بالكميات',
        cta: 'تصفح المنتجات',
        bgColor: '#14120F',
      ),
    ];
    return items[i % items.length];
  }
}

// ── Home aggregate data ───────────────────────────────────────────────────────

class HomeData {
  final RetailerStats stats;
  final String retailerCity;
  final String retailerNeighborhood;
  final List<BannerItem> banners;
  final List<CategoryItem> categories;
  final List<ProductItem> flashDeals;
  final List<MerchantItem> featuredMerchants;
  final List<ProductItem> topSellers;
  final List<ProductItem> newProducts;
  final List<ProductItem> reorderSuggestions;
  final ActiveOrder? activeOrder;
  final int notifCount;

  const HomeData({
    required this.stats,
    this.retailerCity = '',
    this.retailerNeighborhood = '',
    required this.banners,
    required this.categories,
    required this.flashDeals,
    required this.featuredMerchants,
    required this.topSellers,
    required this.newProducts,
    required this.reorderSuggestions,
    this.activeOrder,
    this.notifCount = 0,
  });
}

class RetailerStats {
  final int thisMonthOrders;
  final String thisMonthTrend;
  final int totalPoints;
  final String loyaltyTier;
  final int totalSavingsIQD;
  final int thisMonthDistributors;
  final int thisMonthProducts;
  final int totalSpendingIQD;

  const RetailerStats({
    required this.thisMonthOrders,
    required this.thisMonthTrend,
    required this.totalPoints,
    required this.loyaltyTier,
    required this.totalSavingsIQD,
    this.thisMonthDistributors = 0,
    this.thisMonthProducts = 0,
    this.totalSpendingIQD = 0,
  });

  factory RetailerStats.fromJson(Map<String, dynamic> j) => RetailerStats(
        thisMonthOrders: (j['thisMonthOrders'] as num?)?.toInt() ?? 0,
        thisMonthTrend: j['thisMonthOrdersTrend'] as String? ?? '',
        totalPoints: (j['totalPointsBalance'] as num?)?.toInt() ?? 0,
        loyaltyTier: j['loyaltyTier'] as String? ?? 'برونزي',
        totalSavingsIQD: (j['totalSavingsIQD'] as num?)?.toInt() ?? 0,
        thisMonthDistributors: (j['thisMonthDistributors'] as num?)?.toInt() ?? 0,
        thisMonthProducts: (j['thisMonthProducts'] as num?)?.toInt() ?? 0,
        totalSpendingIQD: (j['totalSpendingIQD'] as num?)?.toInt() ?? 0,
      );

  static RetailerStats empty() => const RetailerStats(
        thisMonthOrders: 0,
        thisMonthTrend: '',
        totalPoints: 0,
        loyaltyTier: 'برونزي',
        totalSavingsIQD: 0,
      );
}

class CategoryItem {
  final String id;
  final String nameAr;
  final String tint;
  final String fg;
  final int count;

  const CategoryItem({
    required this.id,
    required this.nameAr,
    required this.tint,
    required this.fg,
    required this.count,
  });

  factory CategoryItem.fromJson(Map<String, dynamic> j) => CategoryItem(
        id: j['id']?.toString() ?? '',
        nameAr: j['nameAr'] as String? ?? '',
        tint: j['tint'] as String? ?? '#F4F1EC',
        fg: j['fg'] as String? ?? '#14120F',
        count: (j['count'] as num?)?.toInt() ?? 0,
      );
}

class ProductItem {
  final String id;
  final String nameAr;
  final int price;
  final int? originalPrice;
  final int? discountPct;
  final String? imageUrl;
  final String? merchantId;
  final String? merchantName;
  final bool isNew;
  final bool isHot;
  final bool inStock;
  final int? flashEndSec;

  const ProductItem({
    required this.id,
    required this.nameAr,
    required this.price,
    this.originalPrice,
    this.discountPct,
    this.imageUrl,
    this.merchantId,
    this.merchantName,
    this.isNew = false,
    this.isHot = false,
    this.inStock = true,
    this.flashEndSec,
  });

  factory ProductItem.fromJson(Map<String, dynamic> j) => ProductItem(
        id: j['id']?.toString() ?? '',
        nameAr: j['nameAr'] as String? ?? j['name'] as String? ?? '',
        price: (j['basePriceIQD'] as num?)?.toInt() ??
            (j['price'] as num?)?.toInt() ??
            (j['dealPriceIQD'] as num?)?.toInt() ?? 0,
        originalPrice: (j['originalPriceIQD'] as num?)?.toInt() ??
            (j['originalPrice'] as num?)?.toInt(),
        discountPct: (j['discountPercent'] as num?)?.toInt() ??
            (j['discount'] as num?)?.toInt() ??
            (j['discountValue'] as num?)?.toInt(),
        imageUrl: j['imageUrl'] as String?,
        merchantId: j['merchantId']?.toString(),
        merchantName: j['merchantName'] as String?,
        isNew: j['isNew'] as bool? ?? false,
        isHot: j['isHot'] as bool? ?? false,
        inStock: (j['inStock'] as bool?) ??
            ((j['stockQuantity'] as num?)?.toInt() ?? 1) > 0,
        flashEndSec: (j['flashEndSec'] as num?)?.toInt() ??
            (j['secondsRemaining'] as num?)?.toInt(),
      );

  ProductModel toProductModel() => ProductModel(
        id: id,
        merchantId: merchantId ?? '',
        nameAr: nameAr,
        imageUrl: imageUrl,
        basePriceIQD: price.toDouble(),
        unit: 'قطعة',
        stockQuantity: inStock ? 1 : 0,
        isNew: isNew,
        discount: discountPct,
        merchantName: merchantName,
        category: '',
      );
}

class MerchantItem {
  final String id;
  final String name;
  final String short; // short display name (1-2 words)
  final String initial; // single Arabic char for logo fallback
  final String? logoUrl;
  final double rating;
  final String deliveryLabel; // human-readable like "٢٤–٤٨ ساعة"
  final int deliveryDays;
  final int minOrderIQD;
  final String? tintHex;
  final List<String> tags;
  final bool isVerified;
  final bool isPremier;

  const MerchantItem({
    required this.id,
    required this.name,
    required this.short,
    required this.initial,
    this.logoUrl,
    required this.rating,
    required this.deliveryLabel,
    required this.deliveryDays,
    required this.minOrderIQD,
    this.tintHex,
    this.tags = const [],
    this.isVerified = false,
    this.isPremier = false,
  });

  factory MerchantItem.fromJson(Map<String, dynamic> j) {
    final name = j['storeName'] as String? ?? j['name'] as String? ?? '';
    final days = (j['deliveryDays'] as num?)?.toInt() ?? 1;
    final deliveryLabel = j['deliveryLabel'] as String? ??
        j['delivery'] as String? ??
        (days <= 1 ? 'خلال ٢٤ ساعة' : '$days–${days + 1} أيام');
    final initial = j['initial'] as String? ??
        (name.isNotEmpty ? name[0] : '؟');
    final rawTags = j['tags'] as List?;
    return MerchantItem(
      id: j['id']?.toString() ?? '',
      name: name,
      short: j['short'] as String? ?? name.split(' ').take(2).join(' '),
      initial: initial,
      logoUrl: j['logoUrl'] as String?,
      rating: (j['rating'] as num?)?.toDouble() ?? 0.0,
      deliveryLabel: deliveryLabel,
      deliveryDays: days,
      minOrderIQD: (j['minOrderAmount'] as num?)?.toInt() ?? 0,
      tintHex: j['tintHex'] as String? ?? j['color'] as String?,
      tags: rawTags?.map((t) => t.toString()).toList() ?? [],
      isVerified: j['isVerified'] as bool? ?? false,
      isPremier: j['isPremier'] as bool? ?? false,
    );
  }
}

class ActiveOrder {
  final String id;
  final String orderNumber;
  final String status; // pending|preparing|ontheway
  final String merchantName;
  final int totalIQD;
  final List<String> steps;
  final int currentStepIndex;

  const ActiveOrder({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.merchantName,
    required this.totalIQD,
    required this.steps,
    required this.currentStepIndex,
  });

  factory ActiveOrder.fromJson(Map<String, dynamic> j) {
    const steps = ['قيد التجهيز', 'في الطريق', 'سُلِّم'];
    final status = j['status'] as String? ?? 'pending';
    final stepIdx = status == 'ontheway'
        ? 1
        : status == 'preparing' || status == 'accepted'
            ? 0
            : 0;
    return ActiveOrder(
      id: j['id']?.toString() ?? '',
      orderNumber: j['orderNumber'] as String? ??
          '#${j['id']?.toString().padLeft(4, '0') ?? '0000'}',
      status: status,
      merchantName: j['merchantName'] as String? ?? '',
      totalIQD: (j['totalAmount'] as num?)?.toInt() ?? 0,
      steps: steps,
      currentStepIndex: stepIdx,
    );
  }
}

// ── Providers ──────────────────────────────────────────────────────────────────

final homeDataProvider = FutureProvider<HomeData>((ref) async {
  final results = await Future.wait([
    apiGet(ApiEndpoints.retailerStats).catchError((_) => <String, dynamic>{}),
    apiGet(ApiEndpoints.categories).catchError((_) => <String, dynamic>{}),
    apiGet(ApiEndpoints.specials).catchError((_) => <String, dynamic>{}),
    apiGet(ApiEndpoints.merchants, params: {'featured': 'true', 'pageSize': '6'}).catchError((_) => <String, dynamic>{}),
    apiGet(ApiEndpoints.products, params: {'sort': 'popular', 'pageSize': '10'}).catchError((_) => <String, dynamic>{}),
    apiGet(ApiEndpoints.newProducts).catchError((_) => <String, dynamic>{}),
    apiGet(ApiEndpoints.reorderSuggestions).catchError((_) => <String, dynamic>{}),
    apiGet(ApiEndpoints.retailerActiveOrder).catchError((_) => <String, dynamic>{}),
    apiGet(ApiEndpoints.notificationsCount).catchError((_) => <String, dynamic>{}),
    apiGet(ApiEndpoints.activePromotions).catchError((_) => <String, dynamic>{}),
    apiGet(ApiEndpoints.retailerMe).catchError((_) => <String, dynamic>{}),
  ]);

  RetailerStats stats;
  try {
    stats = RetailerStats.fromJson(results[0]['data'] as Map<String, dynamic>? ?? {});
  } catch (_) {
    stats = RetailerStats.empty();
  }

  List<CategoryItem> categories;
  try {
    final list = results[1]['data'] as List? ?? [];
    categories = list.map((e) => CategoryItem.fromJson(e as Map<String, dynamic>)).toList();
  } catch (_) {
    categories = [];
  }

  List<ProductItem> flashDeals;
  try {
    final list = results[2]['data'] as List? ?? [];
    flashDeals = list.map((e) => ProductItem.fromJson(e as Map<String, dynamic>)).toList();
  } catch (_) {
    flashDeals = [];
  }

  List<MerchantItem> merchants;
  try {
    final list = results[3]['data'] as List? ?? [];
    merchants = list.map((e) => MerchantItem.fromJson(e as Map<String, dynamic>)).toList();
  } catch (_) {
    merchants = [];
  }

  List<ProductItem> topSellers;
  try {
    final list = results[4]['data'] as List? ?? [];
    topSellers = list.map((e) => ProductItem.fromJson(e as Map<String, dynamic>)).toList();
  } catch (_) {
    topSellers = [];
  }

  List<ProductItem> newProducts;
  try {
    final list = results[5]['data'] as List? ?? [];
    newProducts = list.map((e) => ProductItem.fromJson(e as Map<String, dynamic>)).toList();
  } catch (_) {
    newProducts = [];
  }

  List<ProductItem> reorder;
  try {
    final list = results[6]['data'] as List? ?? [];
    reorder = list.map((e) => ProductItem.fromJson(e as Map<String, dynamic>)).toList();
  } catch (_) {
    reorder = [];
  }

  ActiveOrder? activeOrder;
  try {
    final data = results[7]['data'];
    if (data != null) {
      activeOrder = ActiveOrder.fromJson(data as Map<String, dynamic>);
    }
  } catch (_) {
    activeOrder = null;
  }

  int notifCount;
  try {
    notifCount = (results[8]['data']?['unread'] as num?)?.toInt() ?? 0;
  } catch (_) {
    notifCount = 0;
  }

  List<BannerItem> banners;
  try {
    final list = results[9]['data'] as List? ?? [];
    if (list.isNotEmpty) {
      banners = list.map((e) => BannerItem.fromJson(e as Map<String, dynamic>)).toList();
    } else {
      banners = List.generate(3, BannerItem.fallback);
    }
  } catch (_) {
    banners = List.generate(3, BannerItem.fallback);
  }

  String retailerCity = '';
  String retailerNeighborhood = '';
  try {
    final profile = results[10]['data'] as Map<String, dynamic>? ?? {};
    retailerCity = profile['city'] as String? ?? '';
    retailerNeighborhood = profile['neighborhoodZoneName'] as String? ?? '';
  } catch (_) {}

  return HomeData(
    stats: stats,
    retailerCity: retailerCity,
    retailerNeighborhood: retailerNeighborhood,
    banners: banners,
    categories: categories,
    flashDeals: flashDeals,
    featuredMerchants: merchants,
    topSellers: topSellers,
    newProducts: newProducts,
    reorderSuggestions: reorder,
    activeOrder: activeOrder,
    notifCount: notifCount,
  );
});

// Separate fast provider for notif badge (refreshed independently)
final notifCountProvider = FutureProvider<int>((ref) async {
  try {
    final res = await apiGet(ApiEndpoints.notificationsCount);
    return (res['data']?['unread'] as num?)?.toInt() ?? 0;
  } catch (_) {
    return 0;
  }
});
