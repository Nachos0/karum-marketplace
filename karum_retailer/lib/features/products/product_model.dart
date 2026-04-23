class PriceTier {
  final int minQuantity;
  final double priceIQD;

  const PriceTier({required this.minQuantity, required this.priceIQD});

  factory PriceTier.fromJson(Map<String, dynamic> json) => PriceTier(
        minQuantity: (json['minQuantity'] as num?)?.toInt() ?? 1,
        priceIQD: (json['priceIQD'] as num?)?.toDouble() ?? 0,
      );
}

class Product {
  final String id;
  final String merchantId;
  final String merchantName;
  final String merchantLogoUrl;
  final String nameAr;
  final String nameEn;
  final String description;
  final double basePriceIQD;
  final String unit;
  final String category;
  final String subCategory;
  final String imageUrl;
  final int stockQuantity;
  final int minOrderQuantity;
  final bool isActive;
  final bool isFeatured;
  final List<PriceTier> priceTiers;

  const Product({
    required this.id,
    required this.merchantId,
    this.merchantName = '',
    this.merchantLogoUrl = '',
    required this.nameAr,
    this.nameEn = '',
    this.description = '',
    required this.basePriceIQD,
    this.unit = 'حبة',
    this.category = 'عام',
    this.subCategory = '',
    this.imageUrl = '',
    this.stockQuantity = 999,
    this.minOrderQuantity = 1,
    this.isActive = true,
    this.isFeatured = false,
    this.priceTiers = const [],
  });

  // Computed display name — prefer Arabic
  String get name => nameAr.isNotEmpty ? nameAr : nameEn;

  // Effective price for a given quantity (tier pricing)
  double priceForQuantity(int qty) {
    if (priceTiers.isEmpty) return basePriceIQD;
    double price = basePriceIQD;
    for (final tier in priceTiers) {
      if (qty >= tier.minQuantity) price = tier.priceIQD;
    }
    return price;
  }

  String get stockStatus {
    if (stockQuantity == 0) return 'نفذت الكمية';
    if (stockQuantity < 5) return 'آخر $stockQuantity قطع';
    if (stockQuantity <= 20) return 'كمية محدودة';
    return 'متوفر';
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    final tiersRaw = json['priceTiers'] as List?;
    return Product(
      id: (json['id'] ?? '').toString(),
      merchantId: (json['merchantId'] ?? '').toString(),
      merchantName: (json['merchantName'] ?? '').toString(),
      merchantLogoUrl: (json['merchantLogoUrl'] ?? '').toString(),
      nameAr: (json['nameAr'] ?? json['name'] ?? '').toString(),
      nameEn: (json['nameEn'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      basePriceIQD: (json['basePriceIQD'] ?? json['basePriceUSD'] ?? 0).toDouble(),
      unit: (json['unit'] ?? 'حبة').toString(),
      category: (json['category'] ?? 'عام').toString(),
      subCategory: (json['subCategory'] ?? '').toString(),
      imageUrl: (json['imageUrl'] ?? '').toString(),
      stockQuantity: (json['stockQuantity'] as num?)?.toInt() ?? 999,
      minOrderQuantity: (json['minOrderQuantity'] as num?)?.toInt() ?? 1,
      isActive: (json['isActive'] as bool?) ?? true,
      isFeatured: (json['isFeatured'] as bool?) ?? false,
      priceTiers: tiersRaw?.map((t) => PriceTier.fromJson(t as Map<String, dynamic>)).toList() ?? [],
    );
  }
}
