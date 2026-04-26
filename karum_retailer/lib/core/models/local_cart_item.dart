import 'product_model.dart';

class LocalCartItem {
  final ProductModel product;
  int quantity;

  LocalCartItem({required this.product, required this.quantity});

  double get subtotal => product.effectivePrice * quantity;
}

class CartGroup {
  final String merchantId;
  final String merchantName;
  final String? merchantLogoUrl;
  final String? merchantColor;
  final List<LocalCartItem> items;
  final double minimumOrderIQD;

  const CartGroup({
    required this.merchantId,
    required this.merchantName,
    this.merchantLogoUrl,
    this.merchantColor,
    required this.items,
    required this.minimumOrderIQD,
  });

  double get total => items.fold(0, (s, i) => s + i.subtotal);
  int get itemCount => items.fold(0, (s, i) => s + i.quantity);
  bool get meetsMinimum => total >= minimumOrderIQD;
}
