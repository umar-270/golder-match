import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../errors.dart';
import '../theme/app_theme.dart';

/// Pictures the member took live in the app's documents folder and are referred to as `file:name`,
/// because the absolute path of that folder can change between installs on iOS.
class PhotoFiles {
  static const _scheme = 'file:';
  static String directory = '';

  static bool isLocal(String ref) => ref.startsWith(_scheme);
  static String path(String ref) => '$directory/${ref.substring(_scheme.length)}';
  static String ref(String fileName) => '$_scheme$fileName';

  static Future<void> init() async {
    final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/photos');
    await dir.create(recursive: true);
    directory = dir.path;
  }

  static Future<void> clear() async {
    if (directory.isEmpty) return;
    final dir = Directory(directory);
    if (!dir.existsSync()) return;
    for (final f in dir.listSync()) {
      await f.delete();
    }
  }
}

enum PhotoSource { camera, gallery }

abstract class PhotoService {
  /// Returns a `file:` reference, or null when the member cancels.
  Future<String?> pick(PhotoSource source, {bool crop = true, bool frontCamera = false});
}

class DevicePhotoService implements PhotoService {
  final _picker = ImagePicker();

  @override
  Future<String?> pick(PhotoSource source, {bool crop = true, bool frontCamera = false}) async {
    try {
      final picked = await _picker.pickImage(
        source: source == PhotoSource.camera ? ImageSource.camera : ImageSource.gallery,
        preferredCameraDevice: frontCamera ? CameraDevice.front : CameraDevice.rear,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
        requestFullMetadata: false,
      );
      if (picked == null) return null;
      var path = picked.path;
      if (crop) {
        final cropped = await ImageCropper().cropImage(
          sourcePath: path,
          aspectRatio: const CropAspectRatio(ratioX: 4, ratioY: 5),
          compressQuality: 85,
          uiSettings: [
            AndroidUiSettings(
              toolbarTitle: 'Crop photo',
              toolbarColor: AppColors.plum,
              toolbarWidgetColor: AppColors.text,
              backgroundColor: AppColors.plumDeep,
              activeControlsWidgetColor: AppColors.rose,
              lockAspectRatio: true,
              hideBottomControls: true,
            ),
            IOSUiSettings(title: 'Crop photo', aspectRatioLockEnabled: true, resetAspectRatioEnabled: false),
          ],
        );
        if (cropped == null) return null;
        path = cropped.path;
      }
      final name = '${DateTime.now().microsecondsSinceEpoch}.jpg';
      await File(path).copy('${PhotoFiles.directory}/$name');
      return PhotoFiles.ref(name);
    } on PlatformException catch (e) {
      if (source == PhotoSource.camera && e.code == 'no_available_camera') {
        throw const AppException('no_camera', 'This device has no camera. Choose from the gallery instead.');
      }
      throw const AppException('photo_failed', 'That photo could not be opened. Try another one.');
    }
  }
}
