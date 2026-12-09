/// Statistik dampak lingkungan & ekosistem mitra yang ditampilkan di banner atas.
class MerchantDashboardStats {
  final int joinedMerchants;
  final int newMerchants;
  final double carbonPreventedKg;
  final int availablePackages;
  final int maxDiscountPercent;

  const MerchantDashboardStats({
    required this.joinedMerchants,
    required this.carbonPreventedKg,
    this.newMerchants = 0,
    this.availablePackages = 0,
    this.maxDiscountPercent = 0,
  });

  const MerchantDashboardStats.empty()
    : joinedMerchants = 0,
      newMerchants = 0,
      carbonPreventedKg = 0.0,
      availablePackages = 0,
      maxDiscountPercent = 0;

  factory MerchantDashboardStats.fromJson(Map<String, dynamic> json) {
    final envStats = json['environment_stats'] is Map<String, dynamic>
        ? json['environment_stats'] as Map<String, dynamic>
        : json;

    int parseInt(dynamic value) {
      if (value is num) return value.toInt();
      if (value is String) return int.tryParse(value.trim()) ?? 0;
      return 0;
    }

    double parseDouble(dynamic value) {
      if (value is num) return value.toDouble();
      if (value is String) return double.tryParse(value.trim()) ?? 0.0;
      return 0.0;
    }

    final rawMerchants =
        envStats['active_merchants'] ??
        envStats['joined_merchants'] ??
        envStats['merchant_count'];
    final rawNewMerchants =
        envStats['new_merchants'] ?? envStats['new_merchants_count'];
    final rawCarbon =
        envStats['estimated_co2_saved_kg'] ??
        envStats['carbon_prevented_kg'] ??
        envStats['co2_saved_kg'];
    final rawAvailable = envStats['available_packages'];
    final rawMaxDiscount = envStats['max_discount_percent'];

    return MerchantDashboardStats(
      joinedMerchants: parseInt(rawMerchants),
      newMerchants: parseInt(rawNewMerchants),
      carbonPreventedKg: parseDouble(rawCarbon),
      availablePackages: parseInt(rawAvailable),
      maxDiscountPercent: parseInt(rawMaxDiscount),
    );
  }

  Map<String, dynamic> toJson() => {
    'joined_merchants': joinedMerchants,
    'new_merchants': newMerchants,
    'carbon_prevented_kg': carbonPreventedKg,
    'available_packages': availablePackages,
    'max_discount_percent': maxDiscountPercent,
  };
}
