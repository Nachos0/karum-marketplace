class Product {
  final String id;
  final String merchantId;
  final String merchantName;
  final String name;
  final String description;
  final double basePriceUSD;
  final String category;
  final String imageUrl;
  final int stockQuantity;

  Product({
    required this.id,
    required this.merchantId,
    this.merchantName = '',
    required this.name,
    required this.description,
    required this.basePriceUSD,
    required this.category,
    required this.imageUrl,
    this.stockQuantity = 999,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: (json['id'] ?? '').toString(),
      merchantId: (json['merchantId'] ?? '').toString(),
      merchantName: (json['merchantName'] ?? '').toString(),
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      basePriceUSD: (json['basePriceUSD'] as num?)?.toDouble() ?? 0.0,
      category: json['category'] ?? 'عام',
      imageUrl: json['imageUrl'] ?? '',
      stockQuantity: (json['stockQuantity'] as num?)?.toInt() ?? 999,
    );
  }
}
