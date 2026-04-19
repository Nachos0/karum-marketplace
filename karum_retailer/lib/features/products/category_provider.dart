import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'product_provider.dart';

// Dynamically extract unique categories from actual database products
final categoryListProvider = Provider<List<String>>((ref) {
  final productState = ref.watch(productsProvider);
  return productState.maybeWhen(
    data: (products) => products.map((p) => p.category).toSet().toList(),
    orElse: () => [],
  );
});

// App-wide selected category state
final selectedCategoryProvider = StateProvider<String?>((ref) => null);

// Live product filter reacting to category selections
final filteredProductsProvider = Provider((ref) {
  final productState = ref.watch(productsProvider);
  final selectedCategory = ref.watch(selectedCategoryProvider);
  
  return productState.whenData((products) {
    if (selectedCategory == null) return products;
    return products.where((p) => p.category == selectedCategory).toList();
  });
});
