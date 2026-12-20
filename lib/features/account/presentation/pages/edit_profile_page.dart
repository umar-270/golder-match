import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../app/routes.dart';
import '../../../../core/constants.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../auth/presentation/bloc/session_bloc.dart';
import '../../../profiles/data/dummy_profile_repository.dart';
import '../../../profiles/presentation/profile_widgets.dart';
import '../bloc/profile_draft_bloc.dart';

/// Photos and identity. Everything else lives under "About me".
class EditProfilePage extends StatelessWidget {
  const EditProfilePage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (c) => ProfileDraftBloc(c.read<SessionBloc>().state.me), child: const _EditView());
}

class _EditView extends StatefulWidget {
  const _EditView();
  @override
  State<_EditView> createState() => _EditViewState();
}

class _EditViewState extends State<_EditView> {
  final _form = GlobalKey<FormState>();

  Future<void> _save() async {
    final draft = context.read<ProfileDraftBloc>().state;
    if (!_form.currentState!.validate()) return showToast(context, 'Please fix the highlighted fields', icon: Icons.error_outline_rounded);
    if (draft.photos.isEmpty) return showToast(context, 'Add at least one photo', icon: Icons.photo_outlined);
    context.read<SessionBloc>().add(ProfileSaved(draft));
    await showSuccess(context, title: 'Saved', message: 'Your profile has been updated.', button: 'Done');
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => BlocListener<SessionBloc, SessionState>(
    listenWhen: (a, b) => a.me != b.me,
    listener: (context, s) {
      final draft = context.read<ProfileDraftBloc>().state;
      context.read<ProfileDraftBloc>().add(
        ProfileDraftChanged(s.me.copyWith(
          name: draft.name,
          age: draft.age,
          city: draft.city,
          photos: draft.photos,
          about: draft.about,
          education: draft.education,
          profession: draft.profession,
          maritalStatus: draft.maritalStatus,
          interests: draft.interests,
        )),
      );
    },
    child: Builder(builder: _body),
  );

  Widget _body(BuildContext context) {
    final draft = context.watch<ProfileDraftBloc>().state;
    void change(d) => context.read<ProfileDraftBloc>().add(ProfileDraftChanged(d));
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PhotoGrid(photos: draft.photos, samples: samplePhotos(draft.gender), label: draft.name, onChanged: (p) => change(draft.copyWith(photos: p))),
              const SectionTitle('Personal'),
              TextFormField(
                initialValue: draft.name,
                decoration: const InputDecoration(labelText: 'Nickname / First name', prefixIcon: Icon(Icons.person_outline_rounded)),
                validator: (v) => (v ?? '').trim().length < 2 ? 'Enter your name' : null,
                onChanged: (v) => change(draft.copyWith(name: v)),
              ),
              const SizedBox(height: 14),
              TextFormField(
                initialValue: '${draft.age}',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Age', prefixIcon: Icon(Icons.cake_outlined)),
                validator: (v) {
                  final age = int.tryParse(v ?? '');
                  return age == null || age < 18 || age > 100 ? 'Age must be between 18 and 100' : null;
                },
                onChanged: (v) => change(draft.copyWith(age: int.tryParse(v))),
              ),
              const SizedBox(height: 14),
              Dropdown(
                label: 'City',
                icon: Icons.location_on_outlined,
                value: draft.city,
                items: kCities,
                onChanged: (v) => change(draft.copyWith(city: v)),
              ),
              const SizedBox(height: 14),
              TextFormField(
                initialValue: draft.about,
                maxLines: 4,
                maxLength: 150,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(labelText: 'Who are you?', alignLabelWithHint: true),
                validator: (v) => (v ?? '').trim().length < 10 ? 'Write at least 10 characters about yourself' : null,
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
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          child: AppButton('Save changes', icon: Icons.check_rounded, onTap: _save),
        ),
      ),
    );
  }
}
