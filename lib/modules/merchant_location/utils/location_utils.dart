import 'dart:math' as math;

/// Utilitas perhitungan jarak geografis (Haversine) dan pemformatan UI
/// untuk fitur Merchant Location.
class LocationUtils {
  LocationUtils._();

  static const double _earthRadiusMeters = 6371000.0;

  /// Menghitung jarak garis lurus antar dua koordinat dalam satuan meter
  /// menggunakan rumus Haversine.
  static double calculateDistanceMeters({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) {
    final double dLat = _degreesToRadians(endLat - startLat);
    final double dLng = _degreesToRadians(endLng - startLng);

    final double lat1 = _degreesToRadians(startLat);
    final double lat2 = _degreesToRadians(endLat);

    final double a =
        math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1) *
            math.cos(lat2) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);

    final double c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusMeters * c;
  }

  static double _degreesToRadians(double degrees) => degrees * math.pi / 180.0;

  /// Memformat jarak ke bentuk ringkas seperti di desain Figma:
  /// - `< 1000 m` -> `"950 m"`, `"420 m"`
  /// - `>= 1000 m` -> `"1,4 km"`, `"2,8 km"`
  static String formatDistance(double distanceMeters) {
    if (distanceMeters < 1000) {
      final rounded = (distanceMeters / 10).round() * 10;
      return '${rounded < 50 ? 50 : rounded} m';
    }
    final km = distanceMeters / 1000.0;
    return '${km.toStringAsFixed(1).replaceAll('.', ',')} km';
  }

  /// Estimasi waktu tempuh jalan kaki / motor singkat dalam menit.
  static int estimateTravelMinutes(double distanceMeters) {
    // Rata-rata kecepatan dalam kota ~300 m/menit (~18 km/jam)
    final minutes = (distanceMeters / 300).ceil();
    return minutes.clamp(3, 60);
  }

  /// Memformat nominal harga ke format Rupiah Indonesia, misal `Rp 34.000`.
  static String formatRupiah(num amount) {
    final int value = amount.round();
    final String digits = value.abs().toString();
    final StringBuffer buffer = StringBuffer();

    for (int i = 0; i < digits.length; i++) {
      final int reverseIndex = digits.length - i;
      buffer.write(digits[i]);
      if (reverseIndex > 1 && reverseIndex % 3 == 1) {
        buffer.write('.');
      }
    }

    final prefix = value < 0 ? '-Rp ' : 'Rp ';
    return '$prefix${buffer.toString()}';
  }

  /// Memformat angka desimal karbon dalam gaya Indonesia, misal `19,6`.
  static String formatCarbonKg(double kg) {
    return kg.toStringAsFixed(1).replaceAll('.', ',');
  }

  /// Memformat rentang jam pickup, misal `17:00 - 21:00`.
  static String formatPickupWindow(DateTime start, DateTime end) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return '${twoDigits(start.hour)}:${twoDigits(start.minute)} - '
        '${twoDigits(end.hour)}:${twoDigits(end.minute)}';
  }
}
