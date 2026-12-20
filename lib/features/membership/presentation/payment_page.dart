import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/widgets.dart';
import 'membership_cubit.dart';

const _icons = {
  'Card': Icons.credit_card_rounded,
  'JazzCash': Icons.account_balance_wallet_outlined,
  'Easypaisa': Icons.payments_outlined,
  'UPI': Icons.qr_code_rounded,
  'Apple Pay': Icons.apple_rounded,
};

/// Order summary. The card form belongs to the payment gateway, which opens from here.
///
/// TODO API: open the checkout address returned by `POST /checkout`, then re-read the membership.
/// Apple and Google require their own in-app purchase for digital subscriptions.
class PaymentPage extends StatelessWidget {
  const PaymentPage({super.key});

  Future<void> _pay(BuildContext context) async {
    final result = await context.read<MembershipCubit>().checkout();
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Payment not available', style: display(20)),
        content: Text(result.error ?? 'The payment gateway is not connected in this version. You have not been charged.'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Payment')),
    body: SafeArea(
      child: AsyncView<MembershipCubit, MembershipData>(
        builder: (context, s) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          children: [
            AppCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${s.plan.title} plan', style: display(18)),
                        Text(s.plan.billing, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      '${s.plan.price} ${s.plan.period}',
                      textAlign: TextAlign.end,
                      style: const TextStyle(color: AppColors.peach, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            const SectionTitle('Payment method'),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final m in kPaymentMethods) Pill(m, icon: _icons[m], selected: s.method == m, onTap: () => context.read<MembershipCubit>().payWith(m)),
              ],
            ),
            const SizedBox(height: 22),
            AppButton('Pay ${s.plan.price}', tone: ButtonTone.rose, busy: s.busy, onTap: () => _pay(context)),
            const SizedBox(height: 10),
            const Text(
              'Payment details are entered on the provider\'s secure page, never stored by this app.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      ),
    ),
  );
}
