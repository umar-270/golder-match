import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/dependencies.dart';
import '../../../../app/routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/validation/validators.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/session_bloc.dart';
import '../../../profiles/domain/profile.dart';
import '../../../profiles/presentation/profile_widgets.dart';
import '../profile_edit_cubit.dart';

/// Photos and identity. Everything else lives under "About me".
class EditProfilePage extends StatelessWidget {
  const EditProfilePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => ProfileEditCubit(c.read<Dependencies>().profiles, c.read<SessionBloc>().state.me),
    child: const _EditView(),
  );
}

class _EditView extends StatelessWidget {
  const _EditView();

  static bool _valid(Profile p) =>
      Validators.name(p.name) == null &&
      Validators.about(p.about) == null &&
      Validators.city(p.city) == null &&
      Validators.photos(p.photos) == null &&
      Validators.birthDate(p.birthDate, DateTime.now()) == null;

  Future<void> _save(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final session = context.read<SessionBloc>();
    final result = await context.read<ProfileEditCubit>().save();
    if (result.saved != null) session.add(ProfileChanged(result.saved!));
    if (!context.mounted) return;
    if (result.error != null) return showToast(context, result.error!, icon: Icons.error_outline_rounded);
    await showSuccess(context, title: 'Saved', message: 'Your profile has been updated.', button: 'Done');
    if (context.mounted) Navigator.pop(context);
  }

  Future<void> _pickBirthDate(BuildContext context, Profile draft) async {
    final cubit = context.read<ProfileEditCubit>();
    final now = DateTime.now();
    // Only adults' birth dates can be chosen.
    final latest = DateTime(now.year - Validators.minAge, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: draft.birthDate ?? latest,
      firstDate: DateTime(now.year - Validators.maxAge),
      lastDate: latest,
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'Your birthday',
    );
    if (picked != null) cubit.change(cubit.state.draft.copyWith(birthDate: picked, age: Validators.ageOn(picked, now)));
  }

  @override
  Widget build(BuildContext context) {
    final edit = context.watch<ProfileEditCubit>().state;
    final draft = edit.draft;
    final change = context.read<ProfileEditCubit>().change;
    final photoError = Validators.photos(draft.photos);
    final born = draft.birthDate;
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PhotoGrid(photos: draft.photos, label: draft.name, onChanged: (p) => change(draft.copyWith(photos: p))),
            if (photoError != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(photoError, style: const TextStyle(color: AppColors.danger, fontSize: 12.5)),
              ),
            const SectionTitle('Personal'),
            TextFormField(
              initialValue: draft.name,
              textCapitalization: TextCapitalization.words,
              keyboardType: TextInputType.name,
              inputFormatters: [Formatters.name, Formatters.max(30)],
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: Validators.name,
              decoration: const InputDecoration(labelText: 'Nickname / First name', prefixIcon: Icon(Icons.person_outline_rounded)),
              onChanged: (v) => change(draft.copyWith(name: v)),
            ),
            const SizedBox(height: 14),
            Semantics(
              button: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => _pickBirthDate(context, draft),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Date of birth',
                    prefixIcon: const Icon(Icons.cake_outlined),
                    errorText: Validators.birthDate(born, DateTime.now()),
                  ),
                  child: Text(born == null ? 'Choose a date' : '${MaterialLocalizations.of(context).formatMediumDate(born)}, ${born.year} · ${draft.age} years'),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              initialValue: draft.city,
              textCapitalization: TextCapitalization.words,
              inputFormatters: [Formatters.max(60)],
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: Validators.city,
              decoration: const InputDecoration(labelText: 'City', prefixIcon: Icon(Icons.location_on_outlined)),
              onChanged: (v) => change(draft.copyWith(city: v)),
            ),
            const SizedBox(height: 14),
            TextFormField(
              initialValue: draft.about,
              maxLines: 4,
              maxLength: Validators.aboutMax,
              textCapitalization: TextCapitalization.sentences,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: Validators.about,
              decoration: const InputDecoration(labelText: 'Who are you?', alignLabelWithHint: true),
              onChanged: (v) => change(draft.copyWith(about: v)),
            ),
            const SectionTitle('Background'),
            BackgroundFields(draft: draft, onChanged: change),
            const SectionTitle('About me'),
            AppCard(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Pill(draft.height, icon: Icons.accessibility_new_rounded),
                  for (final MapEntry(:key, :value) in draft.traits.entries)
                    for (final v in value) Pill(traitLabel(key, v), icon: kTraitIcons[key]),
                  for (final goal in draft.lookingFor) Pill(goal, icon: Icons.favorite_border_rounded),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppButton('Edit About Me', icon: Icons.badge_outlined, tone: ButtonTone.outline, onTap: () => Navigator.pushNamed(context, Routes.aboutMe)),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          child: AppButton('Save changes', icon: Icons.check_rounded, busy: edit.saving, onTap: _valid(draft) ? () => _save(context) : null),
        ),
      ),
    );
  }
}
