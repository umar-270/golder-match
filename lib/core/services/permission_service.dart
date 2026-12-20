import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

enum AppPermission { camera, photos, location, notifications }

enum PermissionResult { granted, denied, permanentlyDenied }

abstract class PermissionService {
  Future<PermissionResult> status(AppPermission permission);
  Future<PermissionResult> request(AppPermission permission);
  Future<void> openSettings();
}

class DevicePermissionService implements PermissionService {
  /// Android's system photo picker needs no permission, so there is nothing to ask for there.
  Permission? _platform(AppPermission p) => switch (p) {
    AppPermission.camera => Permission.camera,
    AppPermission.photos => defaultTargetPlatform == TargetPlatform.iOS ? Permission.photos : null,
    AppPermission.location => Permission.locationWhenInUse,
    AppPermission.notifications => Permission.notification,
  };

  PermissionResult _result(PermissionStatus s) => s.isGranted || s.isLimited || s.isProvisional
      ? PermissionResult.granted
      : s.isPermanentlyDenied || s.isRestricted
      ? PermissionResult.permanentlyDenied
      : PermissionResult.denied;

  @override
  Future<PermissionResult> status(AppPermission permission) async {
    final p = _platform(permission);
    return p == null ? PermissionResult.granted : _result(await p.status);
  }

  @override
  Future<PermissionResult> request(AppPermission permission) async {
    final p = _platform(permission);
    return p == null ? PermissionResult.granted : _result(await p.request());
  }

  @override
  Future<void> openSettings() => openAppSettings();
}
