import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../app/dependencies.dart';
import '../errors.dart';
import '../services/permission_service.dart';
import '../services/photo_service.dart';
import '../theme/app_theme.dart';
import 'widgets.dart';

const _names = {
  AppPermission.camera: ('Camera', 'take photos'),
  AppPermission.photos: ('Photos', 'choose your pictures'),
  AppPermission.location: ('Location', 'show people near you'),
  AppPermission.notifications: ('Notifications', 'tell you about invitations and messages'),
};

/// Asks for a permission. A refusal explains itself; a permanent one offers the Settings app.
Future<bool> ensurePermission(BuildContext context, AppPermission permission) async {
  final service = context.read<Dependencies>().permissions;
  final result = await service.request(permission);
  if (result == PermissionResult.granted) return true;
  if (!context.mounted) return false;
  final (name, use) = _names[permission]!;
  if (result == PermissionResult.denied) {
    showToast(context, '$name access is needed to $use.', icon: Icons.lock_outline_rounded);
    return false;
  }
  final open = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('$name is turned off', style: display(20)),
      content: Text('To $use, allow $name for this app in Settings.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not now')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Open Settings')),
      ],
    ),
  );
  if (open ?? false) await service.openSettings();
  return false;
}

/// Permission, camera or gallery, then crop. Null when nothing was chosen.
Future<String?> takePhoto(BuildContext context, PhotoSource source, {bool crop = true, bool frontCamera = false}) async {
  final permission = source == PhotoSource.camera ? AppPermission.camera : AppPermission.photos;
  if (!await ensurePermission(context, permission) || !context.mounted) return null;
  try {
    return await context.read<Dependencies>().photos.pick(source, crop: crop, frontCamera: frontCamera);
  } catch (e) {
    if (context.mounted) showToast(context, errorText(e), icon: Icons.error_outline_rounded);
    return null;
  }
}

Future<PhotoSource?> choosePhotoSource(BuildContext context) => showModalBottomSheet<PhotoSource>(
  context: context,
  builder: (ctx) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 16),
        Text('Add Photo', style: display(19)),
        ListTile(
          leading: const Icon(Icons.photo_library_outlined, color: AppColors.peach),
          title: const Text('Upload from Gallery'),
          onTap: () => Navigator.pop(ctx, PhotoSource.gallery),
        ),
        ListTile(
          leading: const Icon(Icons.photo_camera_outlined, color: AppColors.peach),
          title: const Text('Use Camera'),
          onTap: () => Navigator.pop(ctx, PhotoSource.camera),
        ),
        const SizedBox(height: 8),
      ],
    ),
  ),
);
