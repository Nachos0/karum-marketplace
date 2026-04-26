class PriceTier {
  final int minQuantity;
  final double priceIQD;
  const PriceTier({required this.minQuantity, required this.priceIQD});

  factory PriceTier.fromJson(Map<String, dynamic> j) => PriceTier(
    minQuantity: j['minQuantity'] ?? 1,
    priceIQD: (j['priceIQD'] ?? 0).toDouble(),
  );
}

class ProductModel {
  final String id;
  final String merchantId;
  final String nameAr;
  final String? nameEn;
  final String category;
  final String? imageUrl;
  final double basePriceIQD;
  final double basePriceUSD;
  final String unit;
  final int stockQuantity;
  final int minOrderQuantity;
  final bool isActive;
  final bool isFeatured;
  final List<PriceTier> priceTiers;
  final String? description;
  final String? sku;
  final int? discount; // percent
  final bool isNew;
  final String? merchantName;
  final String? merchantLogoUrl;
  final String? merchantColor;

  const ProductModel({
    required this.id,
    required this.merchantId,
    required this.nameAr,
    this.nameEn,
    required this.category,
    this.imageUrl,
    required this.basePriceIQD,
    this.basePriceUSD = 0,
    required this.unit,
    required this.stockQuantity,
    this.minOrderQuantity = 1,
    this.isActive = true,
    this.isFeatured = false,
    this.priceTiers = const [],
    this.description,
    this.sku,
    this.discount,
    this.isNew = false,
    this.merchantName,
    this.merchantLogoUrl,
    this.merchantColor,
  });

  bool get inStock => stockQuantity > 0;
  double get effectivePrice => basePriceIQD > 0 ? basePriceIQD : basePriceUSD * 1310;

  factory ProductModel.fromJson(Map<String, dynamic> j) => ProductModel(
    id: j['id']?.toString() ?? '',
    merchantId: j['merchantId']?.toString() ?? '',
    nameAr: j['nameAr'] ?? '',
    nameEn: j['nameEn'],
    category: j['category'] ?? '',
    imageUrl: j['imageUrl'],
    basePriceIQD: (j['basePriceIQD'] ?? 0).toDouble(),
    basePriceUSD: (j['basePriceUSD'] ?? 0).toDouble(),
    unit: j['unit'] ?? 'Piece',
    stockQuantity: j['stockQuantity'] ?? 0,
    minOrderQuantity: j['minOrderQuantity'] ?? 1,
    isActive: j['isActive'] ?? true,
    isFeatured: j['isFeatured'] ?? false,
    priceTiers: (j['priceTiers'] as List?)?.map((t) => PriceTier.fromJson(t)).toList() ?? [],
    description: j['description'],
    sku: j['sku'],
    discount: j['discount'],
    isNew: j['isNew'] ?? false,
    merchantName: j['merchantName'],
    merchantLogoUrl: j['merchantLogoUrl'],
    merchantColor: j['merchantColor'],
  );
}
