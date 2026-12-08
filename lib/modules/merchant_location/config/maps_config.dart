import 'package:latlong2/latlong.dart';

/// Mode tampilan tile peta yang didukung tanpa API Key (OpenStreetMap & Esri).
enum MerchantMapStyle { standard, satellite }

/// Konfigurasi terpusat untuk peta OpenStreetMap (`flutter_map`) pada fitur
/// Merchant Location — 100% gratis tanpa API Key dan tanpa Billing.
class MapsConfig {
  MapsConfig._();

  /// Package identifier untuk User-Agent permintaan tile OpenStreetMap.
  static const String userAgentPackageName = 'com.example.sisabijak_mobile';

  /// Tile peta standar (CARTO Voyager berbasis data OpenStreetMap):
  /// tampilan bersih, modern, kontras tinggi, dan bekerja mulus di Web & Mobile.
  static const String standardTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  static const String satelliteTileUrl =
      'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}';

  /// Koordinat default: Depok, Jawa Barat (sekitar UI / Margonda).
  static const LatLng defaultCenter = LatLng(-6.369028, 106.828712);

  static const double defaultZoom = 14.2;
  static const double focusedMerchantZoom = 16.0;
  static const double minZoom = 11.0;
  static const double maxZoom = 18.5;

  /// Radius lingkaran pencarian merchant di sekitar lokasi user (dalam meter).
  static const double defaultSearchRadiusMeters = 1800;

  static String tileUrlFor(MerchantMapStyle style) {
    return style == MerchantMapStyle.satellite
        ? satelliteTileUrl
        : standardTileUrl;
  }

  static String attributionFor(MerchantMapStyle style) {
    return style == MerchantMapStyle.satellite
        ? '© Esri · World Imagery'
        : '© OpenStreetMap · CARTO';
  }
}
