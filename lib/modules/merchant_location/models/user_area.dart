import 'package:latlong2/latlong.dart';

/// Representasi area lokasi konsumen yang dipilih pada header dropdown
/// (contoh: "Depok, Jawa Barat").
class UserArea {
  final String id;
  final String label;
  final String sublabel;
  final double latitude;
  final double longitude;

  const UserArea({
    required this.id,
    required this.label,
    required this.sublabel,
    required this.latitude,
    required this.longitude,
  });

  LatLng get latLng => LatLng(latitude, longitude);

  factory UserArea.fromJson(Map<String, dynamic> json) {
    return UserArea(
      id: (json['id'] ?? '').toString(),
      label: (json['label'] ?? 'Depok, Jawa Barat').toString(),
      sublabel: (json['sublabel'] ?? '').toString(),
      latitude: (json['latitude'] as num?)?.toDouble() ?? -6.369028,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 106.828712,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'sublabel': sublabel,
    'latitude': latitude,
    'longitude': longitude,
  };
}
