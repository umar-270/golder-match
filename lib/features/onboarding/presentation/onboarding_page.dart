import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/routes.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';
import '../../account/presentation/pages/connect_telegram.dart';
import '../../account/presentation/pages/location_prompt.dart';
import '../../auth/presentation/bloc/session_bloc.dart';
import '../../invitations/presentation/invitation_bloc.dart';
import '../../profiles/data/dummy_profile_repository.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/presentation/profile_widgets.dart';
import '../data/dummy_face_check.dart';
import '../domain/face_check.dart';
import 'face_bloc.dart';
import 'face_check_view.dart';
import 'onboarding_bloc.dart';

/// The eight sign-up steps.
class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context) => RepositoryProvider<FaceCheckRepository>(
    create: (_) => DummyFaceCheck(),
    child: MultiBlocProvider(
      providers: [
        BlocProvider(create: (c) => OnboardingBloc(c.read<ProfileRepository>())),
        BlocProvider(create: (c) => FaceBloc(c.read<FaceCheckRepository>())),
      ],
      child: const _Flow(),
    ),
  );
}

class _Flow extends StatelessWidget {
  const _Flow();

  void _back(BuildContext context, int step) {
    FocusManager.instance.primaryFocus?.unfocus();
    if (step > 0) {
      context.read<OnboardingBloc>().add(StepBack());
    } else {
      Navigator.pushReplacementNamed(context, Routes.login);
    }
  }

  Future<void> _finish(BuildContext context, OnboardingState s) async {
    if (!s.location) {
      if (!await askLocation(context) || !context.mounted) return;
      context.read<OnboardingBloc>().add(PermissionGranted(location: true));
    }
    final draft = s.draft!.copyWith(age: s.age, city: 'Karachi');
    context.read<SessionBloc>()
      ..add(ProfileSaved(draft))
      ..add(GenderSwitched(draft.gender))
      ..add(TelegramChanged(s.telegram?.isEmpty ?? true ? null : s.telegram))
      ..add(PermissionsChanged(location: true, notifications: s.notifications));
    context.read<InvitationBloc>().add(NewMemberStarted(draft.id));
    Navigator.pushNamedAndRemoveUntil(context, Routes.shell, (_) => false);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<OnboardingBloc, OnboardingState>(
    builder: (context, s) {
      final bloc = context.read<OnboardingBloc>();
      final last = s.step == kOnboardingSteps - 1;
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back(context, s.step);
        },
        child: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 4, 18, 4),
                  child: Row(
                    children: [
                      IconButton(tooltip: 'Back', icon: const Icon(Icons.arrow_back_rounded), onPressed: () => _back(context, s.step)),
                      for (var i = 0; i < kOnboardingSteps; i++)
                        Expanded(
                          child: Container(
                            height: 6,
                            margin: const EdgeInsets.symmetric(horizontal: 2.5),
                            alignment: Alignment.centerLeft,
                            decoration: BoxDecoration(color: AppColors.plumMid, borderRadius: BorderRadius.circular(4), border: Border.all(color: roseEdge(.18))),
                            child: AnimatedFractionallySizedBox(
                              duration: const Duration(milliseconds: 450),
                              curve: Curves.easeOutCubic,
                              widthFactor: i <= s.step ? 1 : 0,
                              heightFactor: 1,
                              child: DecoratedBox(
                                decoration: BoxDecoration(gradient: AppGradients.rose, borderRadius: BorderRadius.circular(4), boxShadow: roseGlow(.5)),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 320),
                    layoutBuilder: (current, previous) => Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(position: Tween(begin: const Offset(.08, 0), end: Offset.zero).animate(a), child: child),
                    ),
                    child: SingleChildScrollView(
                      key: ValueKey(s.step),
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                      child: SizedBox(width: double.infinity, child: _step(context, s)),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
                  child: Column(
                    children: [
                      if (s.step == 6)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 6),
                          child: Text('Almost there!', style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700)),
                        ),
                      SizedBox(
                        width: double.infinity,
                        child: last
                            ? AppButton('Finish', icon: Icons.check_rounded, onTap: () => _finish(context, s))
                            : s.step == 2 && !(s.draft?.verified ?? false)
                            ? const SizedBox.shrink()
                            : AppButton(
                                'Next',
                                trailing: Icons.chevron_right_rounded,
                                onTap: s.canContinue
                                    ? () {
                                        FocusManager.instance.primaryFocus?.unfocus();
                                        bloc.add(StepForward());
                                      }
                                    : null,
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _heading(String title, [String? sub, String? small]) => Padding(
    padding: const EdgeInsets.only(bottom: 22),
    child: Column(
      children: [
        const GoldenLogo(size: 48),
        const SizedBox(height: 10),
        Text(title, textAlign: TextAlign.center, style: display(27, weight: FontWeight.w400)),
        if (small != null) Text(small, textAlign: TextAlign.center, style: display(21, weight: FontWeight.w400)),
        if (sub != null) ...[const SizedBox(height: 8), Text(sub, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted, height: 1.45))],
      ],
    ),
  );

  Widget _info(IconData icon, String text) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(gradient: AppGradients.glass, borderRadius: BorderRadius.circular(18), border: Border.all(color: roseEdge())),
    child: Row(
      children: [
        Icon(icon, color: AppColors.peach),
        const SizedBox(width: 12),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 12.5, height: 1.4, color: AppColors.text))),
      ],
    ),
  );

  Widget _step(BuildContext context, OnboardingState s) {
    final bloc = context.read<OnboardingBloc>();
    final draft = s.draft;
    void change(Profile p) => bloc.add(DraftChanged(p));

    switch (s.step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _heading('Hey there!', null, "What's your gender?"),
            for (final (i, (gender, title)) in const [
              (Gender.male, 'I am a Man'),
              (Gender.female, 'I am a Woman'),
              (Gender.lgbtq, 'I am LGBTQ+'),
            ].indexed)
              FadeSlideIn(index: i, child: _GenderCard(gender, title, selected: draft?.gender == gender, onTap: () => bloc.add(GenderChosen(gender)))),
            _info(Icons.lock_rounded, 'Your information is private and will never be shared.'),
          ],
        );
      case 1:
        return _NameAndBirthday(s);
      case 2:
        return Column(
          children: [
            const GoldenLogo(size: 48),
            const SizedBox(height: 8),
            FaceIntro(
          preview: samplePhotos(draft!.gender).first,
          verified: draft.verified,
          onVerified: () => change(draft.copyWith(verification: Verification.verified)),
            ),
          ],
        );
      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _heading('Add at least\n3 photos', 'Nice to meet you, ${draft!.firstName}!'),
            PhotoGrid(photos: draft.photos, samples: samplePhotos(draft.gender), label: draft.name, onChanged: (p) => change(draft.copyWith(photos: p))),
            const SizedBox(height: 14),
            _info(Icons.error_rounded, 'One photo must clearly show your face. No nudity, and appear in every photo.'),
          ],
        );
      case 4:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _heading('Connect Telegram', 'Optional. Matches can reach you there once you both agree. Tap Next to skip.'),
            TelegramCard(handle: s.telegram, onChanged: (h) => bloc.add(TelegramSet(h ?? ''))),
          ],
        );
      case 5:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _heading('About you', 'Who are you, and what makes you great company?'),
            TextFormField(
              initialValue: draft!.about,
              maxLines: 5,
              maxLength: 150,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'A few honest lines', helperText: 'At least 10 characters'),
              onChanged: (v) => change(draft.copyWith(about: v)),
            ),
          ],
        );
      case 6:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _heading('Tell us more', 'Only "Looking for" is required.'),
            TraitFields(draft: draft!, onChanged: change),
          ],
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _heading('Permissions', 'Location is required. Notifications are up to you.'),
            _PermissionCard(
              icon: Icons.location_on_outlined,
              title: 'Location Required',
              body: 'So we can introduce you to people nearby.',
              granted: s.location,
              onTap: () async {
                if (await askLocation(context)) bloc.add(PermissionGranted(location: true));
              },
            ),
            const SizedBox(height: 14),
            _PermissionCard(
              icon: Icons.notifications_none_rounded,
              title: 'Notifications',
              body: 'Know when an invitation arrives or is accepted.',
              granted: s.notifications,
              onTap: () async {
                final yes = await confirm(context, title: '"Golden Match" would like to send notifications', message: 'Alerts for invitations and messages.', yes: 'Allow');
                if (yes) bloc.add(PermissionGranted(notifications: true));
              },
            ),
          ],
        );
    }
  }
}

class _GenderCard extends StatelessWidget {
  const _GenderCard(this.gender, this.title, {required this.selected, required this.onTap});
  final Gender gender;
  final String title;
  final bool selected;
  final VoidCallback onTap;

  Widget _icon() => gender == Gender.lgbtq
      ? ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (r) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE5484D), Color(0xFFF5893B), Color(0xFFF8D94A), Color(0xFF4DB870), Color(0xFF3F7FE0), Color(0xFF8B57C9)],
          ).createShader(r),
          child: const Icon(Icons.favorite_rounded, size: 52, color: Colors.white),
        )
      : Icon(gender == Gender.male ? Icons.man_rounded : Icons.woman_rounded, size: 56, color: AppColors.peach);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Semantics(
      button: true,
      selected: selected,
      child: AppCard(
        selected: selected,
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Row(
          children: [
            SizedBox(width: 60, child: Center(child: _icon())),
            const SizedBox(width: 16),
            Expanded(
              child: Text(title, style: const TextStyle(color: AppColors.text, fontSize: 16, fontWeight: FontWeight.w600)),
            ),
            AnimatedScale(
              scale: selected ? 1 : 0,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutBack,
              child: const CircleAvatar(radius: 14, backgroundColor: AppColors.peach, child: Icon(Icons.check_rounded, size: 18, color: AppColors.plum)),
            ),
          ],
        ),
      ),
    ),
  );
}

class _NameAndBirthday extends StatefulWidget {
  const _NameAndBirthday(this.state);
  final OnboardingState state;
  @override
  State<_NameAndBirthday> createState() => _NameAndBirthdayState();
}

class _NameAndBirthdayState extends State<_NameAndBirthday> {
  late final _day = TextEditingController(text: widget.state.day);
  late final _month = TextEditingController(text: widget.state.month);
  late final _year = TextEditingController(text: widget.state.year);
  final _monthFocus = FocusNode(), _yearFocus = FocusNode();

  @override
  void dispose() {
    for (final c in [_day, _month, _year]) {
      c.dispose();
    }
    _monthFocus.dispose();
    _yearFocus.dispose();
    super.dispose();
  }

  /// Digits past the end of a box carry into the next one, so fast typing and pasting lose nothing.
  void _type(int box, String value) {
    final (controller, length) = [(_day, 2), (_month, 2), (_year, 4)][box];
    final kept = value.length > length ? value.substring(0, length) : value;
    if (controller.text != kept) controller.text = kept;
    context.read<OnboardingBloc>().add(
      BirthdayChanged(day: box == 0 ? kept : null, month: box == 1 ? kept : null, year: box == 2 ? kept : null),
    );
    if (kept.length < length || box == 2) return;
    final next = [_month, _year][box];
    [_monthFocus, _yearFocus][box].requestFocus();
    final rest = value.substring(length);
    if (rest.isNotEmpty) {
      _type(box + 1, next.text + rest);
      next.selection = TextSelection.collapsed(offset: next.text.length);
    }
  }

  Widget _box(String hint, TextEditingController c, int box, {FocusNode? focus, int flex = 2}) => Expanded(
    flex: flex,
    child: Padding(
      padding: const EdgeInsets.only(right: 8),
      child: TextField(
        controller: c,
        focusNode: focus,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(hintText: hint, contentPadding: const EdgeInsets.symmetric(vertical: 16)),
        onChanged: (v) => _type(box, v),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final bloc = context.read<OnboardingBloc>();
    final age = s.age;
    final error = s.year.length < 4
        ? null
        : age == null
        ? 'Enter a real date'
        : (age < 18 ? 'You must be at least 18 years old' : (age > 100 ? 'Check the year' : null));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Center(child: GoldenLogo(size: 48)),
        const SizedBox(height: 10),
        Text('What should\nwe call you?', textAlign: TextAlign.center, style: display(27, weight: FontWeight.w400)),
        const SizedBox(height: 26),
        TextFormField(
          initialValue: s.draft!.name,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(hintText: 'Enter your nickname', prefixIcon: Icon(Icons.person_rounded)),
          onChanged: (v) => bloc.add(DraftChanged(s.draft!.copyWith(name: v))),
        ),
        const SizedBox(height: 26),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.cake_rounded, color: AppColors.peach),
            const SizedBox(width: 10),
            Text('Your birthday', style: display(18, weight: FontWeight.w400)),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            _box('DD', _day, 0),
            _box('MM', _month, 1, focus: _monthFocus),
            _box('YYYY', _year, 2, focus: _yearFocus, flex: 3),
          ],
        ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline_rounded, size: 18, color: error == null ? AppColors.gold : AppColors.danger),
            const SizedBox(width: 8),
            Flexible(
              child: Text(error ?? 'You must be at least 18 years old', style: TextStyle(color: error == null ? AppColors.text : AppColors.danger, fontSize: 13)),
            ),
          ],
        ),
      ],
    );
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({required this.icon, required this.title, required this.body, required this.granted, required this.onTap});
  final IconData icon;
  final String title, body;
  final bool granted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, color: AppColors.peach, size: 30),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: display(17)),
                  Text(body, style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        granted
            ? const Center(child: Pill('Allowed', icon: Icons.check_rounded, color: AppColors.success))
            : AppButton('Allow', tone: ButtonTone.outline, height: 44, onTap: onTap),
      ],
    ),
  );
}
