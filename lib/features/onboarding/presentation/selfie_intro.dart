import 'package:flutter/material.dart';

import '../../../core/services/photo_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/device_actions.dart';
import '../../../core/widgets/widgets.dart';
import '../../profiles/domain/profile.dart';

/// Takes the verification selfie with the front camera. Only the server can mark it verified.
class SelfieIntro extends StatelessWidget {
  const SelfieIntro({super.key, required this.selfie, required this.status, required this.onTaken, this.busy = false});
  final String? selfie;
  final Verification status;
  final bool busy;
  final ValueChanged<String> onTaken;

  Future<void> _take(BuildContext context) async {
    final picked = await takePhoto(context, PhotoSource.camera, crop: false, frontCamera: true);
    if (picked != null) onTaken(picked);
  }

  @override
  Widget build(BuildContext context) {
    final (title, sub) = switch (status) {
      Verification.verified => ("You're verified", 'Your badge is showing on your profile.'),
      Verification.pending => ('Under review', 'We will let you know when your selfie has been checked.'),
      Verification.none => (selfie == null ? 'Get verified' : 'Selfie ready', 'A quick selfie, reviewed by our team.'),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, textAlign: TextAlign.center, style: display(27, weight: FontWeight.w400)),
        const SizedBox(height: 6),
        Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.text)),
        const SizedBox(height: 18),
        Center(
          child: selfie == null
              ? GlassOrb(icon: status == Verification.pending ? Icons.hourglass_top_rounded : Icons.verified_user_outlined, size: 160)
              : PulseRing(child: Avatar(selfie!, size: 190, label: 'You', ring: true)),
        ),
        const SizedBox(height: 18),
        for (final (icon, text) in const [
          (Icons.face_rounded, 'Look straight at the camera'),
          (Icons.wb_sunny_outlined, 'Use good light'),
          (Icons.visibility_off_outlined, 'Never shown to other members'),
        ])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: AppColors.gold),
                const SizedBox(width: 14),
                Flexible(child: Text(text, style: const TextStyle(color: AppColors.text))),
              ],
            ),
          ),
        const SizedBox(height: 12),
        if (status == Verification.none)
          AppButton(selfie == null ? 'Take selfie' : 'Retake selfie', icon: Icons.photo_camera_outlined, busy: busy, onTap: () => _take(context)),
      ],
    );
  }
}
