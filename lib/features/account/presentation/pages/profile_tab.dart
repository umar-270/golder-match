import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/app.dart';
import '../../../../app/routes.dart';
import '../../../../core/constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/bloc/session_bloc.dart';
import '../../../profiles/presentation/profile_widgets.dart';
import '../../../shell/presentation/shell_page.dart';
import 'location_prompt.dart';
import 'menu_card.dart';
import 'profile_summary.dart';

/// The settings list.
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  Future<void> _resetLocation(BuildContext context) async {
    final ok = await confirm(context, title: 'Reset location?', message: 'Golden Match will ask for your location again.', yes: 'Reset');
    if (!ok || !context.mounted) return;
    final session = context.read<SessionBloc>();
    session.add(PermissionsChanged(location: false));
    final allowed = await askLocation(context);
    if (!context.mounted) return;
    session.add(PermissionsChanged(location: allowed));
    if (allowed) session.add(ProfileSaved(session.state.me.copyWith(city: 'Karachi')));
    showToast(context, allowed ? 'Location updated: Karachi (demo)' : 'Location is switched off', icon: Icons.my_location_rounded);
  }

  Future<void> _logOut(BuildContext context) async {
    final yes = await confirm(context, title: 'Log out?', message: 'You can sign back in at any time.', yes: 'Log out');
    if (yes && context.mounted) Navigator.pushNamedAndRemoveUntil(context, Routes.login, (_) => false);
  }

  Future<void> _delete(BuildContext context) async {
    final yes = await confirm(context, title: 'Delete my profile?', message: 'Your demo profile, matches and messages will be erased.', yes: 'Delete');
    if (yes && context.mounted) GoldenMatchApp.reset(context);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionBloc>().state;
    void go(String route) => Navigator.pushNamed(context, route);
    final items = <(IconData, String, VoidCallback)>[
      (Icons.account_circle_outlined, 'My Profile', () => go(Routes.myProfile)),
      (Icons.edit_outlined, 'Edit Profile', () => go(Routes.editProfile)),
      (Icons.badge_outlined, 'About me', () => context.read<NavBloc>().add(TabSelected(2))),
      (Icons.favorite_border_rounded, 'Shortlist', () => go(Routes.shortlist)),
      (Icons.tune_rounded, 'Search Settings', () => go(Routes.filters)),
      (Icons.workspace_premium_outlined, 'Get Premium', () => go(Routes.membership)),
      (Icons.send_outlined, 'Telegram', () => go(Routes.telegram)),
      (Icons.verified_user_outlined, 'ID verification', () => go(Routes.verification)),
      (Icons.settings_outlined, 'Preferences', () => go(Routes.settings)),
      (Icons.my_location_rounded, 'Reset Location', () => _resetLocation(context)),
      (Icons.computer_rounded, 'Login to web', () => go(Routes.webLogin)),
      (Icons.menu_book_outlined, 'How To Use', () => go(Routes.howTo)),
      (Icons.privacy_tip_outlined, 'Privacy Policy', () => go(Routes.privacy)),
      (Icons.description_outlined, 'Terms and Conditions', () => go(Routes.legal)),
      (Icons.health_and_safety_outlined, 'Help & Safety', () => go(Routes.help)),
      (Icons.chat_outlined, 'Chat With Us', () => go(Routes.support)),
      (Icons.logout_rounded, 'Log Out', () => _logOut(context)),
      (Icons.delete_outline_rounded, 'Delete My Profile', () => _delete(context)),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
      children: [
        const SizedBox(height: 10),
        const BrandRow(),
        const ProfileSummary(),
        const SizedBox(height: 14),
        const RoleSwitch(),
        const SizedBox(height: 14),
        MenuCard(
          [for (final (icon, title, onTap) in items) (Icon(icon), title, onTap)],
          danger: const {'Delete My Profile'},
        ),
        const SizedBox(height: 8),
        Text(
          '${session.contact}\n${AppInfo.name} $kAppVersion',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted, fontSize: 12, height: 1.6),
        ),
      ],
    );
  }
}
