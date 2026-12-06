import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../common/constants/api_endpoints.dart';
import '../../authentication/services/auth_service.dart';
import '../../catalog/models/product.dart';
import '../models/merchant_dashboard_stats.dart';
import '../models/merchant_location.dart';

/// Bundle hasil pengambilan data lokasi merchant dari backend Django.
class RemoteMerchantPayload {
  final List<MerchantLocation> merchants;
  final MerchantDashboardStats? stats;

  const RemoteMerchantPayload({
    required this.merchants,
    this.stats,
  });
}

/// Service HTTP yang berkomunikasi dengan endpoint backend Django SisaBijak:
/// - `ApiEndpoints.maps` -> daftar merchant beserta koordinat (lat/lng) & statistik
/// - `ApiEndpoints.catalogProducts` -> daftar produk aktif merchant
class MerchantLocationApiService {
  static const Duration _timeout = Duration(seconds: 10);

  final AuthService _authService;
  final http.Client _client;

  MerchantLocationApiService({
    AuthService? authService,
    http.Client? client,
  })  : _authService = authService ?? AuthService.instance,
        _client = client ?? http.Client();

  /// Mengambil daftar lokasi merchant dari backend berdasarkan koordinat user.
  Future<RemoteMerchantPayload?> fetchMerchants({
    required double latitude,
    required double longitude,
    double radiusKm = 10,
  }) async {
    final uri = Uri.parse(ApiEndpoints.maps).replace(
      queryParameters: {
        'lat': latitude.toStringAsFixed(6),
        'lng': longitude.toStringAsFixed(6),
        'radius_km': radiusKm.toStringAsFixed(1),
        'format': 'json',
      },
    );

    try {
      final response = await _client
          .get(uri, headers: _authService.authHeaders)
          .timeout(_timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      final trimmed = response.body.trim();
      if (trimmed.isEmpty || (!trimmed.startsWith('{') && !trimmed.startsWith('['))) {
        return null;
      }

      final decoded = jsonDecode(trimmed);
      if (decoded is List) {
        final merchants = decoded
            .whereType<Map<String, dynamic>>()
            .map(MerchantLocation.fromJson)
            .where((m) => m.id.isNotEmpty)
            .toList();
        return RemoteMerchantPayload(merchants: merchants);
      }

      if (decoded is Map<String, dynamic>) {
        final rawList = decoded['merchants'] ??
            decoded['results'] ??
            decoded['data'] ??
            const [];
        final merchants = rawList is List
            ? rawList
                .whereType<Map<String, dynamic>>()
                .map(MerchantLocation.fromJson)
                .where((m) => m.id.isNotEmpty)
                .toList()
            : <MerchantLocation>[];

        final rawStats = decoded['stats'];
        final stats = rawStats is Map<String, dynamic>
            ? MerchantDashboardStats.fromJson(rawStats)
            : (decoded.containsKey('joined_merchants') ||
                    decoded.containsKey('carbon_prevented_kg'))
                ? MerchantDashboardStats.fromJson(decoded)
                : null;

        return RemoteMerchantPayload(merchants: merchants, stats: stats);
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  /// Mengambil produk aktif dari endpoint katalog DRF agar menu pada halaman
  /// lokasi merchant selalu selaras dengan data katalog.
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
