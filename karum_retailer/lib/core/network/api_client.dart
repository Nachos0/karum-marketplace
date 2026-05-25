import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

// Storage key for the JWT token
const _kTokenKey = 'karum_jwt';

final _secureStorage = FlutterSecureStorage(
  aOptions: AndroidOptions(encryptedSharedPreferences: true),
);

// ── Singleton Dio instance ────────────────────────────────────────
final apiClient = _buildClient();

Dio _buildClient() {
  final dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  dio.interceptors.add(_AuthInterceptor());

  return dio;
}

// ── Token helpers (used by auth feature) ─────────────────────────
Future<void> saveToken(String token) =>
    _secureStorage.write(key: _kTokenKey, value: token);

Future<String?> readToken() => _secureStorage.read(key: _kTokenKey);

Future<void> deleteToken() => _secureStorage.delete(key: _kTokenKey);

// ── Auth interceptor — injects Bearer token on every request ─────
class _AuthInterceptor extends Interceptor {
  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await readToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    // Surface cleaner error messages upstream
    handler.next(err);
  }
}

// ── Typed helpers used by repositories ───────────────────────────

/// GET and return raw decoded JSON map.
Future<Map<String, dynamic>> apiGet(
  String url, {
  Map<String, dynamic>? params,
  Map<String, dynamic>? headers,
}) async {
  final res = await apiClient.get<Map<String, dynamic>>(
    url,
    queryParameters: params,
    options: headers == null ? null : Options(headers: headers),
  );
  return res.data ?? {};
}

/// POST and return raw decoded JSON map.
Future<Map<String, dynamic>> apiPost(
  String url, {
  dynamic body,
  Map<String, dynamic>? headers,
}) async {
  final res = await apiClient.post<Map<String, dynamic>>(
    url,
    data: body,
    options: headers == null ? null : Options(headers: headers),
  );
  return res.data ?? {};
}

/// PATCH and return raw decoded JSON map.
Future<Map<String, dynamic>> apiPatch(
  String url, {
  dynamic body,
  Map<String, dynamic>? headers,
}) async {
  final res = await apiClient.patch<Map<String, dynamic>>(
    url,
    data: body,
    options: headers == null ? null : Options(headers: headers),
  );
  return res.data ?? {};
}

/// DELETE and return raw decoded JSON map.
Future<Map<String, dynamic>> apiDelete(
  String url, {
  Map<String, dynamic>? headers,
}) async {
  final res = await apiClient.delete<Map<String, dynamic>>(
    url,
    options: headers == null ? null : Options(headers: headers),
  );
  return res.data ?? {};
}
