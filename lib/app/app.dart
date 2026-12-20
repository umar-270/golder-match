import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/constants.dart';
import '../core/theme/app_theme.dart';
import '../features/account/presentation/bloc/settings_bloc.dart';
import '../features/auth/presentation/bloc/session_bloc.dart';
import '../features/chat/data/dummy_chat_repository.dart';
import '../features/chat/presentation/chat_bloc.dart';
import '../features/discover/presentation/bloc/discover_bloc.dart';
import '../features/invitations/data/dummy_invitation_repository.dart';
import '../features/invitations/presentation/invitation_bloc.dart';
import '../features/membership/data/dummy_plan_repository.dart';
import '../features/matches/presentation/contact_bloc.dart';
import '../features/membership/presentation/membership_bloc.dart';
import '../features/notifications/data/dummy_notification_repository.dart';
import '../features/notifications/presentation/notification_bloc.dart';
import '../features/profiles/data/dummy_profile_repository.dart';
import '../features/profiles/domain/profile.dart';
import '../features/shortlist/presentation/shortlist_bloc.dart';
import 'routes.dart';

class GoldenMatchApp extends StatefulWidget {
  const GoldenMatchApp({super.key, this.initialRoute = Routes.splash, this.profiles});
  final String initialRoute;
  final ProfileRepository? profiles;

  /// Throws away all demo state and returns to onboarding.
  static void reset(BuildContext context) => context.findAncestorStateOfType<_GoldenMatchAppState>()!._reset();

  @override
  State<GoldenMatchApp> createState() => _GoldenMatchAppState();
}

class _GoldenMatchAppState extends State<GoldenMatchApp> {
  Key _key = UniqueKey();
  late String _route = widget.initialRoute;

  void _reset() => setState(() {
    _key = UniqueKey();
    _route = Routes.onboarding;
  });

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<ProfileRepository>(
      key: _key,
      create: (_) => widget.profiles ?? DummyProfileRepository(),
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (c) => SessionBloc(c.read<ProfileRepository>())),
          BlocProvider(create: (c) => DiscoverBloc(c.read<ProfileRepository>())..add(DiscoverLoaded())),
          BlocProvider(create: (_) => InvitationBloc(DummyInvitationRepository())),
          BlocProvider(create: (_) => ShortlistBloc()),
          BlocProvider(create: (_) => ChatBloc(DummyChatRepository())),
          BlocProvider(create: (_) => MembershipBloc(DummyPlanRepository())),
          BlocProvider(create: (_) => SettingsBloc()),
          BlocProvider(create: (_) => ContactBloc()),
          BlocProvider(create: (_) => NotificationBloc(DummyNotificationRepository())),
        ],
        child: MaterialApp(
          title: AppInfo.name,
          debugShowCheckedModeBanner: false,
          theme: buildTheme(),
          initialRoute: _route,
          onGenerateRoute: onGenerateRoute,
          onGenerateInitialRoutes: (name) => [onGenerateRoute(RouteSettings(name: name))],
          builder: (context, child) => AnnotatedRegion(
            // Every screen is plum, so status bar icons are light.
            value: SystemUiOverlayStyle.light,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: GestureDetector(onTap: () => FocusManager.instance.primaryFocus?.unfocus(), child: child),
            ),
          ),
        ),
      ),
    );
  }
}
