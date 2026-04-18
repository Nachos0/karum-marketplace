import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/api_service.dart';

final apiServiceProvider = Provider<ApiService>((ref) => ApiService());

final catalogProvider = FutureProvider<List<dynamic>>((ref) async {
  return ref.read(apiServiceProvider).fetchCatalog();
});
