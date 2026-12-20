import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/safety_repository.dart';
import 'blocked_cubit.dart';

/// Picks a reason and sends the report.
Future<void> showReportSheet(BuildContext context, String who, {String? userId}) async {
  final safety = context.read<BlockedCubit>();
  final reason = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 18),
            Text('Report $who', style: display(19)),
            for (final r in kReportReasons)
              ListTile(
                leading: const Icon(Icons.flag_outlined, color: AppColors.danger),
                title: Text(r),
                onTap: () => Navigator.pop(ctx, r),
              ),
          ],
        ),
      ),
    ),
  );
  if (reason == null) return;
  final error = await safety.report(userId, reason);
  if (context.mounted) showToast(context, error ?? 'Report received. Our safety team will review it.', icon: Icons.shield_rounded);
}
