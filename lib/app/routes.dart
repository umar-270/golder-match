import 'package:flutter/material.dart';

import '../core/widgets/background.dart';
import '../features/account/presentation/pages/about_me_page.dart';
import '../features/account/presentation/pages/account_pages.dart';
import '../features/account/presentation/pages/edit_profile_page.dart';
import '../features/account/presentation/pages/my_profile_page.dart';
import '../features/account/presentation/pages/settings_page.dart';
import '../features/auth/presentation/pages/auth_pages.dart';
import '../features/auth/presentation/pages/intro_pages.dart';
import '../features/auth/presentation/session_bloc.dart';
import '../features/chat/presentation/chat_page.dart';
import '../features/discover/presentation/pages/detail_page.dart';
import '../features/discover/presentation/pages/filters_page.dart';
import '../features/help/presentation/help_page.dart';
import '../features/help/presentation/legal_page.dart';
import '../features/membership/presentation/membership_page.dart';
import '../features/membership/presentation/payment_page.dart';
import '../features/notifications/presentation/notifications_page.dart';
import '../features/onboarding/presentation/onboarding_page.dart';
import '../features/shell/presentation/shell_page.dart';
import '../features/shortlist/presentation/shortlist_page.dart';
import '../features/support/presentation/support_page.dart';

/// Paths double as deep links, for example `goldenmatch://app/chat/<matchId>`.
class Routes {
  /// Whatever fits the session: splash, welcome, sign in, profile setup or the app.
  static const home = '/home';
  static const legal = '/legal';
  static const privacy = '/privacy';
  static const detail = '/profile';
  static const chat = '/chat';
  static const filters = '/filters';
  static const shortlist = '/shortlist';
  static const membership = '/membership';
  static const payment = '/payment';
  static const editProfile = '/edit-profile';
  static const settings = '/settings';
  static const notifications = '/notifications';
  static const help = '/help';
  static const myProfile = '/my-profile';
  static const aboutMe = '/about-me';
  static const telegram = '/telegram';
  static const verification = '/verification';
  static const webLogin = '/web-login';
  static const howTo = '/how-to';
  static const support = '/support';

  static String detailOf(String id) => '$detail/$id';
  static String chatWith(String matchId) => '$chat/$matchId';
}

class DetailArgs {
  const DetailArgs({this.heroTag = '', this.preview = false});
  final String heroTag;
  final bool preview;
}

bool isPublicRoute(String? name) => name == Routes.home || name == Routes.legal || name == Routes.privacy;

Widget _home(SessionState s) => switch (s.status) {
  SessionStatus.starting => const SplashPage(),
  SessionStatus.failed => StartFailedPage(message: s.error ?? ''),
  SessionStatus.signedOut => s.introSeen ? const LoginPage() : const WelcomePage(),
  SessionStatus.needsProfile => const OnboardingPage(),
  SessionStatus.ready => const ShellPage(),
};

Widget _page(RouteSettings settings, SessionState session) {
  final uri = Uri.parse(settings.name ?? Routes.home);
  final path = uri.pathSegments.isEmpty ? Routes.home : '/${uri.pathSegments.first}';
  final id = uri.pathSegments.length > 1 ? uri.pathSegments[1] : null;
  return switch (path) {
    Routes.legal => const LegalPage(),
    Routes.privacy => const LegalPage(privacy: true),
    Routes.detail when id != null => DetailPage(id: id, args: settings.arguments as DetailArgs? ?? const DetailArgs()),
    Routes.chat when id != null => ChatPage(matchId: id),
    Routes.filters => const FiltersPage(),
    Routes.shortlist => const ShortlistPage(),
    Routes.membership => const MembershipPage(),
    Routes.payment => const PaymentPage(),
    Routes.editProfile => const EditProfilePage(),
    Routes.settings => const SettingsPage(),
    Routes.notifications => const NotificationsPage(),
    Routes.help => const HelpPage(),
    Routes.myProfile => const MyProfilePage(),
    Routes.aboutMe => const AboutMePage(),
    Routes.telegram => const TelegramPage(),
    Routes.verification => const VerificationPage(),
    Routes.webLogin => const WebLoginPage(),
    Routes.howTo => const HowToUsePage(),
    Routes.support => const SupportPage(),
    _ => _home(session),
  };
}

Route<dynamic> onGenerateRoute(RouteSettings s, SessionState session) {
  final modal = s.name == Routes.membership;
  final page = _page(s, session);
  return PageRouteBuilder(
    settings: s,
    fullscreenDialog: modal,
    transitionDuration: const Duration(milliseconds: 380),
    reverseTransitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (_, _, _) => AppBackground(child: page),
    transitionsBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(begin: modal ? const Offset(0, .12) : const Offset(.06, 0), end: Offset.zero).animate(curved),
          child: child,
        ),
      );
    },
  );
}
