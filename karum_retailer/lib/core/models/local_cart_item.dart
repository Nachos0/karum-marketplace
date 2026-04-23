import 'package:hive/hive.dart';

part 'local_cart_item.g.dart';

@HiveType(typeId: 0)
class LocalCartItem {
  @HiveField(0)
  final String productId;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final double basePriceUSD; // field name kept for Hive compat; stores IQD value

  @HiveField(3)
  final String merchantId;

  @HiveField(4)
  int quantity;

  @HiveField(5)
  final String merchantName;

  @HiveField(6)
  final String imageUrl;

  @HiveField(7)
  final String unit;

  LocalCartItem({
    required this.productId,
    required this.name,
    required this.basePriceUSD, // actually IQD — named this for Hive backward compat
    required this.merchantId,
    required this.quantity,
    this.merchantName = '',
    this.imageUrl = '',
    this.unit = 'حبة',
  });

  double get priceIQD => basePriceUSD;
}
