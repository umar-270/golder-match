import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/routes.dart';
import '../../../../core/bloc/load_cubit.dart';
import '../../../../core/constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validation/validators.dart';
import '../../../../core/widgets/async_view.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/session_bloc.dart';
import '../../../invitations/domain/invitation.dart';
import '../../../invitations/presentation/invitations_cubit.dart';
import '../../../membership/presentation/membership_cubit.dart';
import '../../../notifications/presentation/notifications_cubit.dart';
import '../../../profiles/domain/profile.dart';
import '../../../profiles/presentation/profile_widgets.dart';
import '../discover_cubit.dart';

/// List or grid.
class LayoutCubit extends Cubit<bool> {
  LayoutCubit() : super(false);
  void toggle() => emit(!state);
}

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.watch<SessionBloc>().state.me;
    final state = context.watch<DiscoverCubit>().state;
    final grid = context.watch<LayoutCubit>().state;
    final data = state.data;
    final people = data?.people ?? const <Profile>[];
    final filtered = data != null && (data.filter.isActive || data.query.isNotEmpty);

    return RefreshIndicator(
      color: AppColors.peach,
      onRefresh: () => context.read<DiscoverCubit>().load(silent: true),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
            sliver: SliverList.list(
              children: [
                _Header(me: me),
                const SizedBox(height: 14),
                const _SearchRow(),
                const SizedBox(height: 14),
                _Banner(me: me),
                Row(
                  children: [
                    Expanded(
                      child: SectionTitle(
                        data == null
                            ? 'Curating for you'
                            : me.gender.canInvite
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
                      tooltip: grid ? 'List view' : 'Grid view',
                      onPressed: () => context.read<LayoutCubit>().toggle(),
                      icon: Icon(grid ? Icons.view_agenda_outlined : Icons.grid_view_rounded),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (data == null && !state.failed)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              sliver: SliverList.builder(itemCount: 2, itemBuilder: (_, _) => const _Skeleton()),
            )
          else if (data == null)
            SliverToBoxAdapter(child: ErrorRetry(message: state.error!, onRetry: () => context.read<DiscoverCubit>().load()))
          else if (people.isEmpty && !filtered && me.gender == Gender.female)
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
                onAction: () => context.read<DiscoverCubit>().reset(),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
              sliver: grid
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
    final unread = context.watch<NotificationsCubit>().state.data?.where((n) => !n.read).length ?? 0;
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
  late final _search = TextEditingController(text: context.read<DiscoverCubit>().query);
  Timer? _debounce;

  void _typed(String value) {
    final cubit = context.read<DiscoverCubit>();
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () => cubit.search(value));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = context.select((DiscoverCubit c) => c.state.data?.filter.isActive ?? false);
    return BlocListener<DiscoverCubit, Loadable<DiscoverData>>(
      listenWhen: (a, b) => a.data?.query != b.data?.query && b.data?.query == '',
      listener: (_, _) => _search.clear(),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              inputFormatters: [Formatters.max(60)],
              onChanged: _typed,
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
  const _Banner({required this.me});
  final Profile me;

  @override
  Widget build(BuildContext context) {
    final member = context.watch<MembershipCubit>().state.data?.isMember ?? false;
    final invitations = context.watch<InvitationsCubit>().state.data ?? const <Invitation>[];
    final male = me.gender == Gender.male;
    final inviters = [
      if (!male)
        for (final i in invitations)
          if (i.toId == me.id && i.live && i.profile != null) i.profile!,
    ];
    final left = (kFreeInvitations - invitations.where((i) => i.fromId == me.id).length).clamp(0, kFreeInvitations);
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
                    for (final p in inviters.take(4)) Align(widthFactor: .7, child: Avatar(p.photo, size: 34, label: p.name)),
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
    Navigator.pushNamed(context, Routes.detailOf(p.id), arguments: DetailArgs(heroTag: heroTag));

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
    context.watch<InvitationsCubit>();
    final inv = context.read<InvitationsCubit>().withMember(p.id);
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
