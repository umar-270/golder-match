import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../profiles/domain/profile.dart';
import '../bloc/settings_bloc.dart';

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
    final s = context.watch<SettingsBloc>().state;
    final repo = context.read<ProfileRepository>();
    void change(SettingsState next) => context.read<SettingsBloc>().add(SettingsChanged(next));
    Widget toggle(IconData icon, String title, String sub, bool value, SettingsState Function(bool) update) => SwitchListTile(
      secondary: Icon(icon, color: AppColors.peach),
      title: Text(title),
      subtitle: Text(sub, style: const TextStyle(fontSize: 12)),
      value: value,
      onChanged: (v) => change(update(v)),
    );
    Widget choice(IconData icon, String title, String value, List<String> options, SettingsState Function(String) update) => ListTile(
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
              choice(Icons.how_to_reg_outlined, 'Who can invite me', s.whoCanInvite, const [
                'Everyone',
                'Verified members',
                'Members with a plan',
                'Nobody',
              ], (v) => s.copyWith(whoCanInvite: v)),
            ]),
            const SectionTitle('Notifications'),
            _group([
              toggle(
                Icons.mail_outline_rounded,
                'Invitations',
                'Push alerts for invitations',
                s.pushInvites,
                (v) => s.copyWith(pushInvites: v),
              ),
              toggle(
                Icons.chat_bubble_outline_rounded,
                'Messages',
                'Push alerts for new messages',
                s.pushMessages,
                (v) => s.copyWith(pushMessages: v),
              ),
              toggle(
                Icons.alternate_email_rounded,
                'Email updates',
                'Occasional news and tips',
                s.emailUpdates,
                (v) => s.copyWith(emailUpdates: v),
              ),
            ]),
            const SectionTitle('Blocked users'),
            _group([
              if (s.blocked.isEmpty)
                const ListTile(
                  leading: Icon(Icons.shield_outlined, color: AppColors.success),
                  title: Text('You have not blocked anyone'),
                ),
              for (final id in s.blocked)
                ListTile(
                  leading: Avatar(repo.byId(id).photo, size: 40, label: repo.byId(id).name),
                  title: Text(repo.byId(id).name),
                  trailing: TextButton(
                    onPressed: () => context.read<SettingsBloc>().add(ProfileUnblocked(id)),
                    child: const Text('Unblock'),
                  ),
                ),
            ]),
            const SectionTitle('General'),
            _group([
              choice(Icons.language_rounded, 'Language (preview)', s.language, const [
                'English',
                'اردو',
                'हिन्दी',
                'العربية',
              ], (v) => s.copyWith(language: v)),
            ]),
          ],
        ),
      ),
    );
  }
}
