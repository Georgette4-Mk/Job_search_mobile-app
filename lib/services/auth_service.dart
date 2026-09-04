import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'api_config.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();

  AuthService._internal();

  factory AuthService() {
    return _instance;
  }

  String? _token;
  String? _userId;
  String? _userType;

  String? get token => _token;
  String? get userId => _userId;
  String? get userType => _userType;
  User? get currentUser => FirebaseAuth.instance.currentUser;

  Future<void> _refreshToken() async {
    final user = currentUser;
    if (user == null) return;

    try {
      _token = await user.getIdToken();
    } catch (e) {
      print("Error refreshing Firebase token: $e");
    }
  }

  Future<void> initializeUser() async {
    try {
      final user = currentUser;
      if (user == null) return;

      await _refreshToken();

      final response = await http
          .post(
            Uri.parse("${ApiConfig.baseUrl}/firebase-login/"),
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({
              "email": user.email,
              "uid": user.uid,
              if (_token != null) "id_token": _token,
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _userId = data['user_id']?.toString() ?? user.uid;
        _userType = data['user_type']?.toString();
        if (data['token'] is String && (data['token'] as String).isNotEmpty) {
          _token = data['token'] as String;
        }
      } else {
        _userId = user.uid;
      }
    } catch (e) {
      print("Error initializing user: $e");
      _userId = FirebaseAuth.instance.currentUser?.uid;
    }
  }

  Future<void> refreshToken() async {
    await _refreshToken();
  }

  /// Sign out and clear credentials
  Future<void> signOut() async {
    _token = null;
    _userId = null;
    _userType = null;
    await FirebaseAuth.instance.signOut();
  }
}
