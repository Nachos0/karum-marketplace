import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/services/update_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final UpdateService _updateService = UpdateService();

  @override
  void initState() {
    super.initState();
    _checkUpdate();
  }

  Future<void> _checkUpdate() async {
    bool isUpdateRequired = await _updateService.isUpdateRequired();
    if (mounted) {
      if (isUpdateRequired) {
        context.go('/update');
      } else {
        context.go('/home');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Kārum - Loading...'),
          ],
        ),
      ),
    );
  }
}
