import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/dependencies.dart';
import '../../../../app/routes.dart';
import '../../../../core/bloc/form_cubit.dart';
import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validation/validators.dart';
import '../../../../core/widgets/async_view.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/session_bloc.dart';
import '../../../onboarding/presentation/selfie_intro.dart';
import '../../../profiles/domain/profile.dart';
import '../../../support/domain/support_repository.dart';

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

  Future<void> _save(BuildContext context, String handle) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final deps = context.read<Dependencies>();
    final session = context.read<SessionBloc>();
    Profile? saved;
    await context.read<FormCubit>().submit(
      () async => saved = await deps.profiles.save(session.state.me.copyWith(telegram: () => handle.isEmpty ? null : handle)),
    );
    if (saved == null) return;
    session.add(ProfileChanged(saved!));
    if (context.mounted) showToast(context, handle.isEmpty ? 'Telegram removed' : 'Telegram username saved');
  }

  @override
  Widget build(BuildContext context) {
    final current = context.watch<SessionBloc>().state.me.telegram;
    return BlocProvider(
      create: (c) => FormCubit({'handle': c.read<SessionBloc>().state.me.telegram ?? ''}),
      child: BlocBuilder<FormCubit, FormData>(
        builder: (context, form) => _Page('Telegram', [
          const Text('Matches can reach you there once you both agree.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
          const SizedBox(height: 16),
          TextFormField(
            initialValue: current,
            autocorrect: false,
            inputFormatters: [Formatters.username, Formatters.max(32)],
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: Validators.telegram,
            decoration: const InputDecoration(labelText: 'Telegram username', prefixText: '@', prefixIcon: Icon(Icons.send_rounded)),
            onChanged: (v) => context.read<FormCubit>().set('handle', v),
          ),
          if (form.error != null)
            Padding(padding: const EdgeInsets.only(top: 8), child: Text(form.error!, style: const TextStyle(color: AppColors.danger))),
          const SizedBox(height: 16),
          AppButton('Save', busy: form.busy, onTap: Validators.telegram(form['handle']) == null && form['handle'] != current ? () => _save(context, form['handle']) : null),
          if (current != null) ...[
            const SizedBox(height: 10),
            AppButton('Disconnect', tone: ButtonTone.outline, onTap: form.busy ? null : () => _save(context, '')),
          ],
        ]),
      ),
    );
  }
}

class VerificationPage extends StatelessWidget {
  const VerificationPage({super.key});

  Future<void> _submit(BuildContext context) async {
    final deps = context.read<Dependencies>();
    final session = context.read<SessionBloc>();
    Profile? saved;
    final form = context.read<FormCubit>();
    await form.submit(() async => saved = await deps.profiles.submitSelfie(form.state['selfie']));
    if (saved != null) session.add(ProfileChanged(saved!));
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<SessionBloc>().state.me;
    return BlocProvider(
      create: (_) => FormCubit(),
      child: BlocBuilder<FormCubit, FormData>(
        builder: (context, form) {
          final selfie = form['selfie'].isEmpty ? null : form['selfie'];
          return _Page('ID verification', [
            SelfieIntro(selfie: selfie, status: me.verification, busy: form.busy, onTaken: (ref) => context.read<FormCubit>().set('selfie', ref)),
            if (form.error != null)
              Padding(padding: const EdgeInsets.only(top: 8), child: Text(form.error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.danger))),
            if (me.verification == Verification.none && selfie != null) ...[
              const SizedBox(height: 10),
              AppButton('Submit for review', tone: ButtonTone.rose, busy: form.busy, onTap: () => _submit(context)),
            ],
          ]);
        },
      ),
    );
  }
}

class WebCodeCubit extends LoadCubit<String> {
  WebCodeCubit(this.repo);
  final SupportRepository repo;

  @override
  Future<String> fetch() => repo.webLoginCode();
}

/// One-time code that signs the member in on the website.
class WebLoginPage extends StatelessWidget {
  const WebLoginPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => WebCodeCubit(c.read<Dependencies>().support)..load(),
    child: Scaffold(
      appBar: AppBar(title: const Text('Login to web')),
      body: SafeArea(
        child: AsyncView<WebCodeCubit, String>(
          skeleton: const ListSkeleton(height: 160, count: 1),
          builder: (context, code) => ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            children: [
              const Text('Enter this code on the web sign-in page.', textAlign: TextAlign.center),
              const SizedBox(height: 20),
              AppCard(
                child: Column(
                  children: [
                    const Icon(Icons.computer_rounded, size: 56, color: AppColors.peach),
                    const SizedBox(height: 14),
                    FittedBox(child: Text(code, style: display(36).copyWith(letterSpacing: 8))),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppButton(
                'Copy code',
                icon: Icons.copy_rounded,
                onTap: () {
                  Clipboard.setData(ClipboardData(text: code));
                  showToast(context, 'Code copied', icon: Icons.copy_rounded);
                },
              ),
              const SizedBox(height: 10),
              AppButton('New code', icon: Icons.refresh_rounded, tone: ButtonTone.outline, onTap: () => context.read<WebCodeCubit>().load()),
            ],
          ),
        ),
      ),
    ),
  );
}

class HowToUsePage extends StatelessWidget {
  const HowToUsePage({super.key});

  @override
  Widget build(BuildContext context) {
    final gender = context.watch<SessionBloc>().state.me.gender;
    final steps = [
      (Icons.verified_user_outlined, 'Get verified', 'A reviewed selfie keeps members real.'),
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
