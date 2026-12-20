import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/bloc/session_bloc.dart';
import '../../../onboarding/data/dummy_face_check.dart';
import '../../../onboarding/domain/face_check.dart';
import '../../../onboarding/presentation/face_bloc.dart';
import '../../../onboarding/presentation/face_check_view.dart';
import '../../../profiles/data/dummy_profile_repository.dart';
import '../../../profiles/domain/profile.dart';
import 'connect_telegram.dart';

class _Page extends StatelessWidget {
  const _Page(this.title, this.children);
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(
      child: ListView(padding: const EdgeInsets.all(20), children: children),
    ),
  );
}

class TelegramPage extends StatelessWidget {
  const TelegramPage({super.key});

  @override
  Widget build(BuildContext context) => _Page('Telegram', [
    const Text('Matches can reach you there once you both agree.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
    const SizedBox(height: 16),
    TelegramCard(
      handle: context.watch<SessionBloc>().state.telegram,
      onChanged: (h) => context.read<SessionBloc>().add(TelegramChanged(h)),
    ),
  ]);
}

class VerificationPage extends StatelessWidget {
  const VerificationPage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.watch<SessionBloc>().state.me;
    return RepositoryProvider<FaceCheckRepository>(
      create: (_) => DummyFaceCheck(),
      child: BlocProvider(
        create: (c) => FaceBloc(c.read<FaceCheckRepository>()),
        child: _Page('ID verification', [
          FaceIntro(preview: samplePhotos(me.gender).first, verified: me.verified, onVerified: () => context.read<SessionBloc>().add(FaceVerified())),
        ]),
      ),
    );
  }
}

/// Pairing code for a web session (demo only).
class WebLoginPage extends StatefulWidget {
  const WebLoginPage({super.key});
  @override
  State<WebLoginPage> createState() => _WebLoginPageState();
}

class _WebLoginPageState extends State<WebLoginPage> {
  String _code = _newCode();

  static String _newCode() => '${100000 + Random().nextInt(900000)}';

  @override
  Widget build(BuildContext context) => _Page('Login to web', [
    const Text('Enter this code on the web sign-in page. This is a demo, so no website is connected.', textAlign: TextAlign.center),
    const SizedBox(height: 20),
    AppCard(
      child: Column(
        children: [
          const Icon(Icons.computer_rounded, size: 56, color: AppColors.peach),
          const SizedBox(height: 14),
          Text(_code, style: display(36).copyWith(letterSpacing: 8)),
        ],
      ),
    ),
    const SizedBox(height: 16),
    AppButton(
      'Copy code',
      icon: Icons.copy_rounded,
      onTap: () {
        Clipboard.setData(ClipboardData(text: _code));
        showToast(context, 'Code copied', icon: Icons.copy_rounded);
      },
    ),
    const SizedBox(height: 10),
    AppButton('New code', icon: Icons.refresh_rounded, tone: ButtonTone.outline, onTap: () => setState(() => _code = _newCode())),
  ]);
}

class HowToUsePage extends StatelessWidget {
  const HowToUsePage({super.key});

  @override
  Widget build(BuildContext context) {
    final gender = context.watch<SessionBloc>().state.gender;
    final steps = [
      (Icons.verified_user_outlined, 'Get verified', 'A short selfie check keeps every member real.'),
      (Icons.badge_outlined, 'Complete About me', 'A fuller profile gets better answers.'),
      if (gender.canInvite) (Icons.send_rounded, 'Invite someone', 'Only they see it, and it lasts 48 hours.'),
      if (gender != Gender.male) (Icons.mail_outline_rounded, 'Answer invitations', 'Accept or decline. You are in control.'),
      (Icons.favorite_outline_rounded, 'Match and talk', 'Find matches and chats under Invitations.'),
      (Icons.send_outlined, 'Move to WhatsApp or Telegram', 'Contacts unlock only when you both agree.'),
    ];
    return _Page('How To Use', [
      for (final (i, (icon, title, body)) in steps.indexed)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: AppCard(
            child: Row(
              children: [
                CircleAvatar(backgroundColor: AppColors.plumMid, child: Icon(icon, color: AppColors.peach)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${i + 1}. $title', style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(body, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      AppButton('Safety tips and FAQ', icon: Icons.health_and_safety_outlined, tone: ButtonTone.outline, onTap: () => Navigator.pushNamed(context, Routes.help)),
    ]);
  }
}
