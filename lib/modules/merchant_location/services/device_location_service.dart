import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

enum DeviceLocationStatus {
  success,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  failed,
}

class DeviceLocationResult {
  final DeviceLocationStatus status;
  final LatLng? coordinates;
  final String? message;

  const DeviceLocationResult({
    required this.status,
    this.coordinates,
    this.message,
  });

  bool get isSuccess =>
      status == DeviceLocationStatus.success && coordinates != null;
}

abstract class IDeviceLocationService {
  Future<DeviceLocationResult> getCurrentLocation();

  Future<bool> openLocationSettings() async => false;

  Future<bool> openAppSettings() async => false;
}

class GeolocatorDeviceLocationService implements IDeviceLocationService {
  const GeolocatorDeviceLocationService();

  @override
  Future<DeviceLocationResult> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const DeviceLocationResult(
          status: DeviceLocationStatus.serviceDisabled,
          message: 'Location service (GPS) is turned off. Please enable GPS in your phone settings.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return const DeviceLocationResult(
          status: DeviceLocationStatus.permissionDenied,
          message: 'Location permission was denied. Allow location access to detect your current area.',
        );
      }

      if (permission == LocationPermission.deniedForever) {
        return const DeviceLocationResult(
          status: DeviceLocationStatus.permissionDeniedForever,
          message: 'Location permission is permanently denied. Enable Location for SisaBijak in phone settings.',
        );
      }

      Position? position;
      try {
        position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 12),
          ),
        );
      } on TimeoutException {
        position = kIsWeb ? null : await Geolocator.getLastKnownPosition();
      } catch (_) {
        position = kIsWeb ? null : await Geolocator.getLastKnownPosition();
      }

      if (position == null) {
        return const DeviceLocationResult(
          status: DeviceLocationStatus.failed,
          message: 'Unable to determine your GPS position right now. Please try again outdoors or select an area manually.',
        );
      }

      return DeviceLocationResult(
        status: DeviceLocationStatus.success,
        coordinates: LatLng(position.latitude, position.longitude),
      );
    } on MissingPluginException {
      return const DeviceLocationResult(
        status: DeviceLocationStatus.failed,
        message: 'Location service is unavailable on this platform.',
      );
    } on UnsupportedError {
      return const DeviceLocationResult(
        status: DeviceLocationStatus.failed,
        message: 'Location service is unavailable on this platform.',
      );
    } catch (e) {
      return DeviceLocationResult(
        status: DeviceLocationStatus.failed,
        message: 'Could not read current location: $e',
      );
    }
  }

  @override
  Future<bool> openLocationSettings() async {
    try {
      return await Geolocator.openLocationSettings();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> openAppSettings() async {
    try {
      return await Geolocator.openAppSettings();
    } catch (_) {
      return false;
    }
  }
}
