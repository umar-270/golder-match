import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../account/presentation/bloc/settings_bloc.dart';
import '../../../auth/presentation/bloc/session_bloc.dart';
import '../../../profiles/domain/profile.dart';
import '../../../invitations/presentation/invitation_bloc.dart';
import '../bloc/discover_bloc.dart';

class FiltersPage extends StatefulWidget {
  const FiltersPage({super.key});
  @override
  State<FiltersPage> createState() => _FiltersPageState();
}

class _FiltersPageState extends State<FiltersPage> {
  late ProfileFilter _f = context.read<DiscoverBloc>().state.filter;

  ProfileFilter _with({
    RangeValues? ages,
    String? Function()? city,
    String? Function()? education,
    String? Function()? profession,
    bool? verified,
  }) => ProfileFilter(
    minAge: ages?.start.round() ?? _f.minAge,
    maxAge: ages?.end.round() ?? _f.maxAge,
    city: city == null ? _f.city : city(),
    education: education == null ? _f.education : education(),
    profession: profession == null ? _f.profession : profession(),
    verifiedOnly: verified ?? _f.verifiedOnly,
  );

  Widget _picker(String label, IconData icon, String? value, List<String> items, void Function(String?) set) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Dropdown(
      label: label,
      icon: icon,
      value: value ?? 'Any',
      items: ['Any', ...items],
      onChanged: (v) => setState(() => set(v == 'Any' ? null : v)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final count = context
        .watch<DiscoverBloc>()
        .state
        .visible(
          context.read<SessionBloc>().state.gender,
          context.read<SettingsBloc>().state.blocked,
          _f,
          context.read<InvitationBloc>().state.scopeFor(context.read<SessionBloc>().state.me),
        )
        .length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Filters'),
        actions: [TextButton(onPressed: () => setState(() => _f = const ProfileFilter()), child: const Text('Reset'))],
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
                      child: Text('Age ${_f.minAge} to ${_f.maxAge}', style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                RangeSlider(
                  values: RangeValues(_f.minAge.toDouble(), _f.maxAge.toDouble()),
                  min: 18,
                  max: 50,
                  divisions: 32,
                  labels: RangeLabels('${_f.minAge}', '${_f.maxAge}'),
                  onChanged: (v) => setState(() => _f = _with(ages: v)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _picker('City', Icons.location_on_outlined, _f.city, kCities, (v) => _f = _with(city: () => v)),
          _picker('Education', Icons.school_outlined, _f.education, kEducation, (v) => _f = _with(education: () => v)),
          _picker('Profession', Icons.work_outline_rounded, _f.profession, kProfessions, (v) => _f = _with(profession: () => v)),
          AppCard(
            padding: EdgeInsets.zero,
            child: Material(
              color: Colors.transparent,
              child: SwitchListTile(
                secondary: const VerifiedBadge(size: 24),
                title: const Text('Verified profiles only'),
                value: _f.verifiedOnly,
                onChanged: (v) => setState(() => _f = _with(verified: v)),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          child: AppButton(
            'Show $count profiles',
            icon: Icons.check_rounded,
            onTap: () {
              context.read<DiscoverBloc>().add(FilterApplied(_f));
              Navigator.pop(context);
            },
          ),
        ),
      ),
    );
  }
}
