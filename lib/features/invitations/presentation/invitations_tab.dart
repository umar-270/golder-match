import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/presentation/bloc/session_bloc.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/presentation/profile_widgets.dart';
import '../../shell/presentation/shell_page.dart';
import '../domain/invitation.dart';
import '../../account/presentation/bloc/settings_bloc.dart';
import '../../chat/presentation/chat_bloc.dart';
import '../../notifications/presentation/notification_bloc.dart';
import '../../discover/presentation/bloc/discover_bloc.dart';
import '../../matches/presentation/matches_tab.dart';
import 'invitation_bloc.dart';

/// Invitations, matches and chats in one place.
class InvitationsTab extends StatelessWidget {
  const InvitationsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionBloc>().state;
    final me = session.me;
    final canInvite = session.gender.canInvite;
    final receives = session.gender != Gender.male;
    final mine = context.watch<InvitationBloc>().state.visibleTo(me.id, context.watch<SettingsBloc>().state.blocked);
    final everSent = mine.any((i) => i.fromId == me.id);
    final sent = mine.where((i) => i.fromId == me.id && i.status != InviteStatus.accepted).toList();
    final received = mine.where((i) => i.toId == me.id && i.status != InviteStatus.accepted).toList();
    
    Widget list(List<Invitation> items, Widget empty) => items.isEmpty
        ? empty
        : ListView.builder(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
            itemCount: items.length,
            itemBuilder: (_, i) => FadeSlideIn(key: ValueKey(items[i].key), index: i, child: _InviteCard(items[i])),
          );

    final unreadChats = context.watch<ChatBloc>().state.unread;
    final chatCount = mine.where((i) => i.status == InviteStatus.accepted).fold(0, (sum, i) => sum + (unreadChats[i.key] ?? 0));
    final notices = context.watch<NotificationBloc>().state.where((n) => !n.read && (session.isMale ? n.forMen : n.forWomen)).length;

    Widget action(String tooltip, IconData icon, int count, VoidCallback onTap) => Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(tooltip: tooltip, onPressed: onTap, icon: Icon(icon, color: AppColors.text, size: 27)),
        Positioned(right: 4, top: 4, child: IgnorePointer(child: CountBadge(count))),
      ],
    );

    return DefaultTabController(
      key: ValueKey(session.gender),
      length: 3,
      initialIndex: canInvite ? 0 : 1,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 8, 10),
            child: Row(
              children: [
                Expanded(child: Text('Invitations', style: display(28))),
                action('Chats', Icons.chat_bubble_outline_rounded, chatCount, () => context.read<NavBloc>().add(TabSelected(4))),
                action('Notifications', Icons.notifications_none_rounded, notices, () => Navigator.pushNamed(context, Routes.notifications)),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            height: 50,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(30), border: Border.all(color: roseEdge()), color: AppColors.plum.withValues(alpha: .4)),
            child: TabBar(
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              indicator: BoxDecoration(gradient: AppGradients.rose, borderRadius: BorderRadius.circular(30), boxShadow: roseGlow(.5)),
              splashBorderRadius: BorderRadius.circular(30),
              labelColor: AppColors.plum,
              unselectedLabelColor: AppColors.text,
              labelStyle: const TextStyle(fontWeight: FontWeight.w700),
              tabs: const [Tab(text: 'Sent'), Tab(text: 'Received'), Tab(text: 'Accepted')],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                list(
                  sent,
                  !canInvite
                      ? const EmptyState(icon: Icons.send_outlined, title: 'Invitations come to you', message: 'Women receive invitations and choose who to accept.')
                      : everSent
                      ? const EmptyState(icon: Icons.send_outlined, title: 'Nothing waiting', message: 'Accepted invitations are under Accepted.')
                      : const _NoInvites(),
                ),
                list(
                  received,
                  receives
                      ? const EmptyState(icon: Icons.mail_outline_rounded, title: 'All caught up', message: 'New invitations will appear here.')
                      : const EmptyState(icon: Icons.mail_outline_rounded, title: 'You do the inviting', message: 'Men send invitations. Replies show under Accepted.'),
                ),
                const MatchesView(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// First-time state: nobody invited yet.
class _NoInvites extends StatelessWidget {
  const _NoInvites();

  @override
  Widget build(BuildContext context) {
    final gender = context.read<SessionBloc>().state.gender;
    final people = context.watch<DiscoverBloc>().state.all.where((p) => p.gender == gender.seeks).take(3).toList();

    // Sides first, so the larger centre photo sits on top; each scales in after the last.
    Widget photo(int order, int person, double size, double left) => Positioned(
      left: left,
      top: (150 - size) / 2 + 20,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: 450 + order * 220),
        curve: Interval(order * 220 / (450 + order * 220), 1, curve: Curves.easeOutBack),
        builder: (_, v, child) => Transform.scale(scale: v, child: child),
        child: Avatar(people[person].photo, size: size, label: people[person].name, ring: true),
      ),
    );

    return EmptyState(
      icon: Icons.send_outlined,
      art: Floating(
        child: SizedBox(
          width: 300,
          height: 190,
          child: Stack(
            children: [
              if (people.length == 3) ...[photo(0, 0, 100, 0), photo(1, 2, 100, 200), photo(2, 1, 150, 75)],
              const Positioned(right: 36, top: 0, child: HeartBubble()),
            ],
          ),
        ),
      ),
      title: "You haven't invited\nanyone yet",
      message: "Don't wait. Invite someone today!",
      action: 'Invite Now',
      actionIcon: Icons.send_outlined,
      onAction: () => context.read<NavBloc>().add(TabSelected(0)),
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard(this.inv);
  final Invitation inv;

  @override
  Widget build(BuildContext context) {
    final me = context.read<SessionBloc>().state.me;
    final other = context.read<ProfileRepository>().byId(inv.partnerOf(me.id));
    final outgoing = inv.fromId == me.id;
    var (status, color, icon) = switch (inv.status) {
      InviteStatus.pending => (outgoing ? 'Sent' : 'Pending', AppColors.warning, Icons.schedule_rounded),
      InviteStatus.accepted => ('Accepted', AppColors.success, Icons.check_circle_rounded),
      InviteStatus.declined => ('Declined', AppColors.danger, Icons.cancel_rounded),
    };
    if (inv.expired) (status, color, icon) = ('Expired', AppColors.muted, Icons.timer_off_rounded);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: AppCard(
        padding: const EdgeInsets.all(14),
        onTap: () => me.gender.canInvite || inv.live
            ? Navigator.pushNamed(context, Routes.detail, arguments: DetailArgs(other.id))
            : showToast(context, 'This profile is no longer available', icon: Icons.lock_outline_rounded),
        child: Column(
          children: [
            Row(
              children: [
                Avatar(other.photo, size: 60, label: other.name, online: other.online),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text('${other.name}, ${other.age}', maxLines: 1, overflow: TextOverflow.ellipsis, style: display(15)),
                          ),
                          if (other.verified) const Padding(padding: EdgeInsets.only(left: 4), child: VerifiedBadge(size: 15)),
                        ],
                      ),
                      Text('${other.city} · ${timeAgo(inv.time)}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          Pill(status, icon: icon, color: color),
                          if (inv.status == InviteStatus.pending && !inv.expired) ExpiryChip(inv),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (inv.note.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.plum.withValues(alpha: .55), borderRadius: BorderRadius.circular(16)),
                child: Text('"${inv.note}"', style: const TextStyle(fontStyle: FontStyle.italic, fontSize: 13)),
              ),
            if (inv.status == InviteStatus.pending && !inv.expired) ...[
              const SizedBox(height: 12),
              Row(
                children: outgoing
                    ? [
                        Expanded(
                          child: AppButton(
                            'Withdraw',
                            height: 44,
                            tone: ButtonTone.outline,
                            onTap: () => context.read<InvitationBloc>().add(InvitationWithdrawn(inv)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppButton(
                            'Demo: accept',
                            height: 44,
                            tone: ButtonTone.rose,
                            onTap: () => respondToInvitation(context, inv, other, accept: true, simulated: true),
                          ),
                        ),
                      ]
                    : [
                        Expanded(
                          child: AppButton(
                            'Decline',
                            height: 44,
                            tone: ButtonTone.danger,
                            onTap: () => respondToInvitation(context, inv, other, accept: false),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppButton('Accept', height: 44, onTap: () => respondToInvitation(context, inv, other, accept: true)),
                        ),
                      ],
              ),
            ],
            if (inv.status == InviteStatus.accepted) ...[
              const SizedBox(height: 12),
              AppButton(
                'Open chat',
                height: 44,
                icon: Icons.chat_bubble_rounded,
                onTap: () => Navigator.pushNamed(context, Routes.chat, arguments: other.id),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
