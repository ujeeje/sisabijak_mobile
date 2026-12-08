import '../../merchant_location/models/merchant_dashboard_stats.dart';
import '../../merchant_location/models/merchant_location.dart';
import '../../merchant_location/models/merchant_menu_item.dart';

/// Model agregasi data utama halaman Beranda / Landing Page dari endpoint DRF
/// `GET /api/v1/landing/` (atau `/landing/`):
/// - Peran pengguna aktif (`user_role`) & status autentikasi
/// - Penawaran surplus harian dengan diskon terbesar (`daily_deals`)
/// - Cuplikan gerai mitra terdekat (`nearby_merchants`)
/// - Ringkasan statistik dampak lingkungan (`environment_stats`)
class LandingData {
  final String userRole;
  final bool isAuthenticated;
  final List<MerchantMenuItem> dailyDeals;
  final List<MerchantLocation> nearbyMerchants;
  final MerchantDashboardStats environmentStats;
  final int availablePackages;

  const LandingData({
    required this.userRole,
    required this.isAuthenticated,
    required this.dailyDeals,
    required this.nearbyMerchants,
    required this.environmentStats,
    required this.availablePackages,
  });

  factory LandingData.fromJson(Map<String, dynamic> json) {
    final rawDeals = json['daily_deals'];
    final deals = rawDeals is List
        ? rawDeals
              .whereType<Map<String, dynamic>>()
              .map(MerchantMenuItem.fromJson)
              .where((item) => item.id.isNotEmpty)
              .toList()
        : <MerchantMenuItem>[];

    // Pastikan daily deals terurut dari persentase diskon terbesar.
    deals.sort((a, b) => b.discountPercent.compareTo(a.discountPercent));

    final rawMerchants = json['nearby_merchants'];
    final merchants = rawMerchants is List
        ? rawMerchants
              .whereType<Map<String, dynamic>>()
              .map(MerchantLocation.fromJson)
              .where((m) => m.id.isNotEmpty)
              .toList()
        : <MerchantLocation>[];

    final envStatsJson = json['environment_stats'] is Map<String, dynamic>
        ? json['environment_stats'] as Map<String, dynamic>
        : const <String, dynamic>{};

    return LandingData(
      userRole: (json['user_role'] ?? 'guest').toString().toLowerCase(),
      isAuthenticated: json['is_authenticated'] == true,
      dailyDeals: deals,
      nearbyMerchants: merchants,
      environmentStats: MerchantDashboardStats.fromJson(json),
      availablePackages:
          (envStatsJson['available_packages'] as num?)?.toInt() ?? deals.length,
    );
  }
}
