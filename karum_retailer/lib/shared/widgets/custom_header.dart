import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../features/cart/cart_provider.dart';
import '../../features/cart/cart_screen.dart';
import '../../features/search/search_provider.dart';
import '../../features/root/root_screen.dart';

class CustomHeader extends ConsumerWidget implements PreferredSizeWidget {
  final bool showBackButton;

  const CustomHeader({super.key, this.showBackButton = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartState = ref.watch(cartProvider);
    final cartItemCount = cartState.values.fold<int>(0, (sum, items) => sum + items.fold<int>(0, (subSum, item) => subSum + item.quantity));

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            if (showBackButton)
              Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            // Prominent Search Input
            Expanded(
              child: Container(
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F6F8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextField(
                  readOnly: false,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (val) {
                    if (val.trim().isNotEmpty) {
                      ref.read(searchQueryProvider.notifier).state = val;
                      Navigator.of(context).popUntil((route) => route.isFirst);
                      ref.read(rootNavProvider.notifier).state = 1; // Tab 1 is Search
                    }
                  },
                  decoration: InputDecoration(
                    hintText: 'البحث عن متجر أو عنصر...',
                    prefixIcon: IconButton(
                      icon: const Icon(Icons.search, color: Colors.grey),
                      onPressed: () {
                         final val = ref.read(searchQueryProvider);
                         if (val.trim().isNotEmpty) {
                           Navigator.of(context).popUntil((route) => route.isFirst);
                           ref.read(rootNavProvider.notifier).state = 1;
                         }
                      },
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            // Shopping Cart Icon with Badge
            Stack(
              alignment: Alignment.topRight,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFB87333), // Copper
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: InkWell(
                    onTap: () {
                      Navigator.of(context).push(MaterialPageRoute(builder: (c) => const CartScreen()));
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(8.0),
                      child: Icon(Icons.shopping_basket, color: Colors.white),
                    ),
                  ),
                ),
                if (cartItemCount > 0)
                  Positioned(
                    top: -4,
                    right: -4,
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$cartItemCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(80);
}
