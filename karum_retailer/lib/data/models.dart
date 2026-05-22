import 'package:flutter/material.dart';

class Category {
  final String id;
  final String name;
  final String emoji;
  final Color tint;
  final Color fg;
  final int count;

  const Category({
    required this.id,
    required this.name,
    required this.emoji,
    required this.tint,
    required this.fg,
    required this.count,
  });
}

class Merchant {
  final String id;
  final String name;
  final String short;
  final String initial;
  final String city;
  final double rating;
  final int reviews;
  final String delivery;
  final int minOrder;
  final List<String> tags;
  final bool verified;
  final bool premier;
  final int deliveryFee;
  final int freeDeliveryAt;
  final Color color;

  const Merchant({
    required this.id,
    required this.name,
    required this.short,
    required this.initial,
    required this.city,
    required this.rating,
    required this.reviews,
    required this.delivery,
    required this.minOrder,
    required this.tags,
    required this.verified,
    required this.premier,
    required this.deliveryFee,
    required this.freeDeliveryAt,
    required this.color,
  });
}

class PriceTier {
  final String qty;
  final int price;
  final bool best;

  const PriceTier({required this.qty, required this.price, this.best = false});
}

class Product {
  final String id;
  final String name;
  final String brand;
  final String cat;
  final String merchant;
  final String unit;
  final String emoji;
  final int price;
  final int? was;
  final int? discount;
  final int stock;
  final bool hot;
  final bool isNew;
  final double rating;
  final String desc;
  final String sku;
  final List<PriceTier> tiers;

  const Product({
    required this.id,
    required this.name,
    required this.brand,
    required this.cat,
    required this.merchant,
    required this.unit,
    required this.emoji,
    required this.price,
    this.was,
    this.discount,
    required this.stock,
    this.hot = false,
    this.isNew = false,
    required this.rating,
    required this.desc,
    required this.sku,
    required this.tiers,
  });
}

class HeroBanner {
  final String id;
  final String eyebrow;
  final String title;
  final String sub;
  final String cta;
  final List<Color> gradientColors;
  final String icon;

  const HeroBanner({
    required this.id,
    required this.eyebrow,
    required this.title,
    required this.sub,
    required this.cta,
    required this.gradientColors,
    required this.icon,
  });
}

enum OrderStatus { ontheway, preparing, pending, delivered, cancelled }

class OrderProduct {
  final String productId;
  final int qty;
  final int lineTotal;

  const OrderProduct({
    required this.productId,
    required this.qty,
    required this.lineTotal,
  });
}

class Order {
  final String id;
  final String merchant;
  final int items;
  final int total;
  final OrderStatus status;
  final String statusLabel;
  final String date;
  final List<OrderProduct> products;

  const Order({
    required this.id,
    required this.merchant,
    required this.items,
    required this.total,
    required this.status,
    required this.statusLabel,
    required this.date,
    required this.products,
  });
}

class User {
  final String shopName;
  final String ownerName;
  final String phone;
  final String city;
  final String address;
  final int creditLimit;
  final int creditUsed;
  final int totalOrders;
  final int totalSaved;
  final int loyaltyPoints;
  final String tier;

  const User({
    required this.shopName,
    required this.ownerName,
    required this.phone,
    required this.city,
    required this.address,
    required this.creditLimit,
    required this.creditUsed,
    required this.totalOrders,
    required this.totalSaved,
    required this.loyaltyPoints,
    required this.tier,
  });
}
