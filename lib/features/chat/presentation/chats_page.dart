import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../account/presentation/bloc/settings_bloc.dart';
import '../../auth/presentation/bloc/session_bloc.dart';
import '../../invitations/domain/invitation.dart';
import '../../invitations/presentation/invitation_bloc.dart';
import '../../profiles/domain/profile.dart';
import '../../shell/presentation/shell_page.dart';
import 'chat_list_tab.dart';

/// Conversations, shown inside the shell and reached from Invitations.
class ChatsView extends StatelessWidget {
  const ChatsView({super.key});

  /// Start a message with one of your matches.
  void _compose(BuildContext context) {
    final me = context.read<SessionBloc>().state.me;
    final repo = context.read<ProfileRepository>();
    final matches = [
      for (final i in context.read<InvitationBloc>().state.visibleTo(me.id, context.read<SettingsBloc>().state.blocked))
        if (i.status == InviteStatus.accepted) repo.byId(i.partnerOf(me.id)),
    ];
    if (matches.isEmpty) return showToast(context, 'Chat unlocks after an invitation is accepted', icon: Icons.lock_outline_rounded);
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(12),
          children: [
            Text('New message', textAlign: TextAlign.center, style: display(19)),
            for (final p in matches)
              ListTile(
                leading: Avatar(p.photo, size: 44, label: p.name, ring: true),
                title: Text(p.name),
                onTap: () {
                  Navigator.pop(ctx);
                  Navigator.pushNamed(context, Routes.chat, arguments: p.id);
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
        child: Row(
          children: [
            Expanded(child: Text('Chats', style: display(28))),
            IconButton(tooltip: 'New message', onPressed: () => _compose(context), icon: const Icon(Icons.edit_square, color: AppColors.text)),
          ],
        ),
      ),
      Expanded(
        child: ChatListView(
          empty: EmptyState(
            icon: Icons.chat_bubble_outline_rounded,
            art: const ChatBubblesArt(),
            title: 'No conversations yet',
            message: 'Chat unlocks after your invitation is accepted.',
            action: 'Discover Profiles',
            actionIcon: Icons.search_rounded,
            onAction: () => context.read<NavBloc>().add(TabSelected(0)),
          ),
        ),
      ),
    ],
  );
}

/// Two glass speech bubbles inside a glowing orbit.
class ChatBubblesArt extends StatefulWidget {
  const ChatBubblesArt({super.key});
  @override
  State<ChatBubblesArt> createState() => _ChatBubblesArtState();
}

class _ChatBubblesArtState extends State<ChatBubblesArt> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 260,
    height: 210,
    child: Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: _BubblesPainter(_c))),
        const Positioned(right: 6, top: 0, child: HeartBubble(size: 52)),
      ],
    ),
  );
}

class _BubblesPainter extends CustomPainter {
  _BubblesPainter(this.t) : super(repaint: t);
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final phase = t.value * 2 * pi;

    // Orbit ring with a travelling spark.
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-.24);
    final orbit = Rect.fromCenter(center: Offset.zero, width: size.width * .98, height: size.height * .6);
    for (final (width, alpha) in const [(9.0, .08), (1.3, .7)]) {
      canvas.drawOval(
        orbit,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = AppColors.peach.withValues(alpha: alpha),
      );
    }
    final spark = Offset(cos(phase) * orbit.width / 2, sin(phase) * orbit.height / 2);
    canvas.drawCircle(spark, 7, Paint()..color = AppColors.gold.withValues(alpha: .35));
    canvas.drawCircle(spark, 2.6, Paint()..color = AppColors.gold);
    canvas.restore();

    void bubble(Rect r, {required bool tailLeft, required double dot}) {
      final tailX = tailLeft ? r.left + r.width * .24 : r.right - r.width * .24;
      final path = Path.combine(
        PathOperation.union,
        Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(r.height * .3))),
        Path()
          ..moveTo(tailX - 14, r.bottom - 4)
          ..lineTo(tailX + (tailLeft ? -12 : 12), r.bottom + r.height * .24)
          ..lineTo(tailX + 16, r.bottom - 4)
          ..close(),
      );
      canvas.drawShadow(path, Colors.black, 10, true);
      canvas.drawPath(
        path,
        Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xD9B87AB0), Color(0xB35A2756)]).createShader(r),
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = Colors.white.withValues(alpha: .45),
      );
      for (var i = -1; i <= 1; i++) {
        final pulse = (sin(phase * 3 - i * 1.2) + 1) / 2;
        canvas.drawCircle(r.center + Offset(i * dot * 3, 0), dot * (.8 + pulse * .3), Paint()..color = const Color(0xFFF3E3F0));
      }
    }

    final a = sin(phase) * 5, b = sin(phase + 2) * 6;
    bubble(Rect.fromLTWH(size.width * .1, size.height * .2 + a, size.width * .58, size.height * .42), tailLeft: true, dot: 8);
    bubble(Rect.fromLTWH(size.width * .56, size.height * .52 + b, size.width * .34, size.height * .26), tailLeft: false, dot: 4.5);
  }

  @override
  bool shouldRepaint(_BubblesPainter old) => false;
}
