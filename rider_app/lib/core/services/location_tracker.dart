import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

class GeoCoordinates {
  const GeoCoordinates({required this.latitude, required this.longitude});

  final double latitude;
  final double longitude;
}

/// Result of requesting location permission.
enum LocationPermissionResult {
  granted,
  whileInUseGranted,
  denied,
  permanentlyDenied,
  servicesDisabled,
  unknown,
}

/// Abstraction for reading device GPS coordinates for
/// POST /api/delivery/location and optional latitude/longitude fields on
/// POST /api/delivery/orders/{deliveryId}/{action}.
abstract class LocationProvider {
  Future<GeoCoordinates?> getCurrentLocation();
}

/// Abstraction for checking/requesting native location permissions.
abstract class LocationPermissionService {
  /// Current permission status without requesting.
  Future<LocationPermissionResult> checkPermission();

  /// Request "always" / background location permission.
  /// On Android 10+ this may require a separate system settings flow.
  Future<LocationPermissionResult> requestAlwaysPermission();

  /// Open app settings so the user can grant permission manually.
  Future<void> openAppSettings();
}

/// Fallback location provider when native GPS SDK is not wired yet.
/// Can be overridden via [locationProvider] with a Geolocator adapter or test double.
class FallbackLocationProvider implements LocationProvider {
  const FallbackLocationProvider({this.defaultCoordinates});

  final GeoCoordinates? defaultCoordinates;

  @override
  Future<GeoCoordinates?> getCurrentLocation() async => defaultCoordinates;
}

/// Real location provider using the `geolocator` package.
class GeolocatorLocationProvider implements LocationProvider {
  const GeolocatorLocationProvider();

  @override
  Future<GeoCoordinates?> getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return null;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return null;
      }
      if (permission == LocationPermission.deniedForever) return null;

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );
      return GeoCoordinates(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } catch (_) {
      return null;
    }
  }
}

/// Real location permission service using the `permission_handler` package.
class PermissionHandlerLocationService implements LocationPermissionService {
  const PermissionHandlerLocationService();

  @override
  Future<LocationPermissionResult> checkPermission() async {
    try {
      try {
        final serviceStatus = await ph.Permission.location.serviceStatus;
        if (serviceStatus == ph.ServiceStatus.disabled) {
          return LocationPermissionResult.servicesDisabled;
        }
      } catch (_) {
        // Some platforms/web do not expose serviceStatus; continue checking permissions.
      }
      try {
        final alwaysStatus = await ph.Permission.locationAlways.status;
        if (alwaysStatus.isGranted) {
          return LocationPermissionResult.granted;
        }
      } catch (_) {
        // Fall through to foreground permission check.
      }
      final whenInUseStatus = await ph.Permission.locationWhenInUse.status;
      if (whenInUseStatus.isGranted) {
        return LocationPermissionResult.whileInUseGranted;
      }
      return _mapStatus(whenInUseStatus);
    } catch (_) {
      return LocationPermissionResult.unknown;
    }
  }

  @override
  Future<LocationPermissionResult> requestAlwaysPermission() async {
    try {
      try {
        final serviceStatus = await ph.Permission.location.serviceStatus;
        if (serviceStatus == ph.ServiceStatus.disabled) {
          return LocationPermissionResult.servicesDisabled;
        }
      } catch (_) {
        // Continue requesting permission if serviceStatus isn't supported.
      }
      // First request foreground ("While using the app") permission.
      final status = await ph.Permission.locationWhenInUse.request();
      if (status.isGranted) {
        try {
          final alreadyAlways = await ph.Permission.locationAlways.isGranted;
          if (alreadyAlways) {
            return LocationPermissionResult.granted;
          }
          // On Android 10+, request background ("Allow all the time") separately.
          final bgStatus = await ph.Permission.locationAlways.request();
          if (bgStatus.isGranted) {
            return LocationPermissionResult.granted;
          }
        } catch (_) {
          // If background request fails/unsupported, still allow foreground online.
        }
        // If user granted "While using the app", allow going online instead of
        // keeping the rider stuck offline on Android 11+ devices.
        if (await ph.Permission.locationWhenInUse.status.isGranted) {
          return LocationPermissionResult.whileInUseGranted;
        }
        return LocationPermissionResult.whileInUseGranted;
      }
      return _mapStatus(status);
    } catch (_) {
      return LocationPermissionResult.unknown;
    }
  }

  @override
  Future<void> openAppSettings() async {
    await ph.openAppSettings();
  }

  LocationPermissionResult _mapStatus(ph.PermissionStatus status) {
    switch (status) {
      case ph.PermissionStatus.granted:
        return LocationPermissionResult.granted;
      case ph.PermissionStatus.denied:
        return LocationPermissionResult.denied;
      case ph.PermissionStatus.permanentlyDenied:
      case ph.PermissionStatus.restricted:
        return LocationPermissionResult.permanentlyDenied;
      case ph.PermissionStatus.limited:
        return LocationPermissionResult.whileInUseGranted;
      default:
        return LocationPermissionResult.unknown;
    }
  }
}

final locationProvider = Provider<LocationProvider>(
  (ref) => const GeolocatorLocationProvider(),
);

final locationPermissionServiceProvider = Provider<LocationPermissionService>(
  (ref) => const PermissionHandlerLocationService(),
);
