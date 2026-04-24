import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/services/api_service.dart';
import '../../core/models/local_cart_item.dart';
import '../cart/cart_provider.dart';

final _favoritesProvider = FutureProvider<List<dynamic>>((ref) async {
  final res = await ApiService.get('/favorites');
  final data = res['data'];
  return data is List ? data : [];
});

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favAsync = ref.watch(_favoritesProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text('المفضلة', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Color(0xFFB87333)),
      ),
      body: favAsync.when(
        data: (favorites) {
          if (favorites.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.favorite_outline, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text('لا توجد منتجات مفضلة', style: TextStyle(fontSize: 18, color: Colors.grey, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Text('اضغط ❤️ على أي منتج لإضافته', style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          return RefreshIndicator(
            color: const Color(0xFFB87333),
            onRefresh: () async => ref.invalidate(_favoritesProvider),
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.72,
              ),
              itemCount: favorites.length,
              itemBuilder: (_, i) => _FavoriteCard(item: favorites[i] as Map<String, dynamic>, ref: ref),
            ),
          );
        },
        loading: () => _FavoritesSkeleton(),
        error: (e, _) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.wifi_off, size: 60, color: Colors.grey),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => ref.invalidate(_favoritesProvider),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFB87333)),
                child: const Text('إعادة المحاولة', style: TextStyle(color: Colors.white)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FavoriteCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final WidgetRef ref;
  const _FavoriteCard({required this.item, required this.ref});

  @override
  Widget build(BuildContext context) {
    final productId = item['productId']?.toString() ?? '';
    final nameAr = item['nameAr'] ?? item['productName'] ?? '';
    final price = (item['basePriceIQD'] as num?)?.toDouble() ?? 0;
    final imageUrl = item['imageUrl'] ?? '';
    final unit = item['unit'] ?? 'حبة';
    final merchantId = item['merchantId']?.toString() ?? '';
    final merchantName = item['merchantName'] ?? '';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Image + remove button
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: imageUrl.isNotEmpty
                    ? Image.network(imageUrl, height: 120, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(height: 120, color: Colors.grey[100],
                            child: const Icon(Icons.image_not_supported, color: Colors.grey)))
                    : Container(height: 120, color: Colors.grey[100],
                        child: const Icon(Icons.shopping_bag_outlined, color: Colors.grey, size: 40)),
              ),
              Positioned(
                top: 6, left: 6,
                child: GestureDetector(
                  onTap: () => _removeFavorite(context, productId),
                  child: Container(
                    width: 30, height: 30,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.favorite, color: Colors.red, size: 16),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nameAr, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                const SizedBox(height: 4),
                Text('${price.toStringAsFixed(0)} د.ع / $unit',
                    style: const TextStyle(color: Color(0xFFB87333), fontWeight: FontWeight.bold, fontSize: 12)),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 30,
                  child: ElevatedButton(
                    onPressed: () {
                      HapticFeedback.mediumImpact();
                      ref.read(cartProvider.notifier).addItem(LocalCartItem(
                        productId: productId,
                        name: nameAr,
                        basePriceUSD: price,
                        merchantId: merchantId,
                        merchantName: merchantName,
                        unit: unit,
                        quantity: 1,
                      ));
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                        content: Text('تم الإضافة للسلة'),
                        backgroundColor: Color(0xFFB87333),
                        duration: Duration(seconds: 1),
                      ));
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFB87333),
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      elevation: 0,
                    ),
                    child: const Text('أضف للسلة', style: TextStyle(fontSize: 11)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _removeFavorite(BuildContext context, String productId) async {
    try {
      await ApiService.delete('/favorites/$productId');
      ref.invalidate(_favoritesProvider);
    } catch (_) {}
  }
}

class _FavoritesSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: GridView.builder(
        padding: const EdgeInsets.all(16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, childAspectRatio: 0.72,
        ),
        itemCount: 6,
        itemBuilder: (_, __) => Container(
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}
