import 'package:hive/hive.dart';

part 'local_cart_item.g.dart';

@HiveType(typeId: 0)
class LocalCartItem {
  @HiveField(0)
  final String productId;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final double basePriceUSD;

  @HiveField(3)
  final String merchantId;

  @HiveField(4)
  int quantity;

  LocalCartItem({
    required this.productId,
    required this.name,
    required this.basePriceUSD,
    required this.merchantId,
    required this.quantity,
  });
}
