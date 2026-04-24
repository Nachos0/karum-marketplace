import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import '../../core/services/api_service.dart';
import '../root/root_screen.dart';

final _savedListsProvider = FutureProvider<List<dynamic>>((ref) async {
  final res = await ApiService.get('/saved-lists');
  final data = res['data'];
  return data is List ? data : [];
});

class SavedListsScreen extends ConsumerWidget {
  const SavedListsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final listsAsync = ref.watch(_savedListsProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text('قوائمي', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Color(0xFFB87333)),
        actions: [
          IconButton(
            icon: const Icon(Icons.add, color: Color(0xFFB87333)),
            onPressed: () => _showCreateDialog(context, ref),
          ),
        ],
      ),
      body: listsAsync.when(
        data: (lists) {
          if (lists.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.list_alt_outlined, size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  const Text('لا توجد قوائم محفوظة', style: TextStyle(fontSize: 18, color: Colors.grey, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Text('أنشئ قائمة لحفظ طلباتك المتكررة', style: TextStyle(color: Colors.grey)),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: () => _showCreateDialog(context, ref),
                    icon: const Icon(Icons.add),
                    label: const Text('إنشاء قائمة'),
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFB87333), foregroundColor: Colors.white),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            color: const Color(0xFFB87333),
            onRefresh: () async => ref.invalidate(_savedListsProvider),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: lists.length,
              itemBuilder: (_, i) => _ListCard(list: lists[i] as Map<String, dynamic>, ref: ref),
            ),
          );
        },
        loading: () => _SavedListsSkeleton(),
        error: (e, _) => Center(
          child: ElevatedButton(
            onPressed: () => ref.invalidate(_savedListsProvider),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFB87333)),
            child: const Text('إعادة المحاولة', style: TextStyle(color: Colors.white)),
          ),
        ),
      ),
    );
  }

  void _showCreateDialog(BuildContext context, WidgetRef ref) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('قائمة جديدة', textAlign: TextAlign.right),
        content: TextField(
          controller: ctrl,
          textAlign: TextAlign.right,
          autofocus: true,
          decoration: const InputDecoration(hintText: 'مثال: طلب الأسبوع'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            onPressed: () async {
              if (ctrl.text.trim().isEmpty) return;
              Navigator.pop(context);
              try {
                await ApiService.post('/saved-lists', {'nameAr': ctrl.text.trim()});
                ref.invalidate(_savedListsProvider);
              } catch (_) {}
            },
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFB87333)),
            child: const Text('إنشاء', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _ListCard extends StatelessWidget {
  final Map<String, dynamic> list;
  final WidgetRef ref;
  const _ListCard({required this.list, required this.ref});

  @override
  Widget build(BuildContext context) {
    final id = list['id'];
    final nameAr = list['nameAr'] ?? '';
    final items = (list['items'] as List?) ?? [];
    final itemCount = items.length;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44, height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFB87333).withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.list_alt, color: Color(0xFFB87333), size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nameAr, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                      Text('$itemCount منتجات', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                    ],
                  ),
                ),
                // Delete
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                  onPressed: () => _delete(context, id),
                ),
              ],
            ),
          ),
          // Add to cart button
          if (itemCount > 0)
            Container(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: Color(0xFFF0F0F0))),
              ),
              child: TextButton.icon(
                onPressed: () => _addToCart(context, id),
                icon: const Icon(Icons.shopping_basket_outlined, size: 16, color: Color(0xFFB87333)),
                label: const Text('أضف الكل للسلة', style: TextStyle(color: Color(0xFFB87333), fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _delete(BuildContext context, dynamic id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف القائمة؟', textAlign: TextAlign.right),
        content: const Text('هل تريد حذف هذه القائمة؟', textAlign: TextAlign.right),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ApiService.delete('/saved-lists/$id');
      ref.invalidate(_savedListsProvider);
    } catch (_) {}
  }

  Future<void> _addToCart(BuildContext context, dynamic id) async {
    try {
      await ApiService.post('/saved-lists/$id/add-to-cart', {});
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('تم إضافة المنتجات للسلة'),
        backgroundColor: const Color(0xFFB87333),
        action: SnackBarAction(
          label: 'السلة',
          textColor: Colors.white,
          onPressed: () => ref.read(rootNavProvider.notifier).state = 2,
        ),
      ));
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))));
    }
  }
}

class _SavedListsSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: Colors.grey[300]!,
      highlightColor: Colors.grey[100]!,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: 4,
        itemBuilder: (_, __) => Container(
          margin: const EdgeInsets.only(bottom: 14),
          height: 90,
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
        ),
      ),
    );
  }
}
