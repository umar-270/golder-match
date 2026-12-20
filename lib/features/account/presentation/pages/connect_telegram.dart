import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';

/// Demo Telegram link: asks for a username instead of opening Telegram.
class TelegramCard extends StatelessWidget {
  const TelegramCard({super.key, required this.handle, required this.onChanged});
  final String? handle;

  /// Null disconnects.
  final ValueChanged<String?> onChanged;

  Future<void> _connect(BuildContext context) async {
    final name = await showDialog<String>(context: context, builder: (_) => const _HandleDialog());
    if (name != null) onChanged(name);
  }

  @override
  Widget build(BuildContext context) {
    final connected = handle != null && handle!.isNotEmpty;
    return AppCard(
      child: Column(
        children: [
          const CircleAvatar(radius: 34, backgroundColor: AppColors.peach, child: Icon(Icons.send_rounded, color: AppColors.plum, size: 32)),
          const SizedBox(height: 14),
          Text(
            connected ? 'Status: Connected as @$handle' : 'Status: Not connected',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w700, color: connected ? AppColors.success : AppColors.muted),
          ),
          const SizedBox(height: 14),
          AppButton(
            connected ? 'Disconnect' : 'Connect',
            tone: connected ? ButtonTone.outline : ButtonTone.rose,
            onTap: () => connected ? onChanged(null) : _connect(context),
          ),
        ],
      ),
    );
  }
}

class _HandleDialog extends StatefulWidget {
  const _HandleDialog();
  @override
  State<_HandleDialog> createState() => _HandleDialogState();
}

class _HandleDialogState extends State<_HandleDialog> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Connect Telegram'),
    content: Form(
      key: _form,
      child: TextFormField(
        controller: _name,
        autocorrect: false,
        decoration: const InputDecoration(labelText: 'Username', prefixText: '@'),
        validator: (v) => RegExp(r'^\w{5,32}$').hasMatch((v ?? '').trim()) ? null : '5 to 32 letters, numbers or _',
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      TextButton(
        onPressed: () {
          if (_form.currentState!.validate()) Navigator.pop(context, _name.text.trim());
        },
        child: const Text('Connect'),
      ),
    ],
  );
}
