import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/widgets/widgets.dart';
import '../../account/presentation/bloc/settings_bloc.dart';
import '../../auth/presentation/bloc/session_bloc.dart';
import '../../discover/presentation/pages/home_tab.dart';
import '../../profiles/domain/profile.dart';
import '../../invitations/presentation/invitation_bloc.dart';
import 'shortlist_bloc.dart';

class ShortlistPage extends StatelessWidget {
  const ShortlistPage({super.key});

  @override
  Widget build(BuildContext context) {
    final gender = context.watch<SessionBloc>().state.gender;
    final blocked = context.watch<SettingsBloc>().state.blocked;
    final repo = context.read<ProfileRepository>();
    final scope = context.watch<InvitationBloc>().state.scopeFor(context.watch<SessionBloc>().state.me);
    final people = [
      for (final id in context.watch<ShortlistBloc>().state)
        if (!blocked.contains(id) && (scope == null || scope.contains(id)) && repo.byId(id).gender == gender.seeks) repo.byId(id),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Shortlist')),
      body: SafeArea(
        child: people.isEmpty
            ? EmptyState(
                icon: Icons.favorite_border_rounded,
                title: 'Nothing saved yet',
                message: 'Tap the heart on a profile to keep it here.',
                action: 'Browse profiles',
                onAction: () => Navigator.pop(context),
              )
            : GridView.builder(
                padding: const EdgeInsets.all(18),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 240,
                  mainAxisExtent: 250,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: people.length,
                itemBuilder: (_, i) => FadeSlideIn(
                  key: ValueKey(people[i].id),
                  index: i,
                  child: ProfileTile(people[i], source: 'short'),
                ),
              ),
      ),
    );
  }
}
