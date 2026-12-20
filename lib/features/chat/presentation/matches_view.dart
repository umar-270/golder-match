import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/match.dart';
import 'matches_cubit.dart';

const _channels = [('whatsapp', 'WhatsApp', Icons.call_rounded, AppColors.success), ('telegram', 'Telegram', Icons.send_rounded, Color(0xFF6FC3F5))];

class MatchesView extends StatelessWidget {
  const MatchesView({super.key});

  Future<void> _share(BuildContext context, Match m, String channel, String app) async {
    final matches = context.read<MatchesCubit>();
    final ok = await confirm(
      context,
      title: 'Share on $app?',
      message: '${m.profile.firstName} will receive a request. Contacts are revealed only if you both agree.',
      yes: 'Send request',
    );
    if (!ok) return;
    final error = await matches.requestContact(m.id, channel);
    if (context.mounted) showToast(context, error ?? '$app request sent to ${m.profile.firstName}', icon: Icons.lock_open_rounded);
  }

  Widget _card(BuildContext context, Match m) {
    final p = m.profile;
    return AppCard(
      gradient: AppGradients.glass,
      child: Column(
        children: [
          Pressable(
            onTap: () => Navigator.pushNamed(context, Routes.detailOf(p.id)),
            child: Row(
              children: [
                Avatar(p.photo, size: 72, label: p.name, online: p.online),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${p.name}, ${p.age}', maxLines: 1, overflow: TextOverflow.ellipsis, style: display(17, color: AppColors.text)),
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
          AppButton('Start chatting', tone: ButtonTone.rose, icon: Icons.chat_bubble_rounded, onTap: () => Navigator.pushNamed(context, Routes.chatWith(m.id))),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final (channel, app, icon, color) in _channels)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Pill(
                      app,
                      icon: icon,
                      color: color,
                      selected: true,
                      onTap: m.contactRequests.containsKey(channel) ? null : () => _share(context, m, channel, app),
                    ),
                  ),
                ),
            ],
          ),
          for (final (channel, app, _, _) in _channels)
            if (m.contactRequests.containsKey(channel))
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Glass(
                  child: Row(
                    children: [
                      Icon(m.contactRequests[channel] == null ? Icons.hourglass_top_rounded : Icons.check_circle_rounded, color: AppColors.rose),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          m.contactRequests[channel] == null
                              ? 'Waiting for ${p.firstName} to agree on $app'
                              : '$app: ${m.contactRequests[channel]}',
                          style: const TextStyle(color: AppColors.text, fontSize: 12.5),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AsyncView<MatchesCubit, List<Match>>(
    skeleton: const ListSkeleton(height: 200, count: 3),
    isEmpty: (m) => m.isEmpty,
    empty: const EmptyState(icon: Icons.favorite_border_rounded, title: 'No matches yet', message: 'A match appears once an invitation is accepted.'),
    builder: (context, matches) => ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
      itemCount: matches.length,
      itemBuilder: (context, i) => FadeSlideIn(
        key: ValueKey(matches[i].id),
        index: i,
        child: Padding(padding: const EdgeInsets.only(bottom: 16), child: _card(context, matches[i])),
      ),
    ),
  );
}
