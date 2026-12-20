import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/constants.dart';
import '../core/theme/app_theme.dart';
import '../features/auth/presentation/session_bloc.dart';
import '../features/chat/presentation/matches_cubit.dart';
import '../features/discover/presentation/discover_cubit.dart';
import '../features/invitations/presentation/invitations_cubit.dart';
import '../features/membership/presentation/membership_cubit.dart';
import '../features/notifications/presentation/notifications_cubit.dart';
import '../features/safety/presentation/blocked_cubit.dart';
import '../features/settings/presentation/settings_cubit.dart';
import '../features/shortlist/presentation/shortlist_cubit.dart';
import 'dependencies.dart';
import 'routes.dart';

class GoldenMatchApp extends StatefulWidget {
  const GoldenMatchApp({super.key, required this.dependencies});
  final Dependencies dependencies;

  @override
  State<GoldenMatchApp> createState() => _GoldenMatchAppState();
}

class _GoldenMatchAppState extends State<GoldenMatchApp> {
  /// A deep link that arrived before the member was signed in.
  String? _pendingLink;

  Widget _materialApp(SessionState session) => MaterialApp(
    // A new navigator whenever who is signed in changes, so no page outlives its session.
    key: ValueKey('${session.status.name}/${session.user?.id}/${session.introSeen}'),
    title: AppInfo.name,
    debugShowCheckedModeBanner: false,
    theme: buildTheme(),
    onGenerateRoute: (settings) {
      if (session.status != SessionStatus.ready && !isPublicRoute(settings.name)) {
        _pendingLink = settings.name;
        return onGenerateRoute(const RouteSettings(name: Routes.home), session);
      }
      return onGenerateRoute(settings, session);
    },
    onGenerateInitialRoutes: (name) {
      final home = onGenerateRoute(const RouteSettings(name: Routes.home), session);
      final isLink = name != Routes.home && name != '/';
      if (session.status != SessionStatus.ready) {
        if (isLink) _pendingLink = name;
        return [home];
      }
      final link = _pendingLink ?? (isLink ? name : null);
      _pendingLink = null;
      return [home, if (link != null && link != Routes.home) onGenerateRoute(RouteSettings(name: link), session)];
    },
    builder: (context, child) => AnnotatedRegion(
      // Every screen is plum, so status bar icons are light.
      value: SystemUiOverlayStyle.light,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: GestureDetector(onTap: () => FocusManager.instance.primaryFocus?.unfocus(), child: child),
      ),
    ),
  );

  /// State that exists only while a member with a profile is signed in.
  Widget _memberScope(Dependencies d, Widget child) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => DiscoverCubit(d.profiles)..load()),
      BlocProvider(lazy: false, create: (_) => InvitationsCubit(d.invitations)..load()),
      BlocProvider(lazy: false, create: (_) => MatchesCubit(d.chat)..load()),
      BlocProvider(create: (_) => ShortlistCubit(d.shortlist)..load()),
      BlocProvider(create: (_) => BlockedCubit(d.safety)..load()),
      BlocProvider(create: (_) => MembershipCubit(d.membership)..load()),
      BlocProvider(lazy: false, create: (_) => NotificationsCubit(d.notifications)..load()),
      BlocProvider(create: (_) => SettingsCubit(d.settings)),
    ],
    child: MultiBlocListener(
      listeners: [
        // Who is connected to whom decides what the other lists may show.
        BlocListener<InvitationsCubit, dynamic>(
          listenWhen: (a, b) => a.data != null && b.data != null && a.data != b.data,
          listener: (context, _) {
            context.read<DiscoverCubit>().load(silent: true);
            context.read<MatchesCubit>().load(silent: true);
            context.read<NotificationsCubit>().load(silent: true);
          },
        ),
        BlocListener<BlockedCubit, dynamic>(
          listenWhen: (a, b) => a.data != null && b.data != null && a.data != b.data,
          listener: (context, _) {
            context.read<DiscoverCubit>().load(silent: true);
            context.read<InvitationsCubit>().load(silent: true);
            context.read<MatchesCubit>().load(silent: true);
            context.read<ShortlistCubit>().load(silent: true);
          },
        ),
      ],
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final d = widget.dependencies;
    return RepositoryProvider<Dependencies>.value(
      value: d,
      child: BlocProvider(
        create: (_) => SessionBloc(d)..add(SessionStarted()),
        child: BlocBuilder<SessionBloc, SessionState>(
          // Saving the profile must not rebuild the navigator.
          buildWhen: (a, b) => a.status != b.status || a.user != b.user || a.introSeen != b.introSeen,
          builder: (context, session) => session.status == SessionStatus.ready
              ? KeyedSubtree(key: ValueKey(session.user!.id), child: _memberScope(d, _materialApp(session)))
              : _materialApp(session),
        ),
      ),
    );
  }
}
