import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../common/constants/api_endpoints.dart';
import '../../authentication/services/auth_service.dart';
import '../../catalog/models/product.dart';
import '../models/merchant_dashboard_stats.dart';
import '../models/merchant_location.dart';

/// Bundle hasil pengambilan data lokasi merchant dari backend Django PWS.
class RemoteMerchantPayload {
  final List<MerchantLocation> merchants;
  final MerchantDashboardStats? stats;

  const RemoteMerchantPayload({required this.merchants, this.stats});
}

/// Service HTTP yang berkomunikasi langsung dengan endpoint backend Django PWS:
/// - `GET /api/merchants/locations/` (utama) & `GET /merchants/locations/` (DRF)
/// - `GET /landing/` (opsional untuk `environment_stats`)
/// - `GET /api/v1/catalog/products/` (daftar produk aktif merchant)
class MerchantLocationApiService {
  static const Duration _timeout = Duration(seconds: 10);

  final AuthService _authService;
  final http.Client _client;

  MerchantLocationApiService({AuthService? authService, http.Client? client})
    : _authService = authService ?? AuthService.instance,
      _client = client ?? http.Client();

  Future<RemoteMerchantPayload?> fetchMerchants({
    required double latitude,
    required double longitude,
    double radiusKm = 10,
    String query = '',
  }) async {
    final endpoints = <String>[
      '${ApiEndpoints.baseUrl}/api/merchants/locations/',
      '${ApiEndpoints.baseUrl}/merchants/locations/',
    ];

    List<MerchantLocation> merchants = const [];
    for (final endpoint in endpoints) {
      final parsed = await _fetchMerchantListFrom(endpoint, query: query);
      if (parsed.isNotEmpty) {
        merchants = parsed;
        break;
      }
    }

    final stats = await _fetchLandingStats();
    if (merchants.isEmpty && stats == null) {
      return null;
    }

    return RemoteMerchantPayload(merchants: merchants, stats: stats);
  }

  Future<List<MerchantLocation>> _fetchMerchantListFrom(
    String endpoint, {
    String query = '',
  }) async {
    final uri = Uri.parse(endpoint).replace(
      queryParameters: {if (query.trim().isNotEmpty) 'q': query.trim()},
    );

    try {
      final response = await _client
          .get(uri, headers: _authService.authHeaders)
          .timeout(_timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const [];
      }

      final trimmed = response.body.trim();
      if (trimmed.isEmpty ||
          (!trimmed.startsWith('{') && !trimmed.startsWith('['))) {
        return const [];
      }

      final decoded = jsonDecode(trimmed);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(MerchantLocation.fromJson)
            .where((m) => m.id.isNotEmpty)
            .toList();
      }

      if (decoded is Map<String, dynamic>) {
        final rawList =
            decoded['merchants'] ??
            decoded['nearby_merchants'] ??
            decoded['results'] ??
            decoded['data'] ??
            const [];
        if (rawList is List) {
          return rawList
              .whereType<Map<String, dynamic>>()
              .map(MerchantLocation.fromJson)
              .where((m) => m.id.isNotEmpty)
              .toList();
        }
      }
    } catch (_) {
      return const [];
    }

    return const [];
  }

  Future<MerchantDashboardStats?> _fetchLandingStats() async {
    final uri = Uri.parse('${ApiEndpoints.baseUrl}/landing/');
    try {
      final response = await _client
          .get(uri, headers: _authService.authHeaders)
          .timeout(_timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic> &&
          decoded['environment_stats'] is Map<String, dynamic>) {
        final stats = MerchantDashboardStats.fromJson(decoded);
        if (stats.joinedMerchants > 0 || stats.carbonPreventedKg > 0) {
          return stats;
        }
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  Future<List<Product>> fetchCatalogProducts({String query = ''}) async {
    final uri = Uri.parse(ApiEndpoints.catalogProducts).replace(
      queryParameters: {
        if (query.trim().isNotEmpty) 'q': query.trim(),
        'harga': 'all',
      },
    );

    try {
      final response = await _client
          .get(uri, headers: _authService.authHeaders)
          .timeout(_timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const [];
      }

      final decoded = jsonDecode(response.body);
      if (decoded is List) {
        return decoded
            .whereType<Map<String, dynamic>>()
            .map(Product.fromJson)
            .toList();
      }
      if (decoded is Map<String, dynamic> && decoded['results'] is List) {
        return (decoded['results'] as List)
            .whereType<Map<String, dynamic>>()
            .map(Product.fromJson)
            .toList();
      }
    } catch (_) {
      return const [];
    }

    return const [];
  }
}
