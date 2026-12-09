import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../common/constants/api_endpoints.dart';
import '../models/auth_user.dart';

class ApiException implements Exception {
  final int statusCode;
  final String message;

  const ApiException(this.statusCode, this.message);

  @override
  String toString() => 'ApiException($statusCode): $message';
}

class AuthService {
  static final AuthService instance = AuthService();
  static const Duration _timeout = Duration(seconds: 15);

  final http.Client _client;
  String? _token;
  AuthUser? _currentUser;

  AuthService({http.Client? client}) : _client = client ?? http.Client();

  String? get token => _token;
  AuthUser? get currentUser => _currentUser;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;
  String get role => _currentUser?.role ?? 'guest';

  Map<String, String> get authHeaders => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    if (isAuthenticated) 'Authorization': 'Token $_token',
  };

  Future<http.Response> get(String url) async {
    final response = await _client
        .get(Uri.parse(url), headers: authHeaders)
        .timeout(_timeout);
    _checkUnauthorized(response.statusCode);
    return response;
  }

  Future<http.Response> post(String url, {Map<String, dynamic>? body}) async {
    final response = await _client
        .post(
          Uri.parse(url),
          headers: authHeaders,
          body: body == null ? null : jsonEncode(body),
        )
        .timeout(_timeout);
    _checkUnauthorized(response.statusCode);
    return response;
  }

  Future<AuthResponse> login({
    required String username,
    required String password,
  }) async {
    final response = await _client
        .post(
          Uri.parse(ApiEndpoints.login),
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'username': username.trim(), 'password': password}),
        )
        .timeout(_timeout);

    final authRes = AuthResponse.fromJson(_decode(response.body));
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        authRes.status &&
        (authRes.token?.isNotEmpty ?? false)) {
      _token = authRes.token;
      _currentUser = authRes.user;
    } else {
      clearSession();
    }
    return authRes;
  }

  Future<AuthResponse> register({
    required String username,
    required String password,
    String passwordConfirm = '',
    String email = '',
  }) async {
    final response = await _client
        .post(
          Uri.parse(ApiEndpoints.register),
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'username': username.trim(),
            'password': password,
            'password_confirm': passwordConfirm,
            'email': email.trim(),
          }),
        )
        .timeout(_timeout);

    return AuthResponse.fromJson(_decode(response.body));
  }

  Future<AuthResponse> fetchAccountProfile() async {
    final response = await get(ApiEndpoints.accountProfile);
    final authRes = AuthResponse.fromJson(_decode(response.body));
    if (authRes.isAuthenticated && authRes.user != null) {
      _currentUser = authRes.user;
    } else {
      clearSession();
    }
    return authRes;
  }

  /// Menyegarkan `currentUser` dari server setelah aktivitas edit profil/akun
  /// tanpa menghapus sesi jika request refresh gagal.
  Future<void> refreshCurrentUser({String? fallbackUsername}) async {
    final trimmed = fallbackUsername?.trim();
    if (trimmed != null && trimmed.isNotEmpty && _currentUser != null) {
      _currentUser = _currentUser!.copyWith(username: trimmed);
    }

    if (!isAuthenticated) return;

    try {
      final response = await get(ApiEndpoints.accountProfile);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final authRes = AuthResponse.fromJson(_decode(response.body));
        if (authRes.isAuthenticated && authRes.user != null) {
          _currentUser = authRes.user;
        }
      }
    } catch (_) {
      // Pertahankan sesi dan nilai fallback lokal jika refresh sementara gagal.
    }
  }

  Future<void> logout() async {
    try {
      if (isAuthenticated) {
        await _client
            .post(Uri.parse(ApiEndpoints.logout), headers: authHeaders)
            .timeout(_timeout);
      }
    } finally {
      clearSession();
    }
  }

  void clearSession() {
    _token = null;
    _currentUser = null;
  }

  void _checkUnauthorized(int statusCode) {
    if (statusCode == 401) {
      clearSession();
      throw const ApiException(
        401,
        'Your session has ended. Please sign in again.',
      );
    }
  }

  Map<String, dynamic> _decode(String body) {
    if (body.trim().isEmpty) return {};
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : {};
    } catch (_) {
      return {};
    }
  }
}
