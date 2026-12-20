import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/dependencies.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/widgets.dart';
import '../domain/support_repository.dart';
import 'support_cubit.dart';

class SupportPage extends StatelessWidget {
  const SupportPage({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (c) => SupportCubit(c.read<Dependencies>().support)..load(), child: const _SupportView());
}

class _SupportView extends StatefulWidget {
  const _SupportView();
  @override
  State<_SupportView> createState() => _SupportViewState();
}

class _SupportViewState extends State<_SupportView> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (Validators.message(text) != null) return;
    _input.clear();
    final error = await context.read<SupportCubit>().send(text);
    if (error == null || !mounted) return;
    _input.text = text;
    showToast(context, error, icon: Icons.error_outline_rounded);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Chat With Us')),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: AsyncView<SupportCubit, List<SupportMessage>>(
              skeleton: const ListSkeleton(height: 48),
              isEmpty: (m) => m.isEmpty,
              empty: const EmptyState(icon: Icons.support_agent_rounded, title: 'How can we help?', message: 'Write to our team. Replies appear here.'),
              builder: (context, messages) => ListView.builder(
                reverse: true,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                itemCount: messages.length,
                itemBuilder: (_, i) {
                  final m = messages[messages.length - 1 - i];
                  return Align(
                    key: ValueKey(m.id),
                    alignment: m.fromMember ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .76),
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                      decoration: BoxDecoration(
                        color: m.fromMember ? AppColors.peach : AppColors.card,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: softShadow(.06),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(m.text, style: TextStyle(color: m.fromMember ? AppColors.plum : AppColors.text)),
                          Text(
                            TimeOfDay.fromDateTime(m.sentAt).format(context),
                            style: TextStyle(fontSize: 10, color: m.fromMember ? AppColors.plum : AppColors.muted),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _input,
                    textInputAction: TextInputAction.send,
                    inputFormatters: [Formatters.max(Validators.messageMax)],
                    decoration: const InputDecoration(hintText: 'Write a message'),
                    onSubmitted: (_) => _send(),
                  ),
                ),
                const SizedBox(width: 8),
                ValueListenableBuilder(
                  valueListenable: _input,
                  builder: (_, value, _) => IconButton.filled(
                    tooltip: 'Send',
                    onPressed: Validators.message(value.text) == null ? _send : null,
                    icon: const Icon(Icons.send_rounded),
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
