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

  UserSession({
    required this.id,
    required this.email,
    required this.fullName,
    required this.photoUrl,
    required this.role,
    required this.token,
  });
}

final authProvider = StateNotifierProvider<AuthNotifier, UserSession?>((ref) => AuthNotifier());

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
      );
    }
  }

  Future<void> registerWithEmail(String email, String password, String name) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'Email': email,
          'Password': password,
          'FullName': name,
        }),
      );
      if (response.statusCode == 200) {
        _saveAndEmitUser(response.body);
      } else {
        throw Exception(response.body);
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> loginWithEmail(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'Email': email,
          'Password': password,
        }),
      );
      if (response.statusCode == 200) {
        _saveAndEmitUser(response.body);
      } else {
        throw Exception("Invalid credentials");
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> loginWithGoogle() async {
    try {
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
      
      if (response.statusCode == 200) {
        _saveAndEmitUser(response.body);
      }
    } catch (e) {
      rethrow;
    }
  }

  Future<void> _saveAndEmitUser(String responseBody) async {
    final data = jsonDecode(responseBody);
    final userData = data['user'] as Map<String, dynamic>;
    final token = (data['token'] as String?) ?? 'dummy-jwt-token-for-mvp';

    // ASP.NET Core serializes to camelCase by default — handle both
    final id       = (userData['id']       ?? userData['Id']       ?? '').toString();
    final email    = (userData['email']    ?? userData['Email']    ?? '').toString();
    final fullName = (userData['fullName'] ?? userData['FullName'] ?? '').toString();
    final photoUrl = (userData['photoUrl'] ?? userData['PhotoUrl'] ?? '').toString();
    final role     = (userData['role']     ?? userData['Role']     ?? 'Retailer').toString();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    await prefs.setString('user_id',    id);
    await prefs.setString('user_email', email);
    await prefs.setString('user_name',  fullName);
    await prefs.setString('user_photo', photoUrl);
    await prefs.setString('user_role',  role);
    
    state = UserSession(
      id:       id,
      email:    email,
      fullName: fullName,
      photoUrl: photoUrl,
      role:     role,
      token:    token,
    );
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await GoogleSignIn().signOut();
    state = null;
  }
}
