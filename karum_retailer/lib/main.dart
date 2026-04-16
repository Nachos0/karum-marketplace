import 'package:flutter/material.dart';
import 'core/routing/app_router.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const KarumRetailerApp());
}

class KarumRetailerApp extends StatelessWidget {
  const KarumRetailerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Kārum Retailer',
      routerConfig: AppRouter.router,
    );
  }
}
