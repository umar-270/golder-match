import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validation/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../profiles/domain/profile.dart';
import '../discover_cubit.dart';

/// Filters being edited, applied on confirm.
class FilterDraftCubit extends Cubit<({ProfileFilter filter, int resets})> {
  FilterDraftCubit(ProfileFilter initial) : super((filter: initial, resets: 0));
  void set(ProfileFilter filter) => emit((filter: filter, resets: state.resets));
  void reset() => emit((filter: const ProfileFilter(), resets: state.resets + 1));
}

class FiltersPage extends StatelessWidget {
  const FiltersPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => FilterDraftCubit(c.read<DiscoverCubit>().filter),
    child: BlocBuilder<FilterDraftCubit, ({ProfileFilter filter, int resets})>(builder: (context, s) => _view(context, s.filter, s.resets)),
  );

  Widget _picker(String label, IconData icon, String? value, List<String> items, void Function(String?) set) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Dropdown(
      label: label,
      icon: icon,
      value: value ?? 'Any',
      items: ['Any', ...items],
      onChanged: (v) => set(v == 'Any' ? null : v),
    ),
  );

  Widget _view(BuildContext context, ProfileFilter f, int resets) {
    final draft = context.read<FilterDraftCubit>();
    ProfileFilter change({RangeValues? ages, String? Function()? city, String? Function()? education, String? Function()? profession, bool? verified}) =>
        ProfileFilter(
          minAge: ages?.start.round() ?? f.minAge,
          maxAge: ages?.end.round() ?? f.maxAge,
          city: city == null ? f.city : city(),
          education: education == null ? f.education : education(),
          profession: profession == null ? f.profession : profession(),
          verifiedOnly: verified ?? f.verifiedOnly,
        );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Filters'),
        actions: [TextButton(onPressed: draft.reset, child: const Text('Reset'))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.cake_outlined, color: AppColors.peach),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text('Age ${f.minAge} to ${f.maxAge}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                RangeSlider(
                  values: RangeValues(f.minAge.toDouble(), f.maxAge.toDouble()),
                  min: 18,
                  max: 50,
                  divisions: 32,
                  labels: RangeLabels('${f.minAge}', '${f.maxAge}'),
                  onChanged: (v) => draft.set(change(ages: v)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: TextFormField(
              key: ValueKey('city-$resets'),
              initialValue: f.city,
              textCapitalization: TextCapitalization.words,
              inputFormatters: [Formatters.max(60)],
              decoration: const InputDecoration(labelText: 'City (any)', prefixIcon: Icon(Icons.location_on_outlined)),
              onChanged: (v) => draft.set(change(city: () => v.trim().isEmpty ? null : v.trim())),
            ),
          ),
          _picker('Education', Icons.school_outlined, f.education, kEducation, (v) => draft.set(change(education: () => v))),
          _picker('Profession', Icons.work_outline_rounded, f.profession, kProfessions, (v) => draft.set(change(profession: () => v))),
          AppCard(
            padding: EdgeInsets.zero,
            child: Material(
              color: Colors.transparent,
              child: SwitchListTile(
                secondary: const VerifiedBadge(size: 24),
                title: const Text('Verified profiles only'),
                value: f.verifiedOnly,
                onChanged: (v) => draft.set(change(verified: v)),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          child: AppButton(
            'Apply filters',
            icon: Icons.check_rounded,
            onTap: () {
              context.read<DiscoverCubit>().apply(f);
              Navigator.pop(context);
            },
          ),
        ),
      ),
    );
  }
}
