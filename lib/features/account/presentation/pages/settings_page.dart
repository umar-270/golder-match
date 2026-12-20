import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/dependencies.dart';
import '../../../../core/services/permission_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/device_actions.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../profiles/domain/profile.dart';
import '../../../safety/presentation/blocked_cubit.dart';
import '../../../settings/domain/settings.dart';
import '../../../settings/presentation/settings_cubit.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Widget _group(List<Widget> children) => Container(
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), boxShadow: softShadow(.07)),
    child: Material(
      color: AppColors.card.withValues(alpha: .85),
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsCubit>().state;
    final blocked = context.watch<BlockedCubit>().state.data ?? const <Profile>[];
    Future<void> change(Settings next) async {
      final error = await context.read<SettingsCubit>().change(next);
      if (context.mounted && error != null) showToast(context, error, icon: Icons.error_outline_rounded);
    }

    Widget toggle(IconData icon, String title, String sub, bool value, Settings Function(bool) update) => SwitchListTile(
      secondary: Icon(icon, color: AppColors.peach),
      title: Text(title),
      subtitle: Text(sub, style: const TextStyle(fontSize: 12)),
      value: value,
      onChanged: (v) => change(update(v)),
    );
    /// A push preference also needs the system's permission.
    Future<void> push(bool on, Settings next) async {
      if (on && !await ensurePermission(context, AppPermission.notifications)) return;
      if (context.mounted) await change(next);
    }

    Widget choice(IconData icon, String title, String value, List<String> options, Settings Function(String) update) => ListTile(
      leading: Icon(icon, color: AppColors.peach),
      title: Text(title),
      subtitle: Text(value, style: const TextStyle(fontSize: 12)),
      trailing: PopupMenuButton<String>(
        icon: const Icon(Icons.expand_more_rounded),
        onSelected: (v) => change(update(v)),
        itemBuilder: (_) => [for (final o in options) PopupMenuItem(value: o, child: Text(o))],
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Preferences')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const BrandRow(),
            const SizedBox(height: 8),
            const SectionTitle('Privacy'),
            _group([
              toggle(
                Icons.visibility_off_outlined,
                'Hide my profile',
                'Pause new introductions',
                s.hideProfile,
                (v) => s.copyWith(hideProfile: v),
              ),
              toggle(
                Icons.circle_outlined,
                'Show online status',
                'Let matches see when you are active',
                s.showOnline,
                (v) => s.copyWith(showOnline: v),
              ),
              choice(Icons.how_to_reg_outlined, 'Who can invite me', s.whoCanInvite, kWhoCanInvite, (v) => s.copyWith(whoCanInvite: v)),
            ]),
            const SectionTitle('Notifications'),
            _group([
              SwitchListTile(
                secondary: const Icon(Icons.mail_outline_rounded, color: AppColors.peach),
                title: const Text('Invitations'),
                subtitle: const Text('Push alerts for invitations', style: TextStyle(fontSize: 12)),
                value: s.pushInvitations,
                onChanged: (v) => push(v, s.copyWith(pushInvitations: v)),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.chat_bubble_outline_rounded, color: AppColors.peach),
                title: const Text('Messages'),
                subtitle: const Text('Push alerts for new messages', style: TextStyle(fontSize: 12)),
                value: s.pushMessages,
                onChanged: (v) => push(v, s.copyWith(pushMessages: v)),
              ),
              toggle(Icons.alternate_email_rounded, 'Email updates', 'Occasional news and tips', s.emailUpdates, (v) => s.copyWith(emailUpdates: v)),
              ListTile(
                leading: const Icon(Icons.settings_outlined, color: AppColors.peach),
                title: const Text('System permissions'),
                subtitle: const Text('Camera, photos, location, notifications', style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.open_in_new_rounded),
                onTap: () => context.read<Dependencies>().permissions.openSettings(),
              ),
            ]),
            const SectionTitle('Blocked users'),
            _group([
              if (blocked.isEmpty)
                const ListTile(
                  leading: Icon(Icons.shield_outlined, color: AppColors.success),
                  title: Text('You have not blocked anyone'),
                ),
              for (final p in blocked)
                ListTile(
                  leading: Avatar(p.photo, size: 40, label: p.name),
                  title: Text(p.name),
                  trailing: TextButton(
                    onPressed: () async {
                      final error = await context.read<BlockedCubit>().unblock(p.id);
                      if (context.mounted && error != null) showToast(context, error, icon: Icons.error_outline_rounded);
                    },
                    child: const Text('Unblock'),
                  ),
                ),
            ]),
          ],
        ),
      ),
    );
  }
}
