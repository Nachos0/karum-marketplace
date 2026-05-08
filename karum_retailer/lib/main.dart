import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'theme/app_theme.dart';
import 'theme/app_colors.dart';
import 'core/providers/app_providers.dart';
import 'features/auth/auth_screen.dart';
import 'features/home/home_screen.dart';
import 'features/search/search_screen.dart';
import 'features/cart/cart_screen.dart';
import 'features/orders/orders_screen.dart';
import 'features/profile/profile_screen.dart';
import 'core/widgets/karum_widgets.dart';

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
    final lang = ref.watch(languageProvider);
    final isArabic = lang == 'ar';
    final auth = ref.watch(authProvider);

    return MaterialApp(
      title: 'Kārum',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(isArabic: isArabic),
      locale: Locale(lang),
      builder: (context, child) => Directionality(
        textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
        child: child!,
      ),
      home: auth == null ? const AuthScreen() : const MainShell(),
    );
  }
}

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  static const _screens = [
    HomeScreen(),
    SearchScreen(),
    CartScreen(),
    OrdersScreen(),
    ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(languageProvider);
    final tab = ref.watch(tabIndexProvider);
    final cartCount = ref.watch(cartProvider.select((m) => m.values.fold(0, (s, i) => s + i.quantity)));
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: IndexedStack(index: tab, children: _screens),
      bottomNavigationBar: KarumBottomNav(
        activeIndex: tab,
        lang: lang,
        cartCount: cartCount,
        onTap: (i) => ref.read(tabIndexProvider.notifier).state = i,
      ),
    );
  }
}
