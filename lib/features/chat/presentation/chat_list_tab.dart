import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/presentation/bloc/session_bloc.dart';
import '../../invitations/presentation/invitation_bloc.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/presentation/profile_widgets.dart';
import '../../account/presentation/bloc/settings_bloc.dart';
import '../../invitations/domain/invitation.dart';
import 'chat_bloc.dart';

String previewText(String text) => text.startsWith('img:') ? '📷 Photo' : text;

class ChatListView extends StatelessWidget {
  const ChatListView({super.key, required this.empty});
  final Widget empty;

  @override
  Widget build(BuildContext context) {
    final me = context.watch<SessionBloc>().state.me;
    final chat = context.watch<ChatBloc>().state;
    final repo = context.read<ProfileRepository>();
    final threads = context.watch<InvitationBloc>().state.visibleTo(me.id, context.watch<SettingsBloc>().state.blocked).where((i) => i.status == InviteStatus.accepted).toList()
      ..sort((a, b) {
        DateTime last(x) => chat.messages(x.key).lastOrNull?.time ?? x.time;
        return last(b).compareTo(last(a));
      });

    return Column(
      children: [
        Expanded(
          child: threads.isEmpty
              ? empty
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
                  itemCount: threads.length,
                  itemBuilder: (_, i) {
                    final t = threads[i];
                    final p = repo.byId(t.partnerOf(me.id));
                    final last = chat.messages(t.key).lastOrNull;
                    final unread = chat.unread[t.key] ?? 0;
                    return FadeSlideIn(
                      key: ValueKey(t.key),
                      index: i,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: AppCard(
                          padding: const EdgeInsets.all(14),
                          onTap: () => Navigator.pushNamed(context, Routes.chat, arguments: p.id),
                          child: Row(
                            children: [
                              Avatar(p.photo, size: 58, label: p.name, online: p.online),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: display(15)),
                                    const SizedBox(height: 4),
                                    Text(
                                      chat.typing.contains(t.key) ? 'typing…' : (last == null ? 'Say hello 👋' : previewText(last.text)),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: unread > 0 ? AppColors.text : AppColors.muted,
                                        fontWeight: unread > 0 ? FontWeight.w700 : FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(timeAgo(last?.time ?? t.time), style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                                  const SizedBox(height: 6),
                                  CountBadge(unread),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
