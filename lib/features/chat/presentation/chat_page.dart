import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/dependencies.dart';
import '../../../app/routes.dart';
import '../../../core/bloc/load_cubit.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/device_actions.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/presentation/session_bloc.dart';
import '../domain/match.dart';
import '../domain/message.dart';
import 'matches_cubit.dart';
import 'thread_cubit.dart';

class ChatPage extends StatelessWidget {
  const ChatPage({super.key, required this.matchId});
  final String matchId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MatchesCubit>().state;
    final match = state.data?.where((m) => m.id == matchId).firstOrNull;
    if (match == null) {
      return Scaffold(
        appBar: AppBar(),
        body: state.loading && state.data == null
            ? const ListSkeleton(height: 56)
            : state.data == null
            ? ErrorRetry(message: state.error!, onRetry: () => context.read<MatchesCubit>().load())
            : const EmptyState(icon: Icons.lock_outline_rounded, title: 'Not available', message: 'This conversation is no longer open.'),
      );
    }
    return BlocProvider(
      key: ValueKey(matchId),
      create: (c) => ThreadCubit(c.read<Dependencies>().chat, matchId, c.read<SessionBloc>().state.me.id)..load(),
      child: _Conversation(match),
    );
  }
}

class _Conversation extends StatefulWidget {
  const _Conversation(this.match);
  final Match match;

  @override
  State<_Conversation> createState() => _ConversationState();
}

class _ConversationState extends State<_Conversation> {
  final _input = TextEditingController();
  late final MatchesCubit _matches = context.read<MatchesCubit>();
  bool _emoji = false;

  @override
  void initState() {
    super.initState();
    _matches;
  }

  @override
  void dispose() {
    // Picks up the new last message and the cleared unread count.
    if (!_matches.isClosed) _matches.load(silent: true);
    _input.dispose();
    super.dispose();
  }

  void _send() {
    if (Validators.message(_input.text) != null) return;
    context.read<ThreadCubit>().send(text: _input.text);
    _input.clear();
  }

  Future<void> _attach() async {
    final thread = context.read<ThreadCubit>();
    final source = await choosePhotoSource(context);
    if (source == null || !mounted) return;
    final photo = await takePhoto(context, source, crop: false);
    if (photo != null) await thread.send(localPhoto: photo);
  }

  String _day(DateTime d) {
    final now = DateTime.now();
    final days = DateTime(now.year, now.month, now.day).difference(DateTime(d.year, d.month, d.day)).inDays;
    if (days == 0) return 'Today';
    if (days == 1) return 'Yesterday';
    return MaterialLocalizations.of(context).formatMediumDate(d);
  }

  Widget _thread(List<Message> messages, String myId) {
    if (messages.isEmpty) {
      return EmptyState(icon: Icons.waving_hand_outlined, title: 'Say hello', message: 'Start your conversation with ${widget.match.profile.firstName}.');
    }
    return RefreshIndicator(
      color: AppColors.peach,
      onRefresh: () => context.read<ThreadCubit>().load(silent: true),
      child: ListView.builder(
        reverse: true,
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(14),
        itemCount: messages.length,
        itemBuilder: (_, i) {
          final index = messages.length - 1 - i;
          final m = messages[index];
          final newDay = index == 0 || !DateUtils.isSameDay(messages[index - 1].sentAt, m.sentAt);
          return Column(
            key: ValueKey(m.id),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (newDay)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(_day(m.sentAt), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
                ),
              _Bubble(message: m, mine: m.senderId == myId, onRetry: () => context.read<ThreadCubit>().retry(m)),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final partner = widget.match.profile;
    final myId = context.read<SessionBloc>().state.me.id;
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        titleSpacing: 0,
        title: Pressable(
          onTap: () => Navigator.pushNamed(context, Routes.detailOf(partner.id)),
          child: Row(
            children: [
              Avatar(partner.photo, size: 40, label: partner.name, online: partner.online),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(partner.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: display(16)),
                    Text(
                      partner.online ? 'Online now' : 'Active recently',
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
              child: BlocBuilder<ThreadCubit, Loadable<List<Message>>>(
                builder: (context, state) {
                  if (state.data != null) return _thread(state.data!, myId);
                  if (state.failed) return ErrorRetry(message: state.error!, onRetry: () => context.read<ThreadCubit>().load());
                  return const ListSkeleton(height: 48);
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
                  IconButton(tooltip: 'Photo', onPressed: _attach, icon: const Icon(Icons.image_outlined, color: AppColors.peach)),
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
                      keyboardType: TextInputType.multiline,
                      inputFormatters: [Formatters.max(Validators.messageMax)],
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(hintText: 'Message', contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 12)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder(
                    valueListenable: _input,
                    builder: (_, value, _) {
                      final ready = Validators.message(value.text) == null;
                      return Semantics(
                        button: true,
                        enabled: ready,
                        label: 'Send',
                        child: Pressable(
                          scale: .85,
                          onTap: ready ? _send : null,
                          child: AnimatedOpacity(
                            duration: const Duration(milliseconds: 180),
                            opacity: ready ? 1 : .4,
                            child: Container(
                              width: 48,
                              height: 48,
                              decoration: const BoxDecoration(shape: BoxShape.circle, gradient: AppGradients.rose),
                              child: const Icon(Icons.send_rounded, color: AppColors.plum, size: 21),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.mine, required this.onRetry});
  final Message message;
  final bool mine;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final image = message.type == MessageType.image;
    final failed = message.status == MessageStatus.failed;
    final time = TimeOfDay.fromDateTime(message.sentAt).format(context);
    final ink = mine ? AppColors.plum.withValues(alpha: .65) : AppColors.muted;
    final (tick, tickLabel) = switch (message.status) {
      MessageStatus.sending => (Icons.schedule_rounded, 'Sending'),
      MessageStatus.sent => (Icons.check_rounded, 'Sent'),
      MessageStatus.delivered => (Icons.done_all_rounded, 'Delivered'),
      MessageStatus.read => (Icons.done_all_rounded, 'Read'),
      MessageStatus.failed => (Icons.error_outline_rounded, 'Not sent'),
    };
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: failed ? onRetry : null,
            child: Container(
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .76),
              margin: EdgeInsets.only(bottom: failed ? 2 : 10),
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
                    ClipRRect(borderRadius: BorderRadius.circular(16), child: NetImage(message.mediaUrl ?? '', width: 200, height: 200))
                  else
                    Text(message.text, style: TextStyle(color: mine ? AppColors.plum : AppColors.text, height: 1.4)),
                  const SizedBox(height: 3),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(time, style: TextStyle(fontSize: 10, color: ink)),
                      if (mine) ...[
                        const SizedBox(width: 4),
                        Icon(tick, size: 14, semanticLabel: tickLabel, color: message.status == MessageStatus.read ? const Color(0xFF1565C0) : ink),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (failed)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text('Not sent. Tap to retry.', style: TextStyle(color: AppColors.danger, fontSize: 11.5)),
            ),
        ],
      ),
    );
  }
}
