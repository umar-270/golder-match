import 'package:flutter/material.dart';

import '../../../core/constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../discover/presentation/pages/detail_page.dart';

class HelpPage extends StatelessWidget {
  const HelpPage({super.key});

  static const _tips = [
    (Icons.money_off_rounded, 'Never send money', 'No genuine match will ask for funds, gifts or codes.'),
    (Icons.videocam_outlined, 'Video call first', 'Confirm the person matches their photos before meeting.'),
    (Icons.groups_outlined, 'Meet in public', 'Choose a busy place and tell someone you trust.'),
    (Icons.lock_outline_rounded, 'Guard your details', 'Keep your address and ID private until you are sure.'),
  ];

  static const _faq = [
    ('Who can see my full profile?', 'Only people connected to you by an invitation. Others see a limited preview.'),
    ('Is Golden Match free for women?', 'Yes. Every feature is free for women. Men choose a membership plan after their free invitations.'),
    ('When does chat unlock?', 'Only after a woman accepts an invitation.'),
    ('How does verification work?', 'You submit a selfie and an ID. In this demo the badge appears after a few seconds.'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Help & safety')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: SizedBox(height: 140, child: NetImage(Scenes.nature)),
          ),
          const SectionTitle('Safety tips'),
          for (var i = 0; i < _tips.length; i++)
            FadeSlideIn(
              index: i,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor: AppColors.plumMid,
                        child: Icon(_tips[i].$1, color: AppColors.peach),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_tips[i].$2, style: const TextStyle(fontWeight: FontWeight.w700)),
                            Text(_tips[i].$3, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 6),
          AppButton(
            'Report a problem',
            tone: ButtonTone.danger,
            icon: Icons.flag_outlined,
            onTap: () => showReportSheet(context, 'a problem'),
          ),
          const SizedBox(height: 10),
          AppButton(
            'Contact support',
            icon: Icons.support_agent_rounded,
            onTap: () => showSuccess(
              context,
              title: 'We are here',
              message: 'Write to ${AppInfo.supportEmail}. This demo address does not receive mail.',
              button: 'Close',
            ),
          ),
          const SectionTitle('FAQ'),
          for (final (q, a) in _faq)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: AppColors.card.withValues(alpha: .85),
                borderRadius: BorderRadius.circular(22),
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  shape: const Border(),
                  leading: const Icon(Icons.help_outline_rounded, color: AppColors.peach),
                  title: Text(q, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
                  children: [Text(a, style: const TextStyle(color: AppColors.muted, height: 1.5))],
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
