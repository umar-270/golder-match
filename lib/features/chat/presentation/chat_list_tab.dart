import 'package:flutter/material.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/widgets.dart';
import '../../profiles/presentation/profile_widgets.dart';
import '../domain/match.dart';
import 'matches_cubit.dart';

class ChatListView extends StatelessWidget {
  const ChatListView({super.key, required this.empty});
  final Widget empty;

  @override
  Widget build(BuildContext context) => AsyncView<MatchesCubit, List<Match>>(
    isEmpty: (m) => m.isEmpty,
    empty: empty,
    builder: (context, matches) => ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
      itemCount: matches.length,
      itemBuilder: (_, i) {
        final m = matches[i];
        final p = m.profile;
        final unread = m.unreadCount;
        return FadeSlideIn(
          key: ValueKey(m.id),
          index: i,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: AppCard(
              padding: const EdgeInsets.all(14),
              onTap: () => Navigator.pushNamed(context, Routes.chatWith(m.id)),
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
                          m.lastMessage?.preview ?? 'Say hello 👋',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: unread > 0 ? AppColors.text : AppColors.muted, fontWeight: unread > 0 ? FontWeight.w700 : FontWeight.w400),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(timeAgo(m.lastActivity), style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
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
  );
}
