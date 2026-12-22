import 'dart:async';
import 'dart:math' as math;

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

/// Cards revealed per scroll step.
const _kPage = 12;

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  int _shown = _kPage;

  /// Scroll length when the last page was added, so one page loads per growth.
  double? _grownAt;

  bool _onScroll(ScrollNotification n, int total) {
    final m = n.metrics;
    if (m.axis == Axis.vertical && m.extentAfter < 600 && _shown < total && m.maxScrollExtent != _grownAt) {
      _grownAt = m.maxScrollExtent;
      setState(() => _shown += _kPage);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<SessionBloc>().state.me;
    final state = context.watch<DiscoverCubit>().state;
    final data = state.data;
    final people = data?.people ?? const <Profile>[];
    final filtered = data != null && (data.filter.isActive || data.query.isNotEmpty);
    final shown = _shown.clamp(0, people.length);

    return BlocListener<DiscoverCubit, Loadable<DiscoverData>>(
      listenWhen: (a, b) => a.data?.people != b.data?.people,
      listener: (_, _) => setState(() => _shown = _kPage),
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) => _onScroll(n, people.length),
        child: RefreshIndicator(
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
                      ],
                    ),
                  ],
                ),
              ),
              if (data == null && !state.failed)
                _CardGrid(count: 6, builder: (_, _) => const _Skeleton())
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
              else ...[
                _CardGrid(
                  count: shown,
                  builder: (_, i) => FadeSlideIn(
                    key: ValueKey(people[i].id),
                    index: i % _kPage,
                    child: _DiscoverCard(people[i], me: me),
                  ),
                ),
                if (shown < people.length)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 24),
                      child: Center(
                        child: SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.peach)),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Two cards a row, sized so three rows fill the visible area.
class _CardGrid extends StatelessWidget {
  const _CardGrid({required this.count, required this.builder});
  final int count;
  final NullableIndexedWidgetBuilder builder;

  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
    sliver: SliverLayoutBuilder(
      builder: (context, constraints) {
        final rowHeight = ((constraints.viewportMainAxisExtent - 2 * _gap - 24) / 3).clamp(170.0, 260.0);
        return SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisExtent: rowHeight,
            crossAxisSpacing: _gap,
            mainAxisSpacing: _gap,
          ),
          itemCount: count,
          itemBuilder: builder,
        );
      },
    ),
  );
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
  Widget build(BuildContext context) => Shimmer(
    child: DecoratedBox(
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
    ),
  );
}

void openProfile(BuildContext context, Profile p, String heroTag) =>
    Navigator.pushNamed(context, Routes.detailOf(p.id), arguments: DetailArgs(heroTag: heroTag));

Widget _photoShade() => const DecoratedBox(
  decoration: BoxDecoration(
    gradient: LinearGradient(begin: Alignment.center, end: Alignment.bottomCenter, colors: [Colors.transparent, Color(0xE61E0624)]),
  ),
);

/// Straight-line distance between two members, when both shared a location.
double? _distanceKm(Profile a, Profile b) {
  final (lat1, lon1, lat2, lon2) = (a.latitude, a.longitude, b.latitude, b.longitude);
  if (lat1 == null || lon1 == null || lat2 == null || lon2 == null) return null;
  double rad(double d) => d * math.pi / 180;
  final h = math.pow(math.sin(rad(lat2 - lat1) / 2), 2) +
      math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(rad(lon2 - lon1) / 2), 2);
  return 6371 * 2 * math.asin(math.sqrt(h));
}

String? _distanceLabel(double? km) => switch (km) {
  null => null,
  < 1 => 'under 1 km away',
  _ => '${km.round()} km away',
};

/// Grid card on Discover: photo, online dot, name, age and where.
class _DiscoverCard extends StatelessWidget {
  const _DiscoverCard(this.p, {required this.me});
  final Profile p;
  final Profile me;

  @override
  Widget build(BuildContext context) {
    final tag = 'home-${p.id}';
    final where = [if (p.city.isNotEmpty) p.city, ?_distanceLabel(_distanceKm(me, p))].join(', ');
    return Pressable(
      onTap: () => openProfile(context, p, tag),
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), boxShadow: softShadow(.06)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Hero(
                tag: tag,
                child: NetImage(p.photo, label: p.name),
              ),
              _photoShade(),
              if (p.online)
                Positioned(
                  top: 10,
                  left: 10,
                  child: Semantics(
                    label: 'Online',
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.6),
                      ),
                    ),
                  ),
                ),
              Positioned(top: 6, right: 6, child: ShortlistButton(p.id, size: 30)),
              Positioned(
                left: 10,
                right: 10,
                bottom: 9,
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
                            style: display(15, color: Colors.white),
                          ),
                        ),
                        if (p.verified) const Padding(padding: EdgeInsets.only(left: 4), child: VerifiedBadge(size: 14)),
                      ],
                    ),
                    if (where.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.location_on_outlined, size: 12, color: AppColors.peach),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(
                              where,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppColors.peach, fontSize: 11.5),
                            ),
                          ),
                        ],
                      ),
                    ],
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
