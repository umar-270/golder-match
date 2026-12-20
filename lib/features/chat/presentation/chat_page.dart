import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/routes.dart';
import '../../../core/constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/presentation/bloc/session_bloc.dart';
import '../../profiles/domain/profile.dart';
import '../domain/message.dart';
import '../../invitations/presentation/invitation_bloc.dart';
import 'chat_bloc.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key, required this.partnerId});
  final String partnerId;
  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _input = TextEditingController();
  late final ChatBloc _chat = context.read<ChatBloc>();
  late final Profile _me = context.read<SessionBloc>().state.me;
  late final Profile _partner = context.read<ProfileRepository>().byId(widget.partnerId);
  late final String _key = context.read<InvitationBloc>().state.between(_me.id, _partner.id)?.key ?? '${_me.id}|${_partner.id}';
  bool _emoji = false;

  @override
  void initState() {
    super.initState();
    _chat.add(ThreadOpened(_key));
  }

  @override
  void dispose() {
    _chat.add(ThreadClosed());
    _input.dispose();
    super.dispose();
  }

  void _send(String text) {
    if (text.trim().isEmpty) return;
    _chat.add(MessageSent(key: _key, meId: _me.id, partnerId: _partner.id, text: text.trim()));
  }

  void _pickImage() => showModalBottomSheet<void>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Share a sample photo', style: display(18)),
            const SizedBox(height: 14),
            SizedBox(
              height: 100,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: Scenes.all.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) => Pressable(
                  onTap: () {
                    Navigator.pop(ctx);
                    _send('img:${Scenes.all[i]}');
                  },
                  child: ClipRRect(borderRadius: BorderRadius.circular(18), child: NetImage(Scenes.all[i], width: 100)),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      centerTitle: false,
      titleSpacing: 0,
      title: Pressable(
        onTap: () => Navigator.pushNamed(context, Routes.detail, arguments: DetailArgs(_partner.id)),
        child: Row(
          children: [
            Avatar(_partner.photo, size: 40, label: _partner.name, online: _partner.online),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_partner.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: display(16)),
                  Text(
                    _partner.online ? 'Online now' : 'Active recently',
                    style: Theme.of(context).textTheme.bodySmall!.copyWith(color: AppColors.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
    body: SafeArea(
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(14, 4, 14, 4),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: AppColors.plumMid.withValues(alpha: .85), borderRadius: BorderRadius.circular(16)),
            child: const Row(
              children: [
                Icon(Icons.shield_outlined, size: 18, color: AppColors.peach),
                SizedBox(width: 8),
                Expanded(child: Text('Stay safe: never send money or share bank details.', style: TextStyle(fontSize: 12))),
              ],
            ),
          ),
          Expanded(
            child: BlocBuilder<ChatBloc, ChatState>(
              builder: (context, state) {
                final messages = state.messages(_key);
                final typing = state.typing.contains(_key);
                if (messages.isEmpty && !typing) {
                  return EmptyState(
                    icon: Icons.waving_hand_outlined,
                    title: 'Say hello',
                    message: 'Start your conversation with ${_partner.firstName}.',
                  );
                }
                return ListView.builder(
                  reverse: true,
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(14),
                  itemCount: messages.length + (typing ? 1 : 0),
                  itemBuilder: (_, i) {
                    if (typing && i == 0) return const Align(alignment: Alignment.centerLeft, child: _Typing());
                    final m = messages[messages.length - 1 - (i - (typing ? 1 : 0))];
                    return _Bubble(key: ValueKey(m), message: m, mine: m.senderId == _me.id);
                  },
                );
              },
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            child: !_emoji
                ? const SizedBox(width: double.infinity)
                : Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      for (final e in const ['😊', '😂', '🥰', '👋', '🙏', '🌹', '☕', '✨'])
                        TextButton(
                          onPressed: () => _input.text = _input.text + e,
                          child: Text(e, style: const TextStyle(fontSize: 24)),
                        ),
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 10, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'Photo',
                  onPressed: _pickImage,
                  icon: const Icon(Icons.image_outlined, color: AppColors.peach),
                ),
                IconButton(
                  tooltip: 'Emoji',
                  onPressed: () => setState(() => _emoji = !_emoji),
                  icon: const Icon(Icons.emoji_emotions_outlined, color: AppColors.peach),
                ),
                Expanded(
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText: 'Message',
                      contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Semantics(
                  button: true,
                  label: 'Send',
                  child: Pressable(
                    scale: .85,
                    onTap: () {
                      _send(_input.text);
                      _input.clear();
                    },
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppGradients.rose),
                      child: const Icon(Icons.send_rounded, color: AppColors.plum, size: 21),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _Bubble extends StatelessWidget {
  const _Bubble({super.key, required this.message, required this.mine});
  final Message message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final image = message.text.startsWith('img:');
    final time = TimeOfDay.fromDateTime(message.time).format(context);
    return FadeSlideIn(
      offset: 12,
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .76),
          margin: const EdgeInsets.only(bottom: 10),
          padding: image ? const EdgeInsets.all(5) : const EdgeInsets.fromLTRB(14, 10, 14, 8),
          decoration: BoxDecoration(
            gradient: mine ? AppGradients.rose : null,
            color: mine ? null : AppColors.card,
            borderRadius: BorderRadius.circular(20)
                .copyWith(bottomRight: mine ? const Radius.circular(6) : null, bottomLeft: mine ? null : const Radius.circular(6)),
            boxShadow: softShadow(.07),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (image)
                ClipRRect(borderRadius: BorderRadius.circular(16), child: NetImage(message.text.substring(4), width: 200, height: 150))
              else
                Text(message.text, style: TextStyle(color: mine ? AppColors.plum : AppColors.text, height: 1.4)),
              const SizedBox(height: 3),
              Text(time, style: TextStyle(fontSize: 10, color: mine ? AppColors.plum.withValues(alpha: .65) : AppColors.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Typing extends StatefulWidget {
  const _Typing();
  @override
  State<_Typing> createState() => _TypingState();
}

class _TypingState extends State<_Typing> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: roseEdge()), boxShadow: softShadow(.07)),
    child: AnimatedBuilder(
      animation: _c,
      builder: (_, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Transform.translate(
              offset: Offset(0, -4 * max(0, sin((_c.value - i * .15) * 2 * pi))),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 2.5),
                child: CircleAvatar(radius: 4, backgroundColor: AppColors.rose),
              ),
            ),
        ],
      ),
    ),
  );
}
