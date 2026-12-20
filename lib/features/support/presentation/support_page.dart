import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/anim.dart';
import '../../../core/widgets/widgets.dart';

class SupportMessageSent {
  SupportMessageSent(this.text);
  final String text;
}

/// Messages as (mine, text). Replies are canned.
class SupportBloc extends Bloc<SupportMessageSent, List<(bool, String)>> {
  SupportBloc() : super(const [(false, 'Hi, this is Golden Match support. How can we help?')]) {
    on<SupportMessageSent>((e, emit) async {
      emit([...state, (true, e.text)]);
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      emit([...state, (false, 'Thanks. This is a demo, so no one will read it, but a real team would reply here.')]);
    });
  }
}

class SupportPage extends StatelessWidget {
  const SupportPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => SupportBloc(), child: const _SupportView());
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

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    context.read<SupportBloc>().add(SupportMessageSent(text));
    _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final messages = context.watch<SupportBloc>().state.reversed.toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Chat With Us')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                reverse: true,
                padding: const EdgeInsets.all(16),
                itemCount: messages.length,
                itemBuilder: (_, i) {
                  final (mine, text) = messages[i];
                  return FadeSlideIn(
                    key: ValueKey(messages.length - i),
                    child: Align(
                      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .76),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: mine ? AppColors.peach : AppColors.card,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: softShadow(.06),
                        ),
                        child: Text(text, style: TextStyle(color: mine ? AppColors.plum : AppColors.text)),
                      ),
                    ),
                  );
                },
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
                      decoration: const InputDecoration(hintText: 'Write a message'),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(tooltip: 'Send', onPressed: _send, icon: const Icon(Icons.send_rounded)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
