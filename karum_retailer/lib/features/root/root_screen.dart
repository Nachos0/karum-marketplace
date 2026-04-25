import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../constants/app_strings.dart';
import '../../theme/app_colors.dart';
import '../home/home_screen.dart';
import '../search/search_screen.dart';
import '../cart/cart_screen.dart';
import '../orders/orders_screen.dart';
import '../profile/profile_screen.dart';
import '../cart/cart_provider.dart';

final rootNavProvider = StateProvider<int>((ref) => 0);

class RootScreen extends ConsumerWidget {
  const RootScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(rootNavProvider);
    final cartState = ref.watch(cartProvider);
    final totalCartItems = cartState.values
        .expand((items) => items)
        .fold(0, (sum, item) => sum + item.quantity);

    const screens = [
      HomeScreen(),
      SearchScreen(),
      CartScreen(),
      OrdersScreen(),
      ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: currentIndex, children: screens),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: currentIndex,
        onTap: (i) => ref.read(rootNavProvider.notifier).state = i,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.home_outlined),
            activeIcon: const Icon(Icons.home_rounded),
            label: AppStrings.navHome,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.grid_view_outlined),
            activeIcon: const Icon(Icons.grid_view_rounded),
            label: AppStrings.navBrowse,
          ),
          BottomNavigationBarItem(
            icon: _CartIcon(count: totalCartItems, active: false),
            activeIcon: _CartIcon(count: totalCartItems, active: true),
            label: AppStrings.navCart,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.receipt_long_outlined),
            activeIcon: const Icon(Icons.receipt_long_rounded),
            label: AppStrings.navOrders,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.person_outline_rounded),
            activeIcon: const Icon(Icons.person_rounded),
            label: AppStrings.navProfile,
          ),
        ],
      ),
    );
  }
}

// ─── Cart icon with spring bounce badge ──────────────────────────────────────

class _CartIcon extends StatefulWidget {
  final int count;
  final bool active;
  const _CartIcon({required this.count, required this.active});

  @override
  State<_CartIcon> createState() => _CartIconState();
}

class _CartIconState extends State<_CartIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;
  int _prevCount = 0;

  @override
  void initState() {
    super.initState();
    _prevCount = widget.count;
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _scale = Tween<double>(begin: 1.0, end: 1.0).animate(_ctrl);
  }

  @override
  void didUpdateWidget(_CartIcon old) {
    super.didUpdateWidget(old);
    if (widget.count != _prevCount && widget.count > 0) {
      _scale = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut),
      );
      _ctrl.forward(from: 0);
    }
    _prevCount = widget.count;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(widget.active
            ? Icons.shopping_basket_rounded
            : Icons.shopping_basket_outlined),
        if (widget.count > 0)
          Positioned(
            right: -4,
            top: -4,
            child: ScaleTransition(
              scale: _scale,
              child: Container(
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: AppColors.copper,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  widget.count > 99 ? '99+' : '${widget.count}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
