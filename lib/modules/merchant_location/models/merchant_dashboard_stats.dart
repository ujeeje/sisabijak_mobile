/// Statistik dampak lingkungan & ekosistem mitra yang ditampilkan di banner atas.
class MerchantDashboardStats {
  final int joinedMerchants;
  final double carbonPreventedKg;

  const MerchantDashboardStats({
    required this.joinedMerchants,
    required this.carbonPreventedKg,
  });

  factory MerchantDashboardStats.fromJson(Map<String, dynamic> json) {
    return MerchantDashboardStats(
      joinedMerchants:
          (json['joined_merchants'] ?? json['merchant_count'] as num?)
                  ?.toInt() ??
              142,
      carbonPreventedKg:
          (json['carbon_prevented_kg'] ?? json['co2_saved_kg'] as num?)
                  ?.toDouble() ??
              19.6,
    );
  }

  Map<String, dynamic> toJson() => {
        'joined_merchants': joinedMerchants,
        'carbon_prevented_kg': carbonPreventedKg,
      };
}
