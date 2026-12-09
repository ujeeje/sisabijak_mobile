import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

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
  static const String _tokenStorageKey = 'sisabijak_auth_token';
  static const String _userStorageKey = 'sisabijak_auth_user';

  final http.Client _client;
  String? _token;
  AuthUser? _currentUser;
  final ValueNotifier<AuthUser?> currentUserNotifier = ValueNotifier<AuthUser?>(
    null,
  );

  AuthService({http.Client? client}) : _client = client ?? http.Client();

  String? get token => _token;
  AuthUser? get currentUser => _currentUser;
  bool get isAuthenticated => _token != null && _token!.isNotEmpty;
  String get role => _currentUser?.role ?? 'guest';

  void _setCurrentUser(AuthUser? user) {
    _currentUser = user;
    currentUserNotifier.value = user;
  }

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

  Future<http.Response> postMultipart(
    String url, {
    Map<String, String> fields = const {},
    String? fileFieldName,
    Uint8List? fileBytes,
    String? filename,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse(url));
    request.headers['Accept'] = 'application/json';
    if (isAuthenticated) {
      request.headers['Authorization'] = 'Token $_token';
    }
    request.fields.addAll(fields);
    if (fileFieldName != null &&
        fileBytes != null &&
        fileBytes.isNotEmpty) {
      request.files.add(
        http.MultipartFile.fromBytes(
          fileFieldName,
          fileBytes,
          filename: (filename != null && filename.trim().isNotEmpty)
              ? filename.trim()
              : 'profile_photo.jpg',
        ),
      );
    }
    final streamed = await _client.send(request).timeout(_timeout);
    final response = await http.Response.fromStream(streamed);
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
      _setCurrentUser(authRes.user);
      await _persistSession();
    } else {
      await clearSessionAndStorage();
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
      _setCurrentUser(authRes.user);
      await _persistSession();
    } else {
      await clearSessionAndStorage();
    }
    return authRes;
  }

  /// Memulihkan sesi login tersimpan dari penyimpanan lokal (SharedPreferences)
  /// dan menyinkronkannya dengan server saat aplikasi dibuka kembali.
  Future<bool> restoreSession() async {
    if (isAuthenticated && _currentUser != null) {
      return true;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final savedToken = prefs.getString(_tokenStorageKey)?.trim();
      if (savedToken == null || savedToken.isEmpty) {
        return false;
      }

      AuthUser? cachedUser;
      final savedUserJson = prefs.getString(_userStorageKey);
      if (savedUserJson != null && savedUserJson.trim().isNotEmpty) {
        try {
          final decoded = jsonDecode(savedUserJson);
          if (decoded is Map<String, dynamic>) {
            cachedUser = AuthUser.fromJson(decoded);
          }
        } catch (_) {
          cachedUser = null;
        }
      }

      _token = savedToken;
      _setCurrentUser(cachedUser);

      try {
        final response = await get(ApiEndpoints.accountProfile);
        if (response.statusCode >= 200 && response.statusCode < 300) {
          final authRes = AuthResponse.fromJson(_decode(response.body));
          if (authRes.isAuthenticated && authRes.user != null) {
            _setCurrentUser(authRes.user);
            await _persistSession();
            return true;
          }
          await clearSessionAndStorage();
          return false;
        }
      } on ApiException {
        await clearSessionAndStorage();
        return false;
      } catch (_) {
        // Jika offline sementara, pertahankan sesi hanya bila data user cache tersedia.
        if (_currentUser != null) {
          return true;
        }
        await clearSessionAndStorage();
        return false;
      }

      if (_currentUser != null) {
        return true;
      }
      await clearSessionAndStorage();
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Menyegarkan `currentUser` dari server setelah aktivitas edit profil/akun
  /// tanpa menghapus sesi jika request refresh gagal.
  Future<void> refreshCurrentUser({
    String? fallbackUsername,
    String? fallbackProfilePhotoUrl,
  }) async {
    final trimmed = fallbackUsername?.trim();
    if (_currentUser != null &&
        ((trimmed != null && trimmed.isNotEmpty) ||
            fallbackProfilePhotoUrl != null)) {
      _setCurrentUser(
        _currentUser!.copyWith(
          username: (trimmed != null && trimmed.isNotEmpty) ? trimmed : null,
          profilePhotoUrl: fallbackProfilePhotoUrl,
        ),
      );
      await _persistSession();
    }

    if (!isAuthenticated) return;

    try {
      final response = await get(ApiEndpoints.accountProfile);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final authRes = AuthResponse.fromJson(_decode(response.body));
        if (authRes.isAuthenticated && authRes.user != null) {
          final serverUser = authRes.user!;
          final effectivePhoto = serverUser.profilePhotoUrl.isNotEmpty
              ? serverUser.profilePhotoUrl
              : (fallbackProfilePhotoUrl ?? '');
          _setCurrentUser(
            serverUser.copyWith(profilePhotoUrl: effectivePhoto),
          );
          await _persistSession();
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
      await clearSessionAndStorage();
    }
  }

  void clearSession() {
    _token = null;
    _setCurrentUser(null);
    unawaited(_clearPersistedSession());
  }

  Future<void> clearSessionAndStorage() async {
    _token = null;
    _setCurrentUser(null);
    await _clearPersistedSession();
  }

  Future<void> _persistSession() async {
    if (_token == null || _token!.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenStorageKey, _token!);
      if (_currentUser != null) {
        await prefs.setString(
          _userStorageKey,
          jsonEncode(_currentUser!.toJson()),
        );
      } else {
        await prefs.remove(_userStorageKey);
      }
    } catch (_) {
      // Abaikan jika storage lokal tidak tersedia pada lingkungan tertentu.
    }
  }

  Future<void> _clearPersistedSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenStorageKey);
      await prefs.remove(_userStorageKey);
    } catch (_) {
      // Abaikan jika storage lokal tidak tersedia pada lingkungan tertentu.
    }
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
