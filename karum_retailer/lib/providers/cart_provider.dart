import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models.dart';

// Snapshot of product data stored in cart — no static lookup needed.
class CartItem {
  final String productId;
  int qty;
  // Denormalized product fields stored at add-time
  final String name;
  final String brand;
  final String unit;
  final String emoji;
  final int price;
  final String merchantId;
  final Color merchantColor;

  CartItem({
    required this.productId,
    required this.qty,
    required this.name,
    required this.brand,
    required this.unit,
    required this.emoji,
    required this.price,
    required this.merchantId,
    required this.merchantColor,
  });

  Product toProduct() => Product(
    id: productId, name: name, brand: brand, cat: '', merchant: merchantId,
    unit: unit, emoji: emoji, price: price, stock: 999, rating: 0,
    desc: '', sku: '', tiers: [],
  );
}

class CartGroup {
  final String merchantId;
  final String merchantName;
  final Color merchantColor;
  final int minOrder;
  final int deliveryFee;
  final int freeDeliveryAt;
  final String delivery;
  final List<CartItem> lines;
  final int subtotal;
  final int deliveryCost;
  final int tax;
  final int total;

  CartGroup({
    required this.merchantId,
    required this.merchantName,
    required this.merchantColor,
    required this.minOrder,
    required this.deliveryFee,
    required this.freeDeliveryAt,
    required this.delivery,
    required this.lines,
    required this.subtotal,
    required this.deliveryCost,
    required this.tax,
    required this.total,
  });

  // For backward compat with widgets that still use group.merchant
  Merchant get merchant => Merchant(
    id: merchantId, name: merchantName, short: merchantName,
    initial: merchantName.isNotEmpty ? merchantName.substring(0, 1) : '؟',
    city: '', rating: 0, reviews: 0, delivery: delivery,
    minOrder: minOrder, tags: [], verified: true, premier: false,
    deliveryFee: deliveryFee, freeDeliveryAt: freeDeliveryAt,
    color: merchantColor,
  );

  // group.lines as ({Product product, int qty}) for backward compat
  List<({Product product, int qty})> get productLines =>
      lines.map((i) => (product: i.toProduct(), qty: i.qty)).toList();
}

// Merchant metadata stored when user first adds a product from that merchant.
class _MerchantMeta {
  final String name;
  final Color color;
  final int minOrder;
  final int deliveryFee;
  final int freeDeliveryAt;
  final String delivery;
  const _MerchantMeta({
    required this.name, required this.color,
    required this.minOrder, required this.deliveryFee,
    required this.freeDeliveryAt, required this.delivery,
  });
}

class CartState {
  final List<CartItem> items;
  final Map<String, _MerchantMeta> _merchants;

  const CartState(this.items, [this._merchants = const {}]);

  int get totalCount => items.fold(0, (s, i) => s + i.qty);

  int getQty(String productId) {
    final found = items.where((i) => i.productId == productId);
    return found.isEmpty ? 0 : found.first.qty;
  }

  List<CartGroup> get groups {
    final byM = <String, List<CartItem>>{};
    for (final item in items) {
      byM.putIfAbsent(item.merchantId, () => []);
      byM[item.merchantId]!.add(item);
    }
    return byM.entries.map((entry) {
      final mId = entry.key;
      final lines = entry.value;
      final meta = _merchants[mId];
      final subtotal = lines.fold(0, (s, l) => s + l.price * l.qty);
      final freeAt = meta?.freeDeliveryAt ?? 0;
      final fee = meta?.deliveryFee ?? 0;
      final deliveryCost = (freeAt > 0 && subtotal >= freeAt) ? 0 : fee;
      final tax = (subtotal * 0.05).round();
      final total = subtotal + deliveryCost + tax;
      return CartGroup(
        merchantId: mId,
        merchantName: meta?.name ?? mId,
        merchantColor: meta?.color ?? const Color(0xFF14120F),
        minOrder: meta?.minOrder ?? 0,
        deliveryFee: fee,
        freeDeliveryAt: freeAt,
        delivery: meta?.delivery ?? '',
        lines: lines,
        subtotal: subtotal,
        deliveryCost: deliveryCost,
        tax: tax,
        total: total,
      );
    }).toList();
  }

  CartGroup? groupForMerchant(String merchantId) {
    try { return groups.firstWhere((g) => g.merchantId == merchantId); }
    catch (_) { return null; }
  }

  int get grandTotal => groups.fold(0, (s, g) => s + g.total);
}

class CartNotifier extends Notifier<CartState> {
  @override
  CartState build() => const CartState([]);

  void addProduct(Product p, Merchant m) {
    final items = [...state.items];
    final idx = items.indexWhere((i) => i.productId == p.id);
    if (idx >= 0) {
      items[idx].qty++;
    } else {
      items.add(CartItem(
        productId: p.id, qty: 1,
        name: p.name, brand: p.brand, unit: p.unit,
        emoji: p.emoji, price: p.price,
        merchantId: m.id, merchantColor: m.color,
      ));
    }
    final merchants = Map<String, _MerchantMeta>.from(state._merchants);
    merchants[m.id] = _MerchantMeta(
      name: m.short, color: m.color, minOrder: m.minOrder,
      deliveryFee: m.deliveryFee, freeDeliveryAt: m.freeDeliveryAt,
      delivery: m.delivery,
    );
    state = CartState(items, merchants);
  }

  // Legacy: add by product+merchant objects (used from item cards that already have both)
  void addToCart(String productId) {
    // No-op if called without product data — callers should use addProduct().
    // Kept to avoid breaking build; item_card.dart is updated to use addProduct().
  }

  void setQty(String productId, int qty) {
    final items = [...state.items];
    if (qty <= 0) {
      items.removeWhere((i) => i.productId == productId);
    } else {
      final idx = items.indexWhere((i) => i.productId == productId);
      if (idx >= 0) {
        items[idx].qty = qty;
      }
    }
    state = CartState(items, state._merchants);
  }

  void clearMerchantItems(String merchantId) {
    final items = state.items.where((i) => i.merchantId != merchantId).toList();
    final merchants = Map<String, _MerchantMeta>.from(state._merchants)..remove(merchantId);
    state = CartState(items, merchants);
  }

  void clearItems(List<String> productIds) {
    final items = state.items.where((i) => !productIds.contains(i.productId)).toList();
    state = CartState(items, state._merchants);
  }

  // Used by order-detail reorder: add items without a full Merchant object.
  void addFromOrderItem({
    required String productId, required String productName,
    required String unit, required int unitPrice,
    required int qty, required String merchantId, required String merchantName,
  }) {
    final items = [...state.items];
    final idx = items.indexWhere((i) => i.productId == productId);
    if (idx >= 0) {
      items[idx].qty += qty;
    } else {
      items.add(CartItem(
        productId: productId, qty: qty,
        name: productName, brand: merchantName, unit: unit,
        emoji: '📦', price: unitPrice,
        merchantId: merchantId, merchantColor: const Color(0xFF14120F),
      ));
    }
    final merchants = Map<String, _MerchantMeta>.from(state._merchants);
    if (!merchants.containsKey(merchantId)) {
      merchants[merchantId] = _MerchantMeta(
        name: merchantName, color: const Color(0xFF14120F),
        minOrder: 0, deliveryFee: 0, freeDeliveryAt: 0, delivery: '',
      );
    }
    state = CartState(items, merchants);
  }
}

final cartProvider = NotifierProvider<CartNotifier, CartState>(CartNotifier.new);
