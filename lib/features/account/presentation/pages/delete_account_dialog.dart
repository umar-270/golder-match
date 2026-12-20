import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Deleting cannot be undone, so the member types DELETE to confirm.
Future<bool> confirmAccountDeletion(BuildContext context) async => await showDialog<bool>(context: context, builder: (_) => const _DeleteDialog()) ?? false;

class _DeleteDialog extends StatefulWidget {
  const _DeleteDialog();
  @override
  State<_DeleteDialog> createState() => _DeleteDialogState();
}

class _DeleteDialogState extends State<_DeleteDialog> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Delete account?', style: display(20)),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Your profile, matches and messages are erased for good. Type DELETE to confirm.'),
        const SizedBox(height: 14),
        TextField(
          controller: _input,
          autocorrect: false,
          textCapitalization: TextCapitalization.characters,
          decoration: const InputDecoration(labelText: 'Type DELETE'),
        ),
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
      ValueListenableBuilder(
        valueListenable: _input,
        builder: (_, value, _) => TextButton(
          onPressed: value.text.trim() == 'DELETE' ? () => Navigator.pop(context, true) : null,
          child: const Text('Delete account'),
        ),
      ),
    ],
  );
}
