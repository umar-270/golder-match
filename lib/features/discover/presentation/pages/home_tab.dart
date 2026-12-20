import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../account/presentation/bloc/settings_bloc.dart';
import '../../../auth/presentation/bloc/session_bloc.dart';
import '../../../invitations/domain/invitation.dart';
import '../../../invitations/presentation/invitation_bloc.dart';
import '../../../membership/presentation/membership_bloc.dart';
import '../../../notifications/presentation/notification_bloc.dart';
import '../../../profiles/domain/profile.dart';
import '../../../profiles/presentation/profile_widgets.dart';
import '../bloc/discover_bloc.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionBloc>().state;
    final state = context.watch<DiscoverBloc>().state;
    final blocked = context.watch<SettingsBloc>().state.blocked;
    final scope = context.watch<InvitationBloc>().state.scopeFor(session.me);
    final people = state.visible(session.gender, blocked, null, scope);

    return RefreshIndicator(
      color: AppColors.peach,
      onRefresh: () async {
        final bloc = context.read<DiscoverBloc>()..add(DiscoverRefreshed());
        await bloc.stream.firstWhere((s) => !s.loading);
      },
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
            sliver: SliverList.list(
              children: [
                _Header(me: session.me),
                const SizedBox(height: 14),
                const _SearchRow(),
                const SizedBox(height: 14),
                _Banner(male: session.isMale),
                Row(
                  children: [
                    Expanded(
                      child: SectionTitle(
                        state.loading
                            ? 'Curating for you'
                            : session.gender.canInvite
                            ? '${people.length} introductions'
                            : '${people.length} profiles open to you',
                      ),
                    ),
                    IconButton(
                      tooltip: 'Shortlist',
                      onPressed: () => Navigator.pushNamed(context, Routes.shortlist),
                      icon: const Icon(Icons.favorite_border_rounded),
                    ),
                    IconButton(
                      tooltip: state.grid ? 'List view' : 'Grid view',
                      onPressed: () => context.read<DiscoverBloc>().add(LayoutToggled()),
                      icon: Icon(state.grid ? Icons.view_agenda_outlined : Icons.grid_view_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (state.loading)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              sliver: SliverList.builder(itemCount: 2, itemBuilder: (_, _) => const _Skeleton()),
            )
          else if (state.failed)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.wifi_off_rounded,
                title: 'Something went wrong',
                message: 'We could not load profiles.',
                action: 'Try again',
                onAction: () => context.read<DiscoverBloc>().add(DiscoverRefreshed()),
              ),
            )
          else if (people.isEmpty && scope != null && scope.isEmpty)
            const SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.mail_outline_rounded,
                title: 'No profiles open to you',
                message: 'A man\'s profile appears here only while his invitation to you is open.',
              ),
            )
          else if (people.isEmpty)
            SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.search_off_rounded,
                title: 'No profiles found',
                message: 'Try a different search or relax your filters.',
                action: 'Reset filters',
                onAction: () => context.read<DiscoverBloc>()
                  ..add(FilterApplied(const ProfileFilter()))
                  ..add(QueryChanged('')),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
              sliver: state.grid
                  ? SliverGrid.builder(
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 240,
                        mainAxisExtent: 250,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: people.length,
                      itemBuilder: (_, i) => FadeSlideIn(
                        key: ValueKey(people[i].id),
                        index: i,
                        child: ProfileTile(people[i], source: 'home'),
                      ),
                    )
                  : SliverList.builder(
                      itemCount: people.length,
                      itemBuilder: (_, i) => FadeSlideIn(key: ValueKey(people[i].id), index: i, child: _ProfileCard(people[i])),
                    ),
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.me});
  final Profile me;

  @override
  Widget build(BuildContext context) {
    final unread = context
        .watch<NotificationBloc>()
        .state
        .where((n) => !n.read && (me.gender == Gender.male ? n.forMen : n.forWomen))
        .length;
    return Row(
      children: [
        Avatar(me.photo, label: me.name, size: 46),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Hello, ${me.firstName}', maxLines: 1, overflow: TextOverflow.ellipsis, style: display(19)),
              Text(me.city, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            ],
          ),
        ),
        Stack(
          clipBehavior: Clip.none,
          children: [
            IconButton.filledTonal(
              tooltip: 'Notifications',
              onPressed: () => Navigator.pushNamed(context, Routes.notifications),
              icon: const Icon(Icons.notifications_none_rounded),
            ),
            Positioned(right: 0, top: 0, child: IgnorePointer(child: CountBadge(unread))),
          ],
        ),
      ],
    );
  }
}

class _SearchRow extends StatefulWidget {
  const _SearchRow();
  @override
  State<_SearchRow> createState() => _SearchRowState();
}

class _SearchRowState extends State<_SearchRow> {
  late final _search = TextEditingController(text: context.read<DiscoverBloc>().state.query);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = context.select((DiscoverBloc b) => b.state.filter.isActive);
    return BlocListener<DiscoverBloc, DiscoverState>(
      listenWhen: (a, b) => a.query != b.query && b.query.isEmpty,
      listener: (_, _) => _search.clear(),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onChanged: (v) => context.read<DiscoverBloc>().add(QueryChanged(v)),
              decoration: const InputDecoration(hintText: 'Search name, city, interest', prefixIcon: Icon(Icons.search_rounded)),
            ),
          ),
          const SizedBox(width: 10),
          Pressable(
            onTap: () => Navigator.pushNamed(context, Routes.filters),
            child: Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(gradient: AppGradients.rose, borderRadius: BorderRadius.circular(20), boxShadow: softShadow(.2)),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Icon(Icons.tune_rounded, color: AppColors.plum, semanticLabel: 'Filters'),
                  if (active) const Positioned(top: 10, right: 10, child: CircleAvatar(radius: 4, backgroundColor: AppColors.rose)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.male});
  final bool male;

  @override
  Widget build(BuildContext context) {
    final member = context.watch<MembershipBloc>().state.isMember;
    final me = context.watch<SessionBloc>().state.me;
    final repo = context.read<ProfileRepository>();
    final inviters = male ? const <String>{} : context.watch<InvitationBloc>().state.scopeFor(me) ?? const <String>{};
    final used = context.watch<InvitationBloc>().state.involving('me_m').length;
    final left = (kFreeInvitations - used).clamp(0, kFreeInvitations);
    final (title, sub) = !male
        ? (me.gender == Gender.female ? 'Free for women' : 'Free for you', 'You decide who gets to talk to you.')
        : member
        ? ('Member privileges active', 'Unlimited invitations are yours.')
        : ('$left free invitations left', 'Upgrade for unlimited introductions.');
    return Pressable(
      onTap: () => Navigator.pushNamed(context, Routes.membership),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: SizedBox(
          height: 112,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const NetImage('assets/images/couple.jpg', alignment: Alignment(0, -.45)),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [AppColors.plum.withValues(alpha: .94), AppColors.plum.withValues(alpha: .35)]),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: display(19, color: Colors.white),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      sub,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.peach, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 14,
                bottom: 12,
                child: Row(
                  children: [
                    for (final id in inviters.take(4))
                      Align(widthFactor: .7, child: Avatar(repo.byId(id).photo, size: 34, label: repo.byId(id).name)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    Widget bar(double h, [double w = double.infinity]) => Container(
      height: h,
      width: w,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(h > 40 ? 24 : 8)),
    );
    return Shimmer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [bar(260), bar(14, 180), bar(14, 120), const SizedBox(height: 10)],
      ),
    );
  }
}

/// Short status text for the relationship with [other].
String? inviteLabel(Invitation? i) => switch (i?.status) {
  InviteStatus.pending => 'Pending',
  InviteStatus.accepted => 'Matched',
  InviteStatus.declined => 'Declined',
  null => null,
};

void openProfile(BuildContext context, Profile p, String heroTag) =>
    Navigator.pushNamed(context, Routes.detail, arguments: DetailArgs(p.id, heroTag));

Widget _photoShade() => const DecoratedBox(
  decoration: BoxDecoration(
    gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xE61E0624)]),
  ),
);

class _ProfileCard extends StatelessWidget {
  const _ProfileCard(this.p);
  final Profile p;

  @override
  Widget build(BuildContext context) {
    final me = context.watch<SessionBloc>().state.me;
    final inv = context.watch<InvitationBloc>().state.between(me.id, p.id);
    final tag = 'home-${p.id}';
    final received = inv != null && inv.toId == me.id;
    final view = !me.gender.canInvite || received;
    final label = view
        ? (inv == null ? 'View profile' : inviteLabel(inv)!)
        : switch (inv?.status) {
            null => 'Send invitation',
            InviteStatus.pending => 'Sent',
            InviteStatus.accepted => 'Matched',
            InviteStatus.declined => 'Declined',
          };

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: AppCard(
        padding: EdgeInsets.zero,
        onTap: () => openProfile(context, p, tag),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: (MediaQuery.sizeOf(context).height * .36).clamp(220, 340),
              width: double.infinity,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Hero(
                      tag: tag,
                      child: NetImage(p.photo, label: p.name),
                    ),
                    _photoShade(),
                    if (inv != null && inv.status == InviteStatus.pending) Positioned(top: 56, left: 12, child: ExpiryChip(inv)),
                    if (inv != null)
                      Positioned(top: 12, left: 12, child: Pill(inviteLabel(inv)!, icon: Icons.mail_rounded, selected: true)),
                    Positioned(top: 12, right: 12, child: ShortlistButton(p.id)),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 14,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  '${p.name}, ${p.age}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: display(22, color: Colors.white),
                                ),
                              ),
                              if (p.verified) const Padding(padding: EdgeInsets.only(left: 6), child: VerifiedBadge()),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.location_on_outlined, size: 15, color: AppColors.peach),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  '${p.city} · ${p.profession}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: AppColors.peach),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  InterestPills(p.interests),
                  const SizedBox(height: 12),
                  AppButton(
                    label,
                    height: 48,
                    icon: !view && inv == null ? Icons.send_rounded : null,
                    onTap: view
                        ? () => openProfile(context, p, tag)
                        : (inv == null ? () => sendInvitation(context, p) : null),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact photo tile, used by the grid and the shortlist.
class ProfileTile extends StatelessWidget {
  const ProfileTile(this.p, {super.key, required this.source});
  final Profile p;
  final String source;

  @override
  Widget build(BuildContext context) {
    final tag = '$source-${p.id}';
    return Pressable(
      onTap: () => openProfile(context, p, tag),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Hero(
              tag: tag,
              child: NetImage(p.photo, label: p.name),
            ),
            _photoShade(),
            Positioned(top: 8, right: 8, child: ShortlistButton(p.id, size: 36)),
            Positioned(
              left: 12,
              right: 12,
              bottom: 10,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${p.firstName}, ${p.age}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: display(16, color: Colors.white),
                        ),
                      ),
                      if (p.verified) const Padding(padding: EdgeInsets.only(left: 4), child: VerifiedBadge(size: 15)),
                    ],
                  ),
                  Text(p.city, maxLines: 1, style: const TextStyle(color: AppColors.peach, fontSize: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
