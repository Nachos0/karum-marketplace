import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/local_cart_item.dart';

class CartNotifier extends StateNotifier<Map<String, List<LocalCartItem>>> {
  CartNotifier() : super({});

  void addItem(LocalCartItem item) {
    if (item.quantity <= 0) return;
    final currentMap = Map<String, List<LocalCartItem>>.from(state);
    currentMap.putIfAbsent(item.merchantId, () => []);
    final merchantItems = currentMap[item.merchantId]!;
    final idx = merchantItems.indexWhere((i) => i.productId == item.productId);
    if (idx >= 0) {
      merchantItems[idx] = LocalCartItem(
        productId: item.productId,
        name: item.name,
        basePriceUSD: item.basePriceUSD,
        merchantId: item.merchantId,
        merchantName: item.merchantName,
        imageUrl: item.imageUrl,
        unit: item.unit,
        quantity: merchantItems[idx].quantity + item.quantity,
      );
    } else {
      merchantItems.add(item);
    }
    state = currentMap;
  }

  void decrementItem(String merchantId, String productId) {
    final currentMap = Map<String, List<LocalCartItem>>.from(state);
    if (!currentMap.containsKey(merchantId)) return;
    final idx = currentMap[merchantId]!.indexWhere((i) => i.productId == productId);
    if (idx < 0) return;
    final item = currentMap[merchantId]![idx];
    if (item.quantity <= 1) {
      currentMap[merchantId]!.removeAt(idx);
      if (currentMap[merchantId]!.isEmpty) currentMap.remove(merchantId);
    } else {
      currentMap[merchantId]![idx] = LocalCartItem(
        productId: item.productId,
        name: item.name,
        basePriceUSD: item.basePriceUSD,
        merchantId: item.merchantId,
        merchantName: item.merchantName,
        imageUrl: item.imageUrl,
        unit: item.unit,
        quantity: item.quantity - 1,
      );
    }
    state = currentMap;
  }

  void removeItem(String merchantId, String productId) {
    final currentMap = Map<String, List<LocalCartItem>>.from(state);
    if (currentMap.containsKey(merchantId)) {
      currentMap[merchantId]!.removeWhere((i) => i.productId == productId);
      if (currentMap[merchantId]!.isEmpty) currentMap.remove(merchantId);
      state = currentMap;
    }
  }

  void clearCartForMerchant(String merchantId) {
    final currentMap = Map<String, List<LocalCartItem>>.from(state);
    currentMap.remove(merchantId);
    state = currentMap;
  }

  double calculateTotalIQD(String merchantId) {
    if (!state.containsKey(merchantId)) return 0.0;
    return state[merchantId]!.fold(0.0, (t, i) => t + (i.priceIQD * i.quantity));
  }
}

final cartProvider = StateNotifierProvider<CartNotifier, Map<String, List<LocalCartItem>>>(
  (ref) => CartNotifier(),
);
