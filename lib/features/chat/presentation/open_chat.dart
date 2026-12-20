import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/routes.dart';
import '../../../core/widgets/widgets.dart';
import 'matches_cubit.dart';

/// Opens the conversation with a matched member.
Future<void> openChat(BuildContext context, String userId) async {
  final matches = context.read<MatchesCubit>();
  String? find() => matches.state.data?.where((m) => m.profile.id == userId).firstOrNull?.id;
  var id = find();
  if (id == null) {
    await matches.load(silent: true);
    id = find();
  }
  if (!context.mounted) return;
  if (id == null) return showToast(context, 'Chat unlocks after an invitation is accepted', icon: Icons.lock_outline_rounded);
  await Navigator.pushNamed(context, Routes.chatWith(id));
}
