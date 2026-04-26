class MerchantModel {
  final String id;
  final String storeName;
  final String? logoUrl;
  final String? bannerUrl;
  final String city;
  final double minimumOrderValueIQD;
  final String verificationStatus;
  final double rating;
  final int deliveryDays;
  final int paymentTermsDays;
  final String? taglineEn;
  final String? taglineAr;
  final bool featured;
  final int productsCount;
  final String color; // hex string from backend or generated

  const MerchantModel({
    required this.id,
    required this.storeName,
    this.logoUrl,
    this.bannerUrl,
    required this.city,
    required this.minimumOrderValueIQD,
    required this.verificationStatus,
    this.rating = 0,
    this.deliveryDays = 2,
    this.paymentTermsDays = 30,
    this.taglineEn,
    this.taglineAr,
    this.featured = false,
    this.productsCount = 0,
    this.color = '#B7834D',
  });

  bool get isVerified => verificationStatus == 'Verified' || verificationStatus == 'Premium';

  factory MerchantModel.fromJson(Map<String, dynamic> j) => MerchantModel(
    id: j['id']?.toString() ?? '',
    storeName: j['storeName'] ?? '',
    logoUrl: j['logoUrl'],
    bannerUrl: j['bannerUrl'],
    city: j['city'] ?? 'Basra',
    minimumOrderValueIQD: (j['minimumOrderValueIQD'] ?? 0).toDouble(),
    verificationStatus: j['verificationStatus'] ?? 'Unverified',
    rating: (j['rating'] ?? 4.5).toDouble(),
    deliveryDays: j['deliveryDays'] ?? 2,
    paymentTermsDays: j['paymentTermsDays'] ?? 30,
    taglineEn: j['taglineEn'],
    taglineAr: j['taglineAr'],
    featured: j['featured'] ?? false,
    productsCount: j['productsCount'] ?? 0,
    color: j['color'] ?? '#B7834D',
  );
}
