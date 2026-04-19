import 'package:go_router/go_router.dart';
import '../../features/splash/splash_screen.dart';
import '../../features/update/force_update_screen.dart';
import '../../features/home/home_screen.dart';
import '../../features/root/root_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/signup_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/signup',
      builder: (context, state) => const SignupScreen(),
    ),
    GoRoute(
      path: '/update',
      builder: (context, state) => const ForceUpdateScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => const RootScreen(),
    ),
  ],
);
