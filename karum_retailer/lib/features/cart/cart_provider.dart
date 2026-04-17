import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/local_cart_item.dart';

class CartNotifier extends StateNotifier<Map<String, List<LocalCartItem>>> {
  CartNotifier() : super({});

  void addItem(LocalCartItem item) {
    if (item.quantity <= 0) return;

    final merchantId = item.merchantId;
    final currentMap = Map<String, List<LocalCartItem>>.from(state);

    if (!currentMap.containsKey(merchantId)) {
      currentMap[merchantId] = [];
    }

    final merchantItems = currentMap[merchantId]!;
    final index = merchantItems.indexWhere((i) => i.productId == item.productId);

    if (index >= 0) {
      // Create a new instance to ensure StateNotifier detects changes deep within the list
      // Though Riverpod detects state reassignment, copying object is safer.
      merchantItems[index] = LocalCartItem(
        productId: item.productId,
        name: item.name,
        basePriceUSD: item.basePriceUSD,
        merchantId: item.merchantId,
        quantity: merchantItems[index].quantity + item.quantity,
      );
    } else {
      merchantItems.add(item);
    }

    state = currentMap;
  }

  void removeItem(String merchantId, String productId) {
    final currentMap = Map<String, List<LocalCartItem>>.from(state);
    
    if (currentMap.containsKey(merchantId)) {
      final merchantItems = currentMap[merchantId]!;
      merchantItems.removeWhere((item) => item.productId == productId);
      
      if (merchantItems.isEmpty) {
        currentMap.remove(merchantId);
      }
      
      state = currentMap;
    }
  }

  void clearCartForMerchant(String merchantId) {
    final currentMap = Map<String, List<LocalCartItem>>.from(state);
    currentMap.remove(merchantId);
    state = currentMap;
  }

  double calculateTotalUSD(String merchantId) {
    if (!state.containsKey(merchantId)) return 0.0;
    
    final items = state[merchantId]!;
    return items.fold(0.0, (total, item) => total + (item.basePriceUSD * item.quantity));
  }
}

final cartProvider = StateNotifierProvider<CartNotifier, Map<String, List<LocalCartItem>>>(
  (ref) => CartNotifier(),
);
