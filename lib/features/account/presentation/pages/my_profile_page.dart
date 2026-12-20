import 'menu_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/bloc/session_bloc.dart';
import '../../../membership/presentation/membership_bloc.dart';
import '../../../profiles/domain/profile.dart';
import '../../../profiles/presentation/profile_widgets.dart';

class MyProfilePage extends StatelessWidget {
  const MyProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionBloc>().state;
    final me = session.me;
    final plan = context.watch<MembershipBloc>().state.activePlan;
    final percent = (me.completion * 100).round();
    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
      children: [
        AppCard(
          gradient: AppGradients.glass,
          child: Column(
            children: [
              CompletionRing(
                value: me.completion,
                child: Hero(tag: 'me-photo', child: Avatar(me.photo, size: 108, label: me.name, ring: true)),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      '${me.name}, ${me.age}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: display(21, color: Colors.white),
                    ),
                  ),
                  if (me.verified) const Padding(padding: EdgeInsets.only(left: 6), child: VerifiedBadge(size: 20)),
                ],
              ),
              const SizedBox(height: 4),
              Text('${me.city} · Profile $percent% complete', style: const TextStyle(color: AppColors.peach, fontSize: 13)),
              const SizedBox(height: 12),
              DecoratedBox(
                decoration: BoxDecoration(color: AppColors.plum.withValues(alpha: .75), borderRadius: BorderRadius.circular(20)),
                child: VerificationChip(me.verification),
              ),
              if (me.verification == Verification.none) ...[
                const SizedBox(height: 12),
                AppButton(
                  'Verify my profile',
                  tone: ButtonTone.rose,
                  height: 46,
                  icon: Icons.verified_user_outlined,
                  onTap: () => Navigator.pushNamed(context, Routes.verification),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          onTap: () => Navigator.pushNamed(context, Routes.membership),
          child: Row(
            children: [
              const Shine(child: CrownIcon(size: 30)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Membership status', style: TextStyle(color: AppColors.muted, fontSize: 12)),
                    Text(!session.isMale ? (me.gender == Gender.female ? 'Free for women' : 'Free for you') : (plan == null ? 'Free plan' : '${plan.title} member'), style: display(16)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppButton(
          'Preview as invited',
          tone: ButtonTone.outline,
          icon: Icons.visibility_outlined,
          onTap: () => Navigator.pushNamed(context, Routes.detail, arguments: DetailArgs(me.id, '', true)),
        ),
        const SizedBox(height: 10),
        AppButton('Shortlist', tone: ButtonTone.outline, icon: Icons.favorite_border_rounded, onTap: () => Navigator.pushNamed(context, Routes.shortlist)),
      ],
      ),
    );
  }
}
