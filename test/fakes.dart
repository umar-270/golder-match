import 'package:golden_match/app/dependencies.dart';
import 'package:golden_match/core/errors.dart';
import 'package:golden_match/core/services/location_service.dart';
import 'package:golden_match/core/services/permission_service.dart';
import 'package:golden_match/core/services/photo_service.dart';
import 'package:golden_match/core/storage/stores.dart';

class FakePermissions implements PermissionService {
  PermissionResult result = PermissionResult.granted;
  int settingsOpened = 0;

  @override
  Future<PermissionResult> status(AppPermission permission) async => result;
  @override
  Future<PermissionResult> request(AppPermission permission) async => result;
  @override
  Future<void> openSettings() async => settingsOpened++;
}

class FakePhotos implements PhotoService {
  int taken = 0;

  @override
  Future<String?> pick(PhotoSource source, {bool crop = true, bool frontCamera = false}) async => 'file:${taken++}.jpg';
}

class FakeLocation implements LocationService {
  bool fails = false;

  @override
  Future<LocationFix> current() async {
    if (fails) throw const AppException('location_off', 'Location services are off.');
    return const LocationFix(24.86, 67.0, 'Karachi');
  }
}

Dependencies fakeDependencies({MemoryStore? prefs, MemorySecureStore? secure}) => Dependencies.mock(
  prefs: prefs ?? MemoryStore(),
  secure: secure ?? MemorySecureStore(),
  permissions: FakePermissions(),
  photos: FakePhotos(),
  location: FakeLocation(),
  latency: Duration.zero,
  splash: Duration.zero,
);
