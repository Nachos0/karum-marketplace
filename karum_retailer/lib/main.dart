import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/config/runtime_config.dart';
import 'core/network/api_client.dart';
import 'providers/cart_provider.dart';
import 'providers/realtime_providers.dart';
import 'theme.dart';
import 'widgets/bottom_nav.dart';

import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/home_screen.dart';
import 'screens/search_screen.dart';
import 'screens/categories_screen.dart';
import 'screens/merchants_screen.dart';
import 'screens/merchant_screen.dart';
import 'screens/product_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/checkout_screen.dart';
import 'screens/confirm_order_screen.dart';
import 'screens/success_screen.dart';
import 'screens/orders_screen.dart';
import 'screens/order_detail_screen.dart';
import 'screens/account_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/edit_profile_screen.dart';
import 'screens/addresses_screen.dart';
import 'screens/help_screen.dart';
import 'screens/support_ticket_chat_screen.dart';
import 'screens/reorder_insights_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  String? configError;
  try {
    RuntimeConfig.validateOrThrow();
  } catch (e) {
    configError = e.toString();
  }
  runApp(
    ProviderScope(
      child: configError == null
          ? const KarumApp()
          : _FatalConfigApp(message: configError),
    ),
  );
}

Page<dynamic> _slide(BuildContext ctx, GoRouterState state, Widget child) =>
    CustomTransitionPage(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 320),
      reverseTransitionDuration: const Duration(milliseconds: 280),
      transitionsBuilder: (_, anim, secondAnim, c) {
        final slide = Tween<Offset>(
          begin: const Offset(-1, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic));
        return SlideTransition(position: slide, child: c);
      },
    );

final _router = GoRouter(
  initialLocation: '/login',
  redirect: (context, state) async {
    final token = await readToken();
    final isAuth = token != null && token.isNotEmpty;
    final onLogin = state.matchedLocation == '/login';
    final onRegister = state.matchedLocation == '/register';
    if (!isAuth && !(onLogin || onRegister)) return '/login';
    if (isAuth && onLogin) return '/home';
    // Allow authenticated users to stay on /register for onboarding completion.
    if (isAuth && onRegister) return null;
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
    GoRoute(
      path: '/register',
      builder: (_, s) =>
          RegisterScreen(phone: s.uri.queryParameters['phone'] ?? ''),
    ),
    GoRoute(
      path: '/success',
      builder: (_, s) =>
          SuccessScreen(orderId: s.uri.queryParameters['id'] ?? ''),
    ),
    GoRoute(
      path: '/confirm-order/:mid',
      pageBuilder: (ctx, s) => _slide(
        ctx,
        s,
        ConfirmOrderScreen(
          merchantId: s.pathParameters['mid'] ?? '',
          deliveryAddress: s.uri.queryParameters['deliveryAddress'],
        ),
      ),
    ),
    GoRoute(
      path: '/checkout/:mid',
      pageBuilder: (ctx, s) => _slide(
        ctx,
        s,
        CheckoutScreen(merchantId: s.pathParameters['mid'] ?? ''),
      ),
    ),
    GoRoute(
      path: '/product/:id',
      pageBuilder: (ctx, s) =>
          _slide(ctx, s, ProductScreen(productId: s.pathParameters['id']!)),
    ),
    GoRoute(
      path: '/merchant/:id',
      pageBuilder: (ctx, s) =>
          _slide(ctx, s, MerchantScreen(merchantId: s.pathParameters['id']!)),
    ),
    GoRoute(
      path: '/order/:id',
      pageBuilder: (ctx, s) =>
          _slide(ctx, s, OrderDetailScreen(orderId: s.pathParameters['id']!)),
    ),
    GoRoute(
      path: '/notifications',
      pageBuilder: (ctx, s) => _slide(ctx, s, const NotificationsScreen()),
    ),
    GoRoute(
      path: '/edit-profile',
      pageBuilder: (ctx, s) => _slide(ctx, s, const EditProfileScreen()),
    ),
    GoRoute(
      path: '/addresses',
      pageBuilder: (ctx, s) => _slide(ctx, s, const AddressesScreen()),
    ),
    GoRoute(
      path: '/help',
      pageBuilder: (ctx, s) => _slide(
        ctx,
        s,
        HelpScreen(
          orderId: s.uri.queryParameters['orderId'],
          orderNumber: s.uri.queryParameters['orderNumber'],
        ),
      ),
    ),
    GoRoute(
      path: '/support-ticket/:id',
      pageBuilder: (ctx, s) => _slide(
        ctx,
        s,
        SupportTicketChatScreen(ticketId: s.pathParameters['id'] ?? ''),
      ),
    ),
    GoRoute(
      path: '/reorder-insights',
      pageBuilder: (ctx, s) => _slide(ctx, s, const ReorderInsightsScreen()),
    ),
    ShellRoute(
      builder: (_, state, child) =>
          ScaffoldWithNav(child: child, location: state.uri.path),
      routes: [
        GoRoute(path: '/home', builder: (_, __) => const HomeScreen()),
        GoRoute(path: '/search', builder: (_, __) => const SearchScreen()),
        GoRoute(
          path: '/categories',
          builder: (_, s) =>
              CategoriesScreen(initialCatId: s.uri.queryParameters['cat']),
        ),
        GoRoute(path: '/cart', builder: (_, __) => const CartScreen()),
        GoRoute(path: '/account', builder: (_, __) => const AccountScreen()),
        GoRoute(path: '/orders', builder: (_, __) => const OrdersScreen()),
        GoRoute(
          path: '/merchants',
          builder: (_, __) => const MerchantsScreen(),
        ),
      ],
    ),
  ],
);

class KarumApp extends ConsumerWidget {
  const KarumApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(realtimeBootstrapProvider);
    return MaterialApp.router(
      title: 'كارم',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      routerConfig: _router,
      locale: const Locale('ar'),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
    );
  }
}

class ScaffoldWithNav extends ConsumerWidget {
  final Widget child;
  final String location;
  const ScaffoldWithNav({
    super.key,
    required this.child,
    required this.location,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartCount = ref.watch(cartProvider.select((s) => s.totalCount));
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: child,
      bottomNavigationBar: KarumBottomNav(
        location: location,
        cartCount: cartCount,
      ),
    );
  }
}

class _FatalConfigApp extends StatelessWidget {
  final String message;
  const _FatalConfigApp({required this.message});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFFF4F1EC),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Configuration error:\n$message',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
