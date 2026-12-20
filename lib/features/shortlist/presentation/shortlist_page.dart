import 'package:flutter/material.dart';

import '../../../core/widgets/async_view.dart';
import '../../../core/widgets/widgets.dart';
import '../../discover/presentation/pages/home_tab.dart';
import '../../profiles/domain/profile.dart';
import 'shortlist_cubit.dart';

class ShortlistPage extends StatelessWidget {
  const ShortlistPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Shortlist')),
    body: SafeArea(
      child: AsyncView<ShortlistCubit, List<Profile>>(
        skeleton: const ListSkeleton(height: 200, count: 3),
        isEmpty: (people) => people.isEmpty,
        empty: EmptyState(
          icon: Icons.favorite_border_rounded,
          title: 'Nothing saved yet',
          message: 'Tap the heart on a profile to keep it here.',
          action: 'Browse profiles',
          onAction: () => Navigator.pop(context),
        ),
        builder: (context, people) => GridView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(18),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 240,
            mainAxisExtent: 250,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: people.length,
          itemBuilder: (_, i) => FadeSlideIn(key: ValueKey(people[i].id), index: i, child: ProfileTile(people[i], source: 'short')),
        ),
      ),
    ),
  );
}
