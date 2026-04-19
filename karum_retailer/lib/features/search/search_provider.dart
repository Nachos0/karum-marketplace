import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../products/product_provider.dart';
import '../products/product_model.dart';
import '../products/category_provider.dart';

final searchQueryProvider = StateProvider<String>((ref) => '');

// Master search filter observing the text field query
final searchResultsProvider = Provider<AsyncValue<List<Product>>>((ref) {
  final productState = ref.watch(productsProvider);
  final query = ref.watch(searchQueryProvider).toLowerCase();
  
  // also respect selected quick-category inside search
  final selectedCategory = ref.watch(selectedCategoryProvider);

  return productState.whenData((products) {
    var results = products;
    
    if (selectedCategory != null) {
      results = results.where((p) => p.category == selectedCategory).toList();
    }
    
    if (query.isNotEmpty) {
      results = results.where((p) => 
        p.name.toLowerCase().contains(query) || 
        p.category.toLowerCase().contains(query)
      ).toList();
    }
    
    return results;
  });
});
