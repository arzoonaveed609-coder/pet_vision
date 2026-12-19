
import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
final Geocoding _geocoding = Geocoding();
class LocationResult {
  final double lat;
  final double lng;
  final String label;

  const LocationResult(this.lat, this.lng, this.label);
}

class LocationException implements Exception {
  final String message;

  const LocationException(this.message);

  @override
  String toString() => message;
}

class LocationService {
  LocationService._();

  /// Requests location permission and returns current location
  /// with a readable city and country name.

  static Future<LocationResult> current() async {
    // Check whether location services are enabled.
    final serviceEnabled =
    await Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      throw const LocationException(
        'Please turn on location services on your device.',
      );
    }

    // Check location permission.
    var perm = await Geolocator.checkPermission();

    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }

    if (perm == LocationPermission.denied) {
      throw const LocationException(
        'Location permission denied. You can search by city / area instead.',
      );
    }

    if (perm == LocationPermission.deniedForever) {
      throw const LocationException(
        'Location permission is blocked. Enable it from app settings or search by city / area.',
      );
    }

    // Get current GPS position.
    Position pos;

    try {
      pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
    } catch (e) {
      throw LocationException(
        'Unable to get current location: $e',
      );
    }

    var label = 'Current location';

    // Convert coordinates into readable address.
    try {
      final marks = await _geocoding.placemarkFromCoordinates(
        pos.latitude,
        pos.longitude,
      );

      if (marks.isNotEmpty) {
        final p = marks.first;

        final city = (p.locality?.isNotEmpty ?? false)
            ? p.locality!
            : (p.subAdministrativeArea?.isNotEmpty ?? false)
            ? p.subAdministrativeArea!
            : (p.administrativeArea ?? '');

        final parts = [
          city,
          p.country ?? '',
        ].where((s) => s.trim().isNotEmpty).toList();

        if (parts.isNotEmpty) {
          label = parts.join(', ');
        }
      }
    } catch (e) {
      debugPrint('Geocoding error: $e');
    }

    return LocationResult(
      pos.latitude,
      pos.longitude,
      label,
    );
  }

  /// Calculates distance between two coordinates in kilometers.

  static double distanceKm(
      double lat1,
      double lng1,
      double lat2,
      double lng2,
      ) {
    return Geolocator.distanceBetween(
      lat1,
      lng1,
      lat2,
      lng2,
    ) / 1000;
  }
}
