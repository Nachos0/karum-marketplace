import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class UserSession {
  final String id;
  final String email;
  final String fullName;
  final String photoUrl;
  final String role;
  final String token;
  final String phoneNumber;

  UserSession({
    required this.id,
    required this.email,
    required this.fullName,
    required this.photoUrl,
    required this.role,
    required this.token,
    this.phoneNumber = '',
  });
}

final authProvider =
    StateNotifierProvider<AuthNotifier, UserSession?>((ref) => AuthNotifier());

class AuthNotifier extends StateNotifier<UserSession?> {
  final String baseUrl = 'http://192.168.10.176:5091/api/auth';

  AuthNotifier() : super(null) {
    _loadSession();
  }

  Future<void> _loadSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    if (token != null) {
      state = UserSession(
        id: prefs.getString('user_id') ?? '',
        email: prefs.getString('user_email') ?? '',
        fullName: prefs.getString('user_name') ?? '',
        photoUrl: prefs.getString('user_photo') ?? '',
        role: prefs.getString('user_role') ?? '',
        token: token,
        phoneNumber: prefs.getString('user_phone') ?? '',
      );
    }
  }

  // ── OTP flow (PRIMARY) ────────────────────────────────────────────────────

  /// Sends an OTP to [phoneNumber]. Returns the dev code from MVP server
  /// (will be null in production once real SMS is wired).
  Future<String?> sendOtp(String phoneNumber) async {
    final res = await http.post(
      Uri.parse('$baseUrl/send-otp'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'phoneNumber': phoneNumber}),
    );
    if (res.statusCode != 200) {
      final body = jsonDecode(res.body);
      throw Exception(body['message'] ?? 'فشل إرسال الرمز');
    }
    final data = jsonDecode(res.body);
    // devCode is only present in MVP; will be null once SMS is live
    return data['devCode']?.toString();
  }

  /// Verifies the OTP entered by the user. On success, creates/logs-in the
  /// retailer and persists the JWT session.
  /// Returns true if the user is new (needs registration screen).
  Future<bool> verifyOtpCheckNew(String phoneNumber, String code) async {
    final res = await http.post(
      Uri.parse('$baseUrl/verify-otp'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'phoneNumber': phoneNumber, 'code': code}),
    );
    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      final isNewUser = data['isNewUser'] == true;
      if (!isNewUser) {
        await _saveAndEmitUser(res.body, phoneOverride: phoneNumber);
      }
      return isNewUser;
    }
    final b = jsonDecode(res.body);
    throw Exception(b['message'] ?? 'الرمز غير صحيح');
  }

  Future<bool> verifyOtp(
    String phoneNumber,
    String code, {
    String? fullName,
    String? storeName,
    String? zoneId,
    String? referralCode,
  }) async {
    final body = <String, dynamic>{
      'phoneNumber': phoneNumber,
      if (code.isNotEmpty) 'code': code,
      if (fullName != null) 'fullName': fullName,
      if (storeName != null) 'storeName': storeName,
      if (zoneId != null) 'neighborhoodZoneId': int.tryParse(zoneId) ?? 0,
      if (referralCode != null && referralCode.isNotEmpty) 'referralCode': referralCode,
    };
    final res = await http.post(
      Uri.parse('$baseUrl/verify-otp'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    if (res.statusCode == 200) {
      await _saveAndEmitUser(res.body, phoneOverride: phoneNumber);
      return true;
    }
    final b = jsonDecode(res.body);
    throw Exception(b['message'] ?? 'الرمز غير صحيح');
  }

  // ── Legacy email/password (kept as secondary) ─────────────────────────────

  Future<void> registerWithEmail(
      String email, String password, String name) async {
    final response = await http.post(
      Uri.parse('$baseUrl/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'Email': email, 'Password': password, 'FullName': name}),
    );
    if (response.statusCode == 200) {
      _saveAndEmitUser(response.body);
    } else {
      throw Exception(response.body);
    }
  }

  Future<void> loginWithEmail(String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'Email': email, 'Password': password}),
    );
    if (response.statusCode == 200) {
      _saveAndEmitUser(response.body);
    } else {
      throw Exception('بيانات الدخول غير صحيحة');
    }
  }

  Future<void> loginWithGoogle() async {
    final googleSignIn = GoogleSignIn(scopes: ['email']);
    final GoogleSignInAccount? account = await googleSignIn.signIn();
    if (account == null) return;
    final response = await http.post(
      Uri.parse('$baseUrl/google'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'Email': account.email,
        'FullName': account.displayName ?? '',
        'PhotoUrl': account.photoUrl ?? '',
      }),
    );
    if (response.statusCode == 200) _saveAndEmitUser(response.body);
  }

  // ── Shared ────────────────────────────────────────────────────────────────

  Future<void> _saveAndEmitUser(String responseBody,
      {String? phoneOverride}) async {
    final data = jsonDecode(responseBody);
    final userData = data['user'] as Map<String, dynamic>;
    final token =
        (data['token'] as String?) ?? 'dummy-jwt-token-for-mvp';

    final id = (userData['id'] ?? userData['Id'] ?? '').toString();
    final email =
        (userData['email'] ?? userData['Email'] ?? '').toString();
    final fullName =
        (userData['fullName'] ?? userData['FullName'] ?? '').toString();
    final photoUrl =
        (userData['photoUrl'] ?? userData['PhotoUrl'] ?? '').toString();
    final role =
        (userData['role'] ?? userData['Role'] ?? 'Retailer').toString();
    final phone = phoneOverride ??
        (userData['phoneNumber'] ?? userData['PhoneNumber'] ?? '').toString();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    await prefs.setString('user_id', id);
    await prefs.setString('user_email', email);
    await prefs.setString('user_name', fullName);
    await prefs.setString('user_photo', photoUrl);
    await prefs.setString('user_role', role);
    await prefs.setString('user_phone', phone);

    state = UserSession(
      id: id,
      email: email,
      fullName: fullName,
      photoUrl: photoUrl,
      role: role,
      token: token,
      phoneNumber: phone,
    );
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    try { await GoogleSignIn().signOut(); } catch (_) {}
    state = null;
  }
}
