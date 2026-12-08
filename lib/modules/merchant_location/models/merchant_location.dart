import 'package:latlong2/latlong.dart';

import '../utils/location_utils.dart';

/// Model data lokasi merchant untuk ditampilkan sebagai pin pada peta OpenStreetMap
/// serta sebagai referensi jarak dan informasi toko pada daftar menu.
class MerchantLocation {
  final String id;
  final String name;
  final String category;
  final String address;
  final String city;
  final double latitude;
  final double longitude;
  final double rating;
  final int reviewCount;
  final bool isOpen;
  final bool hasSurplusPromo;
  final int activeSurplusCount;
  final String openHours;
  final String imageUrl;
  final String? phone;

  /// Jarak terhitung dari lokasi user saat ini (dalam meter).
  final double distanceMeters;

  const MerchantLocation({
    required this.id,
    required this.name,
    required this.category,
    required this.address,
    required this.city,
    required this.latitude,
    required this.longitude,
    required this.rating,
    required this.reviewCount,
    required this.isOpen,
    required this.hasSurplusPromo,
    required this.activeSurplusCount,
    required this.openHours,
    required this.imageUrl,
    this.phone,
    this.distanceMeters = 0,
  });

  LatLng get latLng => LatLng(latitude, longitude);

  String get formattedDistance => LocationUtils.formatDistance(distanceMeters);

  int get estimatedMinutes =>
      LocationUtils.estimateTravelMinutes(distanceMeters);

  MerchantLocation copyWith({
    String? id,
    String? name,
    String? category,
    String? address,
    String? city,
    double? latitude,
    double? longitude,
    double? rating,
    int? reviewCount,
    bool? isOpen,
    bool? hasSurplusPromo,
    int? activeSurplusCount,
    String? openHours,
    String? imageUrl,
    String? phone,
    double? distanceMeters,
  }) {
    return MerchantLocation(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      address: address ?? this.address,
      city: city ?? this.city,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      isOpen: isOpen ?? this.isOpen,
      hasSurplusPromo: hasSurplusPromo ?? this.hasSurplusPromo,
      activeSurplusCount: activeSurplusCount ?? this.activeSurplusCount,
      openHours: openHours ?? this.openHours,
      imageUrl: imageUrl ?? this.imageUrl,
      phone: phone ?? this.phone,
      distanceMeters: distanceMeters ?? this.distanceMeters,
    );
  }

  /// Parsing fleksibel agar kompatibel dengan respons JSON Django / DRF
  /// baik yang memakai snake_case maupun nested `location`.
  factory MerchantLocation.fromJson(Map<String, dynamic> json) {
    final locationObj = json['location'] is Map<String, dynamic>
        ? json['location'] as Map<String, dynamic>
        : null;

    double parseDouble(dynamic value, double fallback) {
      if (value == null) return fallback;
      if (value is num) return value.toDouble();
      return double.tryParse(value.toString()) ?? fallback;
    }

    int parseInt(dynamic value, int fallback) {
      if (value == null) return fallback;
      if (value is num) return value.toInt();
      return int.tryParse(value.toString()) ?? fallback;
    }

    return MerchantLocation(
      id: (json['id_merchant'] ?? json['merchant_id'] ?? json['id'] ?? '')
          .toString(),
      name:
          (json['name_merchant'] ??
                  json['merchant_name'] ??
                  json['name'] ??
                  'Mitra SisaBijak')
              .toString(),
      category: (json['category'] ?? 'Kafe & Roti').toString(),
      address: (json['address'] ?? locationObj?['address'] ?? '').toString(),
      city: (json['city'] ?? 'Depok, Jawa Barat').toString(),
      latitude: parseDouble(
        json['latitude'] ?? json['lat'] ?? locationObj?['lat'],
        -6.369028,
      ),
      longitude: parseDouble(
        json['longitude'] ?? json['lng'] ?? locationObj?['lng'],
        106.828712,
      ),
      rating: parseDouble(json['avg_rating'] ?? json['rating'], 4.8),
      reviewCount: parseInt(json['review_count'], 24),
      isOpen: json['is_open'] is bool ? json['is_open'] as bool : true,
      hasSurplusPromo: json['has_surplus_promo'] is bool
          ? json['has_surplus_promo'] as bool
          : true,
      activeSurplusCount: parseInt(json['active_surplus_count'], 3),
      openHours: (json['open_hours'] ?? '08:00 - 21:00').toString(),
      imageUrl: (json['photo_url'] ?? json['image_url'] ?? '').toString(),
      phone: json['phone']?.toString(),
      distanceMeters: parseDouble(json['distance_meters'], 0),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'merchant_name': name,
    'category': category,
    'address': address,
    'city': city,
    'latitude': latitude,
    'longitude': longitude,
    'rating': rating,
    'review_count': reviewCount,
    'is_open': isOpen,
    'has_surplus_promo': hasSurplusPromo,
    'active_surplus_count': activeSurplusCount,
    'open_hours': openHours,
    'image_url': imageUrl,
    if (phone != null) 'phone': phone,
    'distance_meters': distanceMeters,
  };
}
