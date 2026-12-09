import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import '../config/maps_config.dart';
import '../models/user_area.dart';
import '../utils/location_utils.dart';

/// Hasil estimasi rute antara posisi user dan merchant.
class RouteEstimate {
  final double distanceMeters;
  final int durationMinutes;
  final String distanceText;
  final String durationText;
  final bool fromRoutingApi;

  const RouteEstimate({
    required this.distanceMeters,
    required this.durationMinutes,
    required this.distanceText,
    required this.durationText,
    required this.fromRoutingApi,
  });
}

/// Service peta berbasis ekosistem **OpenStreetMap** (100% gratis, tanpa API Key):
/// - **Nominatim Geocoding API**: pencarian alamat -> koordinat [LatLng]
/// - **Nominatim Reverse Geocoding**: koordinat -> nama kota/area
/// - **OSRM Routing API**: estimasi jarak jalan & durasi tempuh dengan fallback Haversine
class OsmMapsApiService {
  static const Duration _timeout = Duration(seconds: 8);

  final http.Client _client;

  OsmMapsApiService({http.Client? client}) : _client = client ?? http.Client();

  Map<String, String> get _osmHeaders => const {
    'Accept': 'application/json',
    'Accept-Language': 'id,en',
    'User-Agent': 'SisaBijakMobile/1.0 (https://sisabijak.app)',
  };

  /// Mencari koordinat dari kata kunci alamat menggunakan OpenStreetMap Nominatim.
  Future<List<UserArea>> geocodeAddress(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': '$trimmed, Indonesia',
      'format': 'jsonv2',
      'addressdetails': '1',
      'limit': '5',
    });

    try {
      final response = await _client
          .get(uri, headers: _osmHeaders)
          .timeout(_timeout);
      if (response.statusCode != 200) return const [];

      final decoded = jsonDecode(response.body);
      if (decoded is! List) return const [];

      return decoded.whereType<Map<String, dynamic>>().map((item) {
        final displayName = (item['display_name'] ?? trimmed).toString();
        final parts = displayName.split(',').map((e) => e.trim()).toList();
        final shortLabel = parts.length >= 2
            ? '${parts[0]}, ${parts[1]}'
            : displayName;

        return UserArea(
          id: (item['place_id'] ?? displayName).toString(),
          label: shortLabel,
          sublabel: displayName,
          latitude:
              double.tryParse(item['lat']?.toString() ?? '') ??
              MapsConfig.defaultCenter.latitude,
          longitude:
              double.tryParse(item['lon']?.toString() ?? '') ??
              MapsConfig.defaultCenter.longitude,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  /// Mengonversi koordinat peta menjadi label lokasi yang ramah dibaca user
  /// (misalnya "Depok, Jawa Barat") melalui Nominatim Reverse Geocoding.
  Future<String?> reverseGeocode(LatLng coordinates) async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'lat': coordinates.latitude.toStringAsFixed(6),
      'lon': coordinates.longitude.toStringAsFixed(6),
      'format': 'jsonv2',
    });

    try {
      final response = await _client
          .get(uri, headers: _osmHeaders)
          .timeout(_timeout);
      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return null;

      final address = decoded['address'];
      if (address is Map<String, dynamic>) {
        final district =
            address['suburb'] ??
            address['city_district'] ??
            address['village'] ??
            address['neighbourhood'];
        final city =
            address['city'] ??
            address['town'] ??
            address['municipality'] ??
            address['county'];
        final state = address['state'];

        if (district != null && city != null && district != city) {
          return '$district, $city';
        }
        if (city != null && state != null) {
          return '$city, $state';
        }
        if (city != null) return city.toString();
        if (district != null) return district.toString();
      }

      final displayName = (decoded['display_name'] ?? '').toString();
      if (displayName.isNotEmpty) {
        final parts = displayName.split(',').map((e) => e.trim()).toList();
        return parts.length >= 2 ? '${parts[0]}, ${parts[1]}' : displayName;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Mengambil estimasi jarak dan waktu tempuh dari posisi user ke merchant
  /// melalui OSRM Public API (berbasis OpenStreetMap) dengan fallback Haversine.
  Future<RouteEstimate> estimateRoute({
    required LatLng origin,
    required LatLng destination,
  }) async {
    final uri = Uri.https(
      'router.project-osrm.org',
      '/route/v1/driving/'
          '${origin.longitude},${origin.latitude};'
          '${destination.longitude},${destination.latitude}',
      {'overview': 'false'},
    );

    try {
      final response = await _client
          .get(uri, headers: _osmHeaders)
          .timeout(_timeout);
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> && decoded['code'] == 'Ok') {
          final routes = decoded['routes'];
          if (routes is List && routes.isNotEmpty) {
            final first = routes.first as Map<String, dynamic>;
            final distance = (first['distance'] as num?)?.toDouble() ?? 0;
            final durationSec = (first['duration'] as num?)?.toDouble() ?? 0;
            final minutes = (durationSec / 60).ceil().clamp(1, 180);

            if (distance > 0) {
              return RouteEstimate(
                distanceMeters: distance,
                durationMinutes: minutes,
                distanceText: LocationUtils.formatDistance(distance),
                durationText: '$minutes mnt',
                fromRoutingApi: true,
              );
            }
          }
        }
      }
    } catch (_) {
      // Jatuh ke fallback Haversine di bawah.
    }

    final meters = LocationUtils.calculateDistanceMeters(
      startLat: origin.latitude,
      startLng: origin.longitude,
      endLat: destination.latitude,
      endLng: destination.longitude,
    );
    final minutes = LocationUtils.estimateTravelMinutes(meters);

    return RouteEstimate(
      distanceMeters: meters,
      durationMinutes: minutes,
      distanceText: LocationUtils.formatDistance(meters),
      durationText: '$minutes mnt',
      fromRoutingApi: false,
    );
  }

  /// URL universal OpenStreetMap untuk membuka titik merchant di browser eksternal.
  Uri buildExternalDirectionsUri(LatLng destination, {String? label}) {
    return Uri.https('www.openstreetmap.org', '/', {
      'mlat': destination.latitude.toStringAsFixed(6),
      'mlon': destination.longitude.toStringAsFixed(6),
    });
  }
}

/// Alias agar kode lama yang merujuk [GoogleMapsApiService] tetap kompatibel.
typedef GoogleMapsApiService = OsmMapsApiService;
