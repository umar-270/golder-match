import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/presentation/bloc/session_bloc.dart';
import '../../invitations/presentation/invitation_bloc.dart';
import '../../profiles/domain/profile.dart';
import '../../account/presentation/bloc/settings_bloc.dart';
import '../../invitations/domain/invitation.dart';
import 'contact_bloc.dart';

class MatchesView extends StatelessWidget {
  const MatchesView({super.key});

  Future<void> _share(BuildContext context, String app, Profile p) async {
    final key = '$app|${context.read<SessionBloc>().state.me.id}|${p.id}';
    final ok = await confirm(
      context,
      title: 'Share on $app?',
      message: '${p.firstName} will receive a request. Numbers are revealed only if you both agree.',
      yes: 'Send request',
    );
    if (ok && context.mounted) {
      context.read<ContactBloc>().add(ContactRequested(key));
      showToast(context, '$app contact request sent to ${p.firstName}', icon: Icons.lock_open_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<SessionBloc>().state.me;
    final matches = context.watch<InvitationBloc>().state.visibleTo(me.id, context.watch<SettingsBloc>().state.blocked).where((i) => i.status == InviteStatus.accepted).toList();
    final repo = context.read<ProfileRepository>();
    final contacts = context.watch<ContactBloc>().state;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
      children: [
        if (matches.isEmpty)
          const EmptyState(
            icon: Icons.favorite_border_rounded,
            title: 'No matches yet',
            message: 'A match appears once an invitation is accepted.',
          ),
        for (var i = 0; i < matches.length; i++)
          Builder(
            builder: (context) {
              final p = repo.byId(matches[i].partnerOf(me.id));
              return FadeSlideIn(
                key: ValueKey(p.id),
                index: i,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: AppCard(
                    gradient: AppGradients.glass,
                    child: Column(
                      children: [
                        Pressable(
                          onTap: () => Navigator.pushNamed(context, Routes.detail, arguments: DetailArgs(p.id)),
                          child: Row(
                            children: [
                              Avatar(p.photo, size: 72, label: p.name, online: p.online),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${p.name}, ${p.age}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: display(17, color: AppColors.text),
                                    ),
                                    Text(
                                      '${p.city} · ${p.profession}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: AppColors.peach, fontSize: 12.5),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Glass(
                          child: Row(
                            children: [
                              Icon(Icons.lock_open_rounded, color: AppColors.rose),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Chat unlocked. Share contacts when you both feel ready.',
                                  style: TextStyle(color: AppColors.text, fontSize: 12.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        AppButton(
                          'Start chatting',
                          tone: ButtonTone.rose,
                          icon: Icons.chat_bubble_rounded,
                          onTap: () => Navigator.pushNamed(context, Routes.chat, arguments: p.id),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            for (final (app, icon, color) in const [
                              ('WhatsApp', Icons.call_rounded, AppColors.success),
                              ('Telegram', Icons.send_rounded, Color(0xFF6FC3F5)),
                            ])
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: Pill(app, icon: icon, color: color, selected: true, onTap: () => _share(context, app, p)),
                                ),
                              ),
                          ],
                        ),
                        for (final app in const ['WhatsApp', 'Telegram'])
                          if (contacts['$app|${me.id}|${p.id}'] case final agreed?)
                            Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Glass(
                                child: Row(
                                  children: [
                                    Icon(agreed ? Icons.check_circle_rounded : Icons.hourglass_top_rounded, color: AppColors.rose),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        agreed ? '$app unlocked: +00 000 0000000 (demo)' : 'Waiting for ${p.firstName} to agree on $app',
                                        style: const TextStyle(color: AppColors.text, fontSize: 12.5),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
