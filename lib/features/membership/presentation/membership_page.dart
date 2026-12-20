import '../../account/presentation/pages/menu_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/routes.dart';
import '../../../core/constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/presentation/bloc/session_bloc.dart';
import '../../notifications/domain/app_notification.dart';
import '../../notifications/presentation/notification_bloc.dart';
import '../domain/plan.dart';
import '../../profiles/domain/profile.dart';
import 'membership_bloc.dart';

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

  Widget _plan(BuildContext context, Plan plan, MembershipState s, int index) {
    final selected = s.selected == plan.id;
    return FadeSlideIn(
      index: index,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Pressable(
          onTap: () => context.read<MembershipBloc>().add(PlanSelected(plan.id)),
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
                          if (s.active == plan.id) const Pill('Current', color: AppColors.success, selected: true),
                        ],
                      ),
                      Text(plan.monthly, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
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
    final male = context.watch<SessionBloc>().state.isMale;
    return Scaffold(
      appBar: AppBar(title: const Text('Membership')),
      body: SafeArea(
        child: !male
            ? ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _hero(context.read<SessionBloc>().state.gender == Gender.female ? 'Free for women' : 'Free for you', 'Every feature, no payment.'),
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
            : BlocConsumer<MembershipBloc, MembershipState>(
                listenWhen: (a, b) => a.processing && !b.processing,
                listener: (context, s) {
                  final plan = s.activePlan!;
                  context.read<NotificationBloc>().add(
                    NotificationAdded(
                      AppNotification(
                        type: NoticeType.membership,
                        title: '${plan.title} plan active',
                        body: 'Unlimited invitations are unlocked.',
                        time: DateTime.now(),
                        forWomen: false,
                      ),
                    ),
                  );
                  showSuccess(
                    context,
                    title: 'Welcome, member',
                    message: 'Your ${plan.title} plan is active. This is a demo, so nothing was charged.',
                  );
                },
                builder: (context, s) {
                  final plan = s.plans.firstWhere((p) => p.id == s.selected);
                  return ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      _hero('Become a member', 'Women join free. Membership is for men.'),
                      const SizedBox(height: 18),
                      for (var i = 0; i < s.plans.length; i++) _plan(context, s.plans[i], s, i),
                      const SectionTitle('What you get'),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 250),
                        child: AppCard(child: Column(children: [for (final b in plan.benefits) _check(b)])),
                      ),
                      const SectionTitle('Payment method'),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final (m, icon) in const [
                            ('Card', Icons.credit_card_rounded),
                            ('JazzCash', Icons.account_balance_wallet_outlined),
                            ('Easypaisa', Icons.payments_outlined),
                            ('UPI', Icons.qr_code_rounded),
                            ('Apple Pay', Icons.apple_rounded),
                          ])
                            Pill(
                              m,
                              icon: icon,
                              selected: s.method == m,
                              onTap: () => context.read<MembershipBloc>().add(PaymentMethodSelected(m)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      AppButton(
                        s.active == s.selected ? 'This is your current plan' : 'Upgrade · ${plan.price}',
                        tone: ButtonTone.rose,
                        busy: s.processing,
                        onTap: s.active == s.selected ? null : () => context.read<MembershipBloc>().add(UpgradeRequested()),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Plans renew automatically until cancelled. Demo only: no payment is taken.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.muted, fontSize: 12),
                      ),
                      Wrap(
                        alignment: WrapAlignment.center,
                        children: [
                          TextButton(
                            onPressed: () => showToast(
                              context,
                              s.isMember ? '${s.activePlan!.title} plan restored' : 'No earlier purchase found',
                              icon: Icons.restore_rounded,
                            ),
                            child: const Text('Restore purchases'),
                          ),
                          TextButton(onPressed: () => Navigator.pushNamed(context, Routes.legal), child: const Text('Terms & privacy')),
                        ],
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }
}
