import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import '../errors.dart';

class LocationFix {
  const LocationFix(this.latitude, this.longitude, this.city);
  final double latitude, longitude;

  /// Empty when the position could not be turned into a place name.
  final String city;
}

abstract class LocationService {
  /// Call only after the location permission is granted.
  Future<LocationFix> current();
}

class DeviceLocationService implements LocationService {
  @override
  Future<LocationFix> current() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const AppException('location_off', 'Location services are off. Turn them on and try again.');
    }
    final Position position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.medium, timeLimit: Duration(seconds: 15)),
      );
    } catch (_) {
      throw const AppException('location_failed', 'We could not find your location. Try again or type your city.');
    }
    var city = '';
    try {
      final places = await Geocoding().placemarkFromCoordinates(position.latitude, position.longitude);
      final place = places.firstOrNull;
      city = <String?>[place?.locality, place?.subAdministrativeArea, place?.administrativeArea].nonNulls.firstWhere((s) => s.isNotEmpty, orElse: () => '');
    } catch (_) {
      // Coordinates are still useful without a name.
    }
    return LocationFix(position.latitude, position.longitude, city);
  }
}
