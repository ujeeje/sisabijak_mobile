import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../common/constants/api_endpoints.dart';
import '../../authentication/services/auth_service.dart';
import '../../merchant_location/models/merchant_menu_item.dart';
import '../models/landing_data.dart';

/// Service HTTP untuk modul Landing Page & Base Platform:
/// - `GET /landing/` -> [LandingData]
/// - `GET /landing/daily-deals/` -> daftar `MerchantMenuItem`
class LandingApiService {
  static const Duration _timeout = Duration(seconds: 10);

  final AuthService _authService;
  final http.Client _client;

  LandingApiService({AuthService? authService, http.Client? client})
    : _authService = authService ?? AuthService.instance,
      _client = client ?? http.Client();

  /// Mengambil paket agregasi utama beranda (role, daily deals, nearby merchants,
  /// dan statistik dampak lingkungan) secara asinkron.
  Future<LandingData?> fetchLandingData() async {
    try {
      final response = await _client
          .get(
            Uri.parse(ApiEndpoints.landing),
            headers: _authService.authHeaders,
          )
          .timeout(_timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return LandingData.fromJson(decoded);
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  /// Mengambil daftar produk surplus berstatus Available yang diurutkan
  /// berdasarkan persentase potongan harga terbesar.
  Future<List<MerchantMenuItem>> fetchDailyDeals() async {
    try {
      final response = await _client
          .get(
            Uri.parse(ApiEndpoints.landingDailyDeals),
            headers: _authService.authHeaders,
          )
          .timeout(_timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const [];
      }

      final decoded = jsonDecode(response.body);
      final rawList = decoded is List
          ? decoded
          : (decoded is Map<String, dynamic> && decoded['results'] is List
                ? decoded['results'] as List
                : null);

      if (rawList != null) {
        final items =
            rawList
                .whereType<Map<String, dynamic>>()
                .map(MerchantMenuItem.fromJson)
                .where((item) => item.id.isNotEmpty)
                .toList()
              ..sort(
                (a, b) => b.discountPercent.compareTo(a.discountPercent),
              );
        return items;
      }
    } catch (_) {
      return const [];
    }

    return const [];
  }
}
