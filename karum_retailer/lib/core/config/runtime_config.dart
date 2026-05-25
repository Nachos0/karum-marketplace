import 'package:flutter/foundation.dart';

abstract final class RuntimeConfig {
  static const String _apiUrlFromEnv = String.fromEnvironment(
    'API_URL',
    defaultValue: '',
  );
  static const bool _demoFlag = bool.fromEnvironment(
    'DEMO_MODE',
    defaultValue: false,
  );

  static bool get isDemoMode => !kReleaseMode && _demoFlag;

  static String get apiBaseUrl {
    final configured = _apiUrlFromEnv.trim();
    if (configured.isNotEmpty) {
      return configured;
    }
    if (kReleaseMode) {
      throw StateError(
        'Missing required API_URL for production. '
        'Build with --dart-define=API_URL=https://your-api-host/api',
      );
    }
    return 'http://localhost:5092/api';
  }

  static void validateOrThrow() {
    final _ = apiBaseUrl;
  }
}
