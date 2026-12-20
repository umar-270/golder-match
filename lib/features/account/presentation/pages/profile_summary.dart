import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/bloc/session_bloc.dart';
import '../../../membership/presentation/membership_bloc.dart';
import '../../../profiles/domain/profile.dart';
import '../../../profiles/presentation/profile_widgets.dart';
import 'menu_card.dart';

const _countries = {'Karachi': 'PK', 'Lahore': 'PK', 'Islamabad': 'PK', 'Dubai': 'AE', 'Delhi': 'IN', 'Mumbai': 'IN'};

/// Photo, completion and membership at the top of the Profile tab.
class ProfileSummary extends StatelessWidget {
  const ProfileSummary({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.watch<SessionBloc>().state.me;
    final member = context.watch<MembershipBloc>().state.isMember;
    void go(String route) => Navigator.pushNamed(context, route);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: IconButton(tooltip: 'Preferences', onPressed: () => go(Routes.settings), icon: const Icon(Icons.settings_outlined, color: AppColors.text, size: 28)),
        ),
        Row(
          children: [
            Semantics(
              button: true,
              label: 'View my profile',
              child: Pressable(
                onTap: () => go(Routes.myProfile),
                child: Stack(
                  children: [
                    Hero(tag: 'me-photo', child: Avatar(me.photo, size: 138, label: me.name, ring: true)),
                    if (me.verified)
                      const Positioned(
                        right: 4,
                        bottom: 8,
                        child: CircleAvatar(radius: 16, backgroundColor: AppColors.verifiedBlue, child: Icon(Icons.check_rounded, color: AppColors.text, size: 21, semanticLabel: 'Verified')),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(me.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: display(24)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined, size: 17, color: AppColors.muted),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text('${me.city}, ${_countries[me.city] ?? ''}', overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.muted)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      CompletionRing(
                        size: 76,
                        value: me.completion,
                        child: Center(
                          child: Text('${(me.completion * 100).round()}%', style: const TextStyle(color: AppColors.text, fontWeight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Flexible(child: Text('Profile\nComplete', style: TextStyle(color: AppColors.text, fontSize: 13))),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        FadeSlideIn(
          child: AppCard(
            selected: true,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            onTap: () => go(Routes.membership),
            child: Row(
              children: [
                const Shine(child: CrownIcon(size: 30)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(switch (context.watch<SessionBloc>().state.gender) {
                    Gender.female => 'Free for women',
                    Gender.lgbtq => 'Free for you',
                    Gender.male => member ? 'Premium Member' : 'Go Premium',
                  }, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700, fontSize: 16)),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppColors.gold),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
