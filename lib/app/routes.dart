import 'package:flutter/material.dart';

import '../core/widgets/background.dart';
import '../features/account/presentation/pages/edit_profile_page.dart';
import '../features/account/presentation/pages/settings_page.dart';
import '../features/auth/presentation/pages/auth_pages.dart';
import '../features/auth/presentation/pages/intro_pages.dart';
import '../features/account/presentation/pages/about_me_page.dart';
import '../features/account/presentation/pages/account_pages.dart';
import '../features/account/presentation/pages/my_profile_page.dart';
import '../features/onboarding/presentation/onboarding_page.dart';
import '../features/support/presentation/support_page.dart';
import '../features/help/presentation/legal_page.dart';
import '../features/chat/presentation/chat_page.dart';
import '../features/discover/presentation/pages/detail_page.dart';
import '../features/discover/presentation/pages/filters_page.dart';
import '../features/help/presentation/help_page.dart';
import '../features/membership/presentation/membership_page.dart';
import '../features/notifications/presentation/notifications_page.dart';
import '../features/shell/presentation/shell_page.dart';
import '../features/shortlist/presentation/shortlist_page.dart';

class Routes {
  static const splash = '/';
  static const onboarding = '/onboarding';
  static const welcome = '/welcome';
  static const login = '/login';
  static const legal = '/legal';
  static const shell = '/home';
  static const detail = '/profile';
  static const filters = '/filters';
  static const shortlist = '/shortlist';
  static const chat = '/chat';
  static const membership = '/membership';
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
  static const privacy = '/privacy';
  static const support = '/support';
}

class DetailArgs {
  const DetailArgs(this.id, [this.heroTag = '', this.preview = false]);
  final String id, heroTag;
  final bool preview;
}

Route<dynamic> onGenerateRoute(RouteSettings s) {
  final Widget page = switch (s.name) {
    Routes.onboarding => const OnboardingPage(),
    Routes.welcome => const WelcomePage(),
    Routes.login => const LoginPage(),
    Routes.legal => const LegalPage(),
    Routes.shell => const ShellPage(),
    Routes.detail => DetailPage(args: s.arguments! as DetailArgs),
    Routes.filters => const FiltersPage(),
    Routes.shortlist => const ShortlistPage(),
    Routes.chat => ChatPage(partnerId: s.arguments! as String),
    Routes.membership => const MembershipPage(),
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
    Routes.privacy => const LegalPage(privacy: true),
    Routes.support => const SupportPage(),
    _ => const SplashPage(),
  };
  return PageRouteBuilder(
    settings: s,
    fullscreenDialog: s.name == Routes.membership,
    transitionDuration: const Duration(milliseconds: 380),
    reverseTransitionDuration: const Duration(milliseconds: 280),
    pageBuilder: (_, _, _) => AppBackground(child: page),
    transitionsBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
      // The splash hands over with a plain fade.
      if (s.name == Routes.welcome) return FadeTransition(opacity: curved, child: child);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(
            begin: s.name == Routes.membership ? const Offset(0, .12) : const Offset(.06, 0),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}
