import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_colors.dart';
import 'core/providers/app_providers.dart';
import 'core/widgets/bottom_nav.dart';
import 'features/auth/auth_screen.dart';
import 'features/home/home_screen.dart';
import 'features/browse/presentation/screens/browse_screen.dart';
import 'features/search/search_screen.dart';
import 'features/cart/cart_screen.dart';
import 'features/cart/checkout_screen.dart';
import 'features/cart/order_success_screen.dart';
import 'features/orders/orders_screen.dart';
import 'features/orders/order_detail_screen.dart';
import 'features/product/product_screen.dart';
import 'features/notifications/notifications_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/profile/points_screen.dart';
import 'features/profile/settings_screen.dart';
import 'features/merchant/merchant_screen.dart';
import 'features/category/category_screen.dart';
import 'features/merchants/merchants_screen.dart';
import 'features/home/home_providers.dart' show CategoryItem;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));
  runApp(const ProviderScope(child: KarumApp()));
}

class KarumApp extends ConsumerWidget {
  const KarumApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);

    return MaterialApp(
      title: 'كارم',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child!,
      ),
      home: auth == null ? const AuthScreen() : const MainShell(),
      onGenerateRoute: _onGenerateRoute,
    );
  }

  static Route<dynamic>? _onGenerateRoute(RouteSettings settings) {
    final args =
        settings.arguments as Map<String, dynamic>? ?? {};

    Widget? page = switch (settings.name) {
      '/login' => const AuthScreen(),
      '/checkout' => const CheckoutScreen(),
      '/order-success' => OrderSuccessScreen(
          orderId: args['orderId'] as String?,
          orderCount: (args['orderCount'] as int?) ?? 1,
        ),
      '/orders' => const OrdersScreen(),
      '/order-detail' => OrderDetailScreen(
          orderId: args['orderId'] as String? ?? '',
        ),
      '/product' => ProductScreen(
          productId: args['productId'] as String? ?? '',
        ),
      '/merchant' => MerchantScreen(
          merchantId: args['merchantId'] as String? ?? '',
        ),
      '/notifications' => const NotificationsScreen(),
      '/points' => const PointsScreen(),
      '/settings' => const SettingsScreen(),
      '/referral' => const _PlaceholderScreen(title: 'الإحالات'),
      '/categories' => const BrowseScreen(),
      '/merchants' => const MerchantsScreen(),
      '/search' => const SearchScreen(),
      '/profile' => const ProfileScreen(),
      '/category' => CategoryProductsScreen(
          category: CategoryItem(
            id: args['categoryId'] as String? ?? '',
            nameAr: args['categoryName'] as String? ?? '',
            tint: '#F4F1EC',
            fg: '#14120F',
            count: 0,
          ),
        ),
      _ => null,
    };

    if (page == null) return null;

    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (context, animation, secondary) => page,
      transitionsBuilder: (context, animation, secondary, child) {
        const begin = Offset(-1.0, 0.0); // RTL: slide from left
        final tween = Tween(begin: begin, end: Offset.zero)
            .chain(CurveTween(curve: Curves.easeOutCubic));
        return SlideTransition(
          position: animation.drive(tween),
          child: child,
        );
      },
      transitionDuration: const Duration(milliseconds: 250),
    );
  }
}

// ── Main shell (bottom nav + IndexedStack) ────────────────────────────────────

class MainShell extends ConsumerWidget {
  const MainShell({super.key});

  static const _screens = <Widget>[
    HomeScreen(),
    BrowseScreen(),
    SearchScreen(),
    CartScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(tabIndexProvider);
    final cartCount = ref.watch(
      cartProvider.select((m) =>
          m.values.fold(0, (s, i) => s + i.quantity)),
    );

    return Scaffold(
      backgroundColor: AppColors.bg,
      body: IndexedStack(index: tab, children: _screens),
      bottomNavigationBar: KarumBottomNav(
        activeIndex: tab,
        cartBadge: cartCount,
        onTap: (i) => ref.read(tabIndexProvider.notifier).state = i,
      ),
    );
  }
}

// ── Placeholder for unbuilt screens ──────────────────────────────────────────

class _PlaceholderScreen extends StatelessWidget {
  final String title;
  const _PlaceholderScreen({required this.title});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_forward_ios_rounded,
              color: AppColors.ink, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(title),
      ),
      body: const SizedBox.shrink(),
    );
  }
}
