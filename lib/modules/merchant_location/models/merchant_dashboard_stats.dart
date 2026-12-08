/// Statistik dampak lingkungan & ekosistem mitra yang ditampilkan di banner atas.
class MerchantDashboardStats {
  final int joinedMerchants;
  final double carbonPreventedKg;

  const MerchantDashboardStats({
    required this.joinedMerchants,
    required this.carbonPreventedKg,
  });

  factory MerchantDashboardStats.fromJson(Map<String, dynamic> json) {
    final envStats = json['environment_stats'] is Map<String, dynamic>
        ? json['environment_stats'] as Map<String, dynamic>
        : json;

    final rawMerchants =
        envStats['active_merchants'] ??
        envStats['joined_merchants'] ??
        envStats['merchant_count'];
    final rawCarbon =
        envStats['estimated_co2_saved_kg'] ??
        envStats['carbon_prevented_kg'] ??
        envStats['co2_saved_kg'];

    return MerchantDashboardStats(
      joinedMerchants: (rawMerchants as num?)?.toInt() ?? 142,
      carbonPreventedKg: (rawCarbon as num?)?.toDouble() ?? 19.6,
    );
  }

  Map<String, dynamic> toJson() => {
    'joined_merchants': joinedMerchants,
    'carbon_prevented_kg': carbonPreventedKg,
  };
}
