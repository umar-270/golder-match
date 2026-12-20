import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/routes.dart';
import '../../../core/constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/widgets.dart';
import '../../account/presentation/pages/menu_card.dart';
import '../../auth/presentation/session_bloc.dart';
import '../../profiles/domain/profile.dart';
import '../domain/plan.dart';
import 'membership_cubit.dart';

class MembershipPage extends StatelessWidget {
  const MembershipPage({super.key});

  Widget _check(String text, {Color color = AppColors.text}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        const Icon(Icons.check_circle_rounded, color: AppColors.rose, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: TextStyle(color: color)),
        ),
      ],
    ),
  );

  Widget _hero(String title, String sub) => ClipRRect(
    borderRadius: BorderRadius.circular(28),
    child: SizedBox(
      height: 160,
      child: Stack(
        fit: StackFit.expand,
        children: [
          NetImage(Scenes.dinner),
          DecoratedBox(decoration: BoxDecoration(color: AppColors.plum.withValues(alpha: .76))),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Shine(child: CrownIcon(size: 38)),
                const SizedBox(height: 8),
                FittedBox(
                  child: Text(title, style: display(22, color: AppColors.text)),
                ),
                Text(
                  sub,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(color: AppColors.peach, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Widget _plan(BuildContext context, Plan plan, MembershipData s, int index) {
    final selected = s.selected == plan.id;
    return FadeSlideIn(
      index: index,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Pressable(
          onTap: () => context.read<MembershipCubit>().select(plan.id),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: selected ? AppColors.peach : roseEdge(), width: selected ? 1.8 : 1),
              boxShadow: softShadow(selected ? .18 : .06),
            ),
            child: Row(
              children: [
                Icon(selected ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: AppColors.peach),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(plan.title, style: display(17)),
                          if (plan.popular) const Pill('Popular', icon: Icons.star_rounded, color: AppColors.rose, selected: true),
                          if (s.current?.planId == plan.id) const Pill('Current', color: AppColors.success, selected: true),
                        ],
                      ),
                      Text(plan.billing, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(plan.price, style: display(18, color: AppColors.peach)),
                    Text(plan.period, style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gender = context.watch<SessionBloc>().state.me.gender;
    return Scaffold(
      appBar: AppBar(title: const Text('Membership')),
      body: SafeArea(
        child: gender != Gender.male
            ? ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _hero(gender == Gender.female ? 'Free for women' : 'Free for you', 'Every feature, no payment.'),
                  const SizedBox(height: 18),
                  AppCard(
                    child: Column(
                      children: [
                        for (final b in const [
                          'Receive invitations',
                          'Accept or decline in private',
                          'Unlimited chat with matches',
                          'Full privacy controls',
                          'Free profile verification',
                        ])
                          _check(b),
                      ],
                    ),
                  ),
                ],
              )
            : AsyncView<MembershipCubit, MembershipData>(
                skeleton: const ListSkeleton(height: 100, count: 4),
                builder: (context, s) => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  children: [
                    _hero('Become a member', 'Women join free. Membership is for men.'),
                    const SizedBox(height: 18),
                    for (var i = 0; i < s.plans.length; i++) _plan(context, s.plans[i], s, i),
                    const SectionTitle('What you get'),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 250),
                      child: AppCard(child: Column(children: [for (final b in s.plan.benefits) _check(b)])),
                    ),
                    const SizedBox(height: 22),
                    AppButton(
                      s.current?.planId == s.selected ? 'This is your current plan' : 'Continue · ${s.plan.price}',
                      tone: ButtonTone.rose,
                      onTap: s.current?.planId == s.selected ? null : () => Navigator.pushNamed(context, Routes.payment),
                    ),
                    const SizedBox(height: 10),
                    const Text('Plans renew automatically until cancelled.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 12)),
                    Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        TextButton(
                          onPressed: () async {
                            final found = await context.read<MembershipCubit>().restore();
                            if (context.mounted) showToast(context, found ? 'Your plan was restored' : 'No earlier purchase found', icon: Icons.restore_rounded);
                          },
                          child: const Text('Restore purchases'),
                        ),
                        TextButton(onPressed: () => Navigator.pushNamed(context, Routes.legal), child: const Text('Terms & privacy')),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
