import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';

/// Placeholder wording for the demo; a lawyer must write the real documents.
class LegalPage extends StatelessWidget {
  const LegalPage({super.key, this.privacy = false});
  final bool privacy;

  static const _privacy = [
    ('What we hold', 'Name, age, photos, the details you choose to add and your location while you use the app.'),
    ('Who sees it', 'Other members see your profile as the invitation rules allow. Your selfie check is never shown.'),
    ('Your choices', 'Edit or delete your profile at any time from the Profile tab.'),
    ('This demo', 'Nothing leaves your device and nothing is stored after the app closes.'),
  ];

  static const _sections = [
    ('Eligibility', 'Members must be 18 or older and may hold one account.'),
    ('Membership and renewal', 'Plans renew automatically until cancelled in the store account that bought them.'),
    ('Conduct', 'Harassment, fake profiles and requests for money lead to removal.'),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(privacy ? 'Privacy Policy' : 'Terms and Conditions')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text('Sample text for the demo, not a legal agreement.', style: TextStyle(color: AppColors.muted)),
          for (final (title, body) in privacy ? _privacy : _sections) ...[SectionTitle(title), AppCard(child: Text(body, style: const TextStyle(height: 1.55)))],
        ],
      ),
    ),
  );
}
