import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/presentation/bloc/session_bloc.dart';
import '../../profiles/presentation/profile_widgets.dart';
import '../domain/app_notification.dart';
import 'notification_bloc.dart';

class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final male = context.watch<SessionBloc>().state.isMale;
    final items = context.watch<NotificationBloc>().state.where((n) => male ? n.forMen : n.forWomen).toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            tooltip: 'Mark all read',
            icon: const Icon(Icons.done_all_rounded),
            onPressed: () => context.read<NotificationBloc>().add(NotificationsRead(male: male)),
          ),
        ],
      ),
      body: SafeArea(
        child: items.isEmpty
            ? const EmptyState(icon: Icons.notifications_none_rounded, title: 'All quiet', message: 'Updates will appear here.')
            : ListView.builder(
                padding: const EdgeInsets.all(18),
                itemCount: items.length,
                itemBuilder: (_, i) {
                  final n = items[i];
                  final icon = switch (n.type) {
                    NoticeType.invite => Icons.mail_rounded,
                    NoticeType.accepted => Icons.favorite_rounded,
                    NoticeType.viewed => Icons.visibility_rounded,
                    NoticeType.membership => Icons.workspace_premium_rounded,
                    NoticeType.safety => Icons.shield_rounded,
                  };
                  return FadeSlideIn(
                    index: i,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              backgroundColor: AppColors.plumMid,
                              child: Icon(icon, color: AppColors.peach, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(n.title, style: TextStyle(fontWeight: n.read ? FontWeight.w600 : FontWeight.w800)),
                                  const SizedBox(height: 2),
                                  Text(n.body, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              children: [
                                Text(timeAgo(n.time), style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                                const SizedBox(height: 8),
                                if (!n.read) const CircleAvatar(radius: 4, backgroundColor: AppColors.danger),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
