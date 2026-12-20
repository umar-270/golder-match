import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/face_check.dart';
import 'face_bloc.dart';

/// Explains the selfie check, asks for the camera and opens the scan.
class FaceIntro extends StatelessWidget {
  const FaceIntro({super.key, required this.preview, required this.verified, required this.onVerified});

  /// Stands in for the camera feed.
  final String preview;
  final bool verified;
  final VoidCallback onVerified;

  Future<void> _allow(BuildContext context) async {
    final bloc = context.read<FaceBloc>();
    if (!bloc.state.allowed) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('"Golden Match" would like to access the camera'),
          content: const Text('The camera is used once, for your selfie check.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Don't allow")),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Allow')),
          ],
        ),
      );
      bloc.add(CameraAnswered(allowed: yes ?? false));
      if (yes != true || !context.mounted) return;
    }
    final done = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => BlocProvider(create: (_) => FaceBloc(context.read<FaceCheckRepository>())..add(CameraAnswered(allowed: true)), child: _ScanPage(preview)),
      ),
    );
    if (done ?? false) onVerified();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<FaceBloc, FaceState>(
    builder: (context, state) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(verified ? "You're verified" : 'Everyone is verified', textAlign: TextAlign.center, style: display(27, weight: FontWeight.w400)),
        const SizedBox(height: 6),
        const Text('10-second selfie check', textAlign: TextAlign.center, style: TextStyle(color: AppColors.text)),
        const SizedBox(height: 18),
        Center(
          child: SizedBox(
            width: 206,
            height: 200,
            child: Stack(
              children: [
                Positioned(left: 3, child: PulseRing(child: Avatar(preview, size: 200, label: preview.startsWith('mono:') ? '' : 'You', ring: true))),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Floating(
                    distance: 6,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.plumMid, border: Border.all(color: AppColors.peach), boxShadow: roseGlow(.6)),
                      child: const Icon(Icons.verified_user_outlined, color: AppColors.gold, size: 34),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, (icon, title)) in const [
                (Icons.timer_outlined, '10 seconds'),
                (Icons.visibility_off_outlined, 'Never shown'),
                (Icons.lock_outline_rounded, 'No video kept'),
              ].indexed)
                FadeSlideIn(
                  index: i,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, color: AppColors.gold),
                        const SizedBox(width: 16),
                        Text(title, style: const TextStyle(color: AppColors.text, fontSize: 15)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (state.denied)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Text('Camera access is needed for the check. Tap the button to try again.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.danger)),
          ),
        const SizedBox(height: 8),
        if (!verified) AppButton(state.allowed ? 'Start selfie check' : 'Allow Camera', onTap: () => _allow(context)),
      ],
    ),
  );
}

class _ScanPage extends StatelessWidget {
  const _ScanPage(this.preview);
  final String preview;

  static const _flash = [Color(0xFFFF4D6D), Color(0xFF4DD4AC), Color(0xFF5B8CFF), Color(0xFFFFD166), Color(0xFFB57BFF), Color(0xFFFFFFFF)];

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: SystemUiOverlayStyle.light,
    child: BlocBuilder<FaceBloc, FaceState>(
      builder: (context, s) {
        final holding = s.stage == FaceStage.holdStill;
        final tint = holding ? _flash[(s.progress * _flash.length).round() % _flash.length] : AppColors.rose;
        final zoom = switch (s.stage) {
          FaceStage.ready || FaceStage.centering => 1.0,
          FaceStage.moveCloser => 1 + s.progress * .35,
          _ => 1.35,
        };
        final title = switch (s.stage) {
          FaceStage.ready => 'Position your face in the frame',
          FaceStage.centering => 'Center your face',
          FaceStage.moveCloser => 'Move closer',
          FaceStage.holdStill => 'Hold still',
          FaceStage.verifying => 'Verifying…',
          FaceStage.success => "You're verified",
        };
        return AppBackground(
          child: Scaffold(
          body: AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            color: holding ? tint.withValues(alpha: .45) : Colors.transparent,
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, box) {
                  final height = (box.maxHeight * .52).clamp(160.0, 400.0);
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: box.maxHeight),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Row(
                            children: [
                              const CloseButton(color: AppColors.text),
                              const Spacer(),
                              const Text('Demo camera', style: TextStyle(color: AppColors.muted, fontSize: 12)),
                              const SizedBox(width: 16),
                            ],
                          ),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            width: height * .75,
                            height: height,
                            decoration: ShapeDecoration(shape: OvalBorder(side: BorderSide(color: tint, width: 4))),
                            padding: const EdgeInsets.all(5),
                            child: ClipOval(
                              child: AnimatedScale(
                                duration: const Duration(milliseconds: 220),
                                scale: zoom,
                                child: SizedBox.expand(child: NetImage(preview, label: preview.startsWith('mono:') ? '' : 'You')),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Column(
                              children: [
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 250),
                                  child: Text(title, key: ValueKey(title), textAlign: TextAlign.center, style: display(22)),
                                ),
                                const SizedBox(height: 16),
                                switch (s.stage) {
                                  FaceStage.ready => AppButton('Start', tone: ButtonTone.rose, onTap: () => context.read<FaceBloc>().add(ScanStarted())),
                                  FaceStage.moveCloser || FaceStage.holdStill => ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: LinearProgressIndicator(value: s.progress, minHeight: 9, backgroundColor: Colors.white24, color: tint),
                                  ),
                                  FaceStage.verifying => const CircularProgressIndicator(color: AppColors.rose),
                                  FaceStage.success => Column(
                                    children: [
                                      const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 48),
                                      const SizedBox(height: 14),
                                      AppButton('Continue', tone: ButtonTone.rose, onTap: () => Navigator.pop(context, true)),
                                    ],
                                  ),
                                  FaceStage.centering => const Text('Keep your eyes on the screen', style: TextStyle(color: Colors.white70)),
                                },
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        );
      },
    ),
  );
}
