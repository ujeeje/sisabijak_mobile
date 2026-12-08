import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../common/constants/api_endpoints.dart';
import '../../authentication/services/auth_service.dart';
import '../../catalog/models/product.dart';
import '../../landing/models/landing_data.dart';
import '../../landing/services/landing_api_service.dart';
import '../models/merchant_dashboard_stats.dart';
import '../models/merchant_location.dart';
import '../models/merchant_menu_item.dart';

/// Bundle hasil pengambilan data lokasi merchant & beranda dari backend Django PWS.
class RemoteMerchantPayload {
  final List<MerchantLocation> merchants;
  final MerchantDashboardStats? stats;
  final LandingData? landingData;
  final List<MerchantMenuItem> dailyDeals;

  const RemoteMerchantPayload({
    required this.merchants,
    this.stats,
    this.landingData,
    this.dailyDeals = const [],
  });
}

/// Service HTTP yang berkomunikasi langsung dengan endpoint DRF Django PWS:
/// - `GET /api/v1/merchants/locations/` (fallback `/api/merchants/locations/` & `/merchants/locations/`)
/// - `GET /api/v1/merchants/locations/<id_merchant>/` (fallback `/merchants/locations/<id_merchant>/`)
/// - `GET /api/v1/landing/` & `GET /api/v1/landing/daily-deals/` via [LandingApiService]
/// - `GET /api/v1/catalog/products/` (daftar produk aktif merchant)
class MerchantLocationApiService {
  static const Duration _timeout = Duration(seconds: 10);

  final AuthService _authService;
  final http.Client _client;
  final LandingApiService _landingApiService;

  MerchantLocationApiService({
    AuthService? authService,
    http.Client? client,
    LandingApiService? landingApiService,
  }) : _authService = authService ?? AuthService.instance,
       _client = client ?? http.Client(),
       _landingApiService =
           landingApiService ??
           LandingApiService(authService: authService, client: client);

  /// Mengambil daftar lokasi merchant serta agregasi data beranda dari Django DRF.
  Future<RemoteMerchantPayload?> fetchMerchants({
    required double latitude,
    required double longitude,
    double radiusKm = 10,
    String query = '',
  }) async {
    const endpoints = <String>[
      ApiEndpoints.merchantLocationsV1,
      ApiEndpoints.merchantLocations,
      ApiEndpoints.merchantLocationsDrf,
    ];

    List<MerchantLocation> merchants = const [];

    for (final endpoint in endpoints) {
      final parsed = await _fetchMerchantListFrom(endpoint, query: query);
      if (parsed.isNotEmpty) {
        merchants = parsed;
        break;
      }
    }

    final landingData = await _landingApiService.fetchLandingData();
    final dailyDeals = await _landingApiService.fetchDailyDeals();

    if (merchants.isEmpty &&
        landingData != null &&
        landingData.nearbyMerchants.isNotEmpty) {
      merchants = landingData.nearbyMerchants;
    }

    final MerchantDashboardStats? stats =
        landingData != null &&
            (landingData.environmentStats.joinedMerchants > 0 ||
                landingData.environmentStats.carbonPreventedKg > 0)
        ? landingData.environmentStats
        : null;

    final effectiveDeals = dailyDeals.isNotEmpty
        ? dailyDeals
        : (landingData?.dailyDeals ?? const <MerchantMenuItem>[]);

    if (merchants.isEmpty && stats == null && effectiveDeals.isEmpty) {
      return null;
    }

    return RemoteMerchantPayload(
      merchants: merchants,
      stats: stats,
      landingData: landingData,
      dailyDeals: effectiveDeals,
    );
  }

  /// Mengambil detail informasi dan koordinat presisi (latitude, longitude)
  /// satu merchant mitra saat marker peta dipilih.
  Future<MerchantLocation?> fetchMerchantDetail(String idMerchant) async {
    final trimmedId = idMerchant.trim();
    if (trimmedId.isEmpty) return null;

    final endpoints = <String>[
      ApiEndpoints.merchantLocationDetailV1(trimmedId),
      ApiEndpoints.merchantLocationDetail(trimmedId),
    ];

    for (final endpoint in endpoints) {
      try {
        final response = await _client
            .get(Uri.parse(endpoint), headers: _authService.authHeaders)
            .timeout(_timeout);

        if (response.statusCode < 200 || response.statusCode >= 300) {
          continue;
        }

        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          final parsed = MerchantLocation.fromJson(decoded);
          if (parsed.id.isNotEmpty) {
            return parsed;
          }
        }
      } catch (_) {
        continue;
      }
    }

    return null;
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

  /// Mengambil produk aktif dari endpoint katalog DRF agar menu pada halaman
  /// lokasi merchant selalu selaras dengan data katalog PWS.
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
