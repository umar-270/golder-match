import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/dependencies.dart';
import '../../../../app/routes.dart';
import '../../../../core/constants.dart';
import '../../../../core/errors.dart';
import '../../../../core/services/permission_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/device_actions.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/session_bloc.dart';
import '../../../shell/presentation/shell_page.dart';
import 'delete_account_dialog.dart';
import 'menu_card.dart';
import 'profile_summary.dart';

/// The settings list.
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  Future<void> _updateLocation(BuildContext context) async {
    final deps = context.read<Dependencies>();
    final session = context.read<SessionBloc>();
    if (!await ensurePermission(context, AppPermission.location) || !context.mounted) return;
    showToast(context, 'Finding your location…', icon: Icons.my_location_rounded);
    try {
      final fix = await deps.location.current();
      final saved = await deps.profiles.save(
        session.state.me.copyWith(latitude: fix.latitude, longitude: fix.longitude, city: fix.city.isEmpty ? null : fix.city),
      );
      session.add(ProfileChanged(saved));
      if (context.mounted) showToast(context, 'Location updated: ${saved.city}', icon: Icons.my_location_rounded);
    } catch (e) {
      if (context.mounted) showToast(context, errorText(e), icon: Icons.location_off_rounded);
    }
  }

  Future<void> _logOut(BuildContext context) async {
    final session = context.read<SessionBloc>();
    final yes = await confirm(context, title: 'Log out?', message: 'You can sign back in at any time.', yes: 'Log out');
    if (yes) session.add(LoggedOut());
  }

  Future<void> _delete(BuildContext context) async {
    final deps = context.read<Dependencies>();
    final session = context.read<SessionBloc>();
    if (!await confirmAccountDeletion(context)) return;
    if (context.mounted) showToast(context, 'Deleting your account…');
    try {
      await deps.auth.deleteAccount();
      session.add(AccountDeleted());
    } catch (e) {
      if (context.mounted) showToast(context, errorText(e), icon: Icons.error_outline_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionBloc>().state.user;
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
      (Icons.my_location_rounded, 'Update Location', () => _updateLocation(context)),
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
        MenuCard(
          [for (final (icon, title, onTap) in items) (Icon(icon), title, onTap)],
          danger: const {'Delete My Profile'},
        ),
        const SizedBox(height: 8),
        Text(
          '${user?.identifier ?? ''}\n${AppInfo.name} $kAppVersion',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted, fontSize: 12, height: 1.6),
        ),
      ],
    );
  }
}
