import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/dependencies.dart';
import '../../../core/services/permission_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/validation/validators.dart';
import '../../../core/widgets/device_actions.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/presentation/session_bloc.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/presentation/profile_widgets.dart';
import 'onboarding_cubit.dart';
import 'selfie_intro.dart';

/// The eight profile setup steps.
class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (c) => OnboardingCubit(c.read<Dependencies>(), c.read<SessionBloc>().state.user!.id),
    child: const _Flow(),
  );
}

class _Flow extends StatelessWidget {
  const _Flow();

  Future<void> _back(BuildContext context, int step) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (step > 0) return context.read<OnboardingCubit>().back();
    final session = context.read<SessionBloc>();
    if (await confirm(context, title: 'Sign out?', message: 'You can finish your profile after signing in again.', yes: 'Sign out')) {
      session.add(LoggedOut());
    }
  }

  Future<void> _finish(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final session = context.read<SessionBloc>();
    final saved = await context.read<OnboardingCubit>().finish();
    if (saved != null) session.add(ProfileChanged(saved));
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<OnboardingCubit, OnboardingState>(
    builder: (context, s) {
      final cubit = context.read<OnboardingCubit>();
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
                      if (s.error != null && s.step == kOnboardingSteps - 1)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(s.error!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.danger, fontSize: 13)),
                        ),
                      if (s.step == 6)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 6),
                          child: Text('Almost there!', style: TextStyle(color: AppColors.gold, fontWeight: FontWeight.w700)),
                        ),
                      SizedBox(
                        width: double.infinity,
                        child: last
                            ? AppButton('Finish', icon: Icons.check_rounded, busy: s.busy, onTap: s.canContinue ? () => _finish(context) : null)
                            : AppButton(
                                s.step == 2 && s.selfie == null || s.step == 4 && s.telegram.isEmpty ? 'Skip for now' : 'Next',
                                trailing: Icons.chevron_right_rounded,
                                onTap: s.canContinue
                                    ? () {
                                        FocusManager.instance.primaryFocus?.unfocus();
                                        cubit.next();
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
    final cubit = context.read<OnboardingCubit>();
    final draft = s.draft;
    final change = cubit.change;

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
              FadeSlideIn(index: i, child: _GenderCard(gender, title, selected: draft?.gender == gender, onTap: () => cubit.chooseGender(gender))),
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
            SelfieIntro(selfie: s.selfie, status: Verification.none, onTaken: cubit.tookSelfie),
          ],
        );
      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _heading('Add at least\n3 photos', 'Nice to meet you, ${draft!.firstName}!'),
            PhotoGrid(photos: draft.photos, label: draft.name, onChanged: (p) => change(draft.copyWith(photos: p))),
            const SizedBox(height: 10),
            Text(
              '${draft.photos.length} of ${Validators.maxPhotos} photos · at least ${Validators.minPhotos} needed',
              textAlign: TextAlign.center,
              style: TextStyle(color: Validators.photos(draft.photos) == null ? AppColors.success : AppColors.muted, fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            _info(Icons.error_rounded, 'One photo must clearly show your face. No nudity, and appear in every photo.'),
          ],
        );
      case 4:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _heading('Telegram', 'Optional. Matches can reach you there once you both agree.'),
            TextFormField(
              initialValue: s.telegram,
              autocorrect: false,
              inputFormatters: [Formatters.username, Formatters.max(32)],
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: (v) => (v ?? '').isEmpty ? null : Validators.telegram(v),
              decoration: const InputDecoration(labelText: 'Telegram username', prefixText: '@', prefixIcon: Icon(Icons.send_rounded)),
              onChanged: cubit.setTelegram,
            ),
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
              maxLength: Validators.aboutMax,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: Validators.about,
              decoration: const InputDecoration(hintText: 'A few honest lines', helperText: 'At least ${Validators.aboutMin} characters'),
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
            _heading('Almost done', 'Your city is needed. Location and notifications are up to you.'),
            _PermissionCard(
              icon: Icons.location_on_outlined,
              title: 'Location',
              body: 'So we can introduce you to people nearby.',
              granted: draft!.latitude != null,
              busy: s.busy,
              action: 'Use my location',
              onTap: () async {
                if (await ensurePermission(context, AppPermission.location)) await cubit.useLocation();
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: ValueKey('city-${draft.latitude}-${draft.longitude}'),
              initialValue: draft.city,
              textCapitalization: TextCapitalization.words,
              inputFormatters: [Formatters.max(60)],
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: Validators.city,
              decoration: const InputDecoration(labelText: 'City', prefixIcon: Icon(Icons.location_city_outlined)),
              onChanged: (v) => change(draft.copyWith(city: v)),
            ),
            const SizedBox(height: 14),
            _PermissionCard(
              icon: Icons.notifications_none_rounded,
              title: 'Notifications',
              body: 'Know when an invitation arrives or is accepted.',
              granted: s.notifications,
              onTap: () async {
                if (await ensurePermission(context, AppPermission.notifications)) cubit.allowedNotifications();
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
    context.read<OnboardingCubit>().birthday(day: box == 0 ? kept : null, month: box == 1 ? kept : null, year: box == 2 ? kept : null);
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
        inputFormatters: [Formatters.digits],
        decoration: InputDecoration(hintText: hint, contentPadding: const EdgeInsets.symmetric(vertical: 16)),
        onChanged: (v) => _type(box, v),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final cubit = context.read<OnboardingCubit>();
    final error = s.birthError;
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
          keyboardType: TextInputType.name,
          inputFormatters: [Formatters.name, Formatters.max(30)],
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: Validators.name,
          decoration: const InputDecoration(hintText: 'Enter your nickname', prefixIcon: Icon(Icons.person_rounded)),
          onChanged: (v) => cubit.change(s.draft!.copyWith(name: v)),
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
  const _PermissionCard({required this.icon, required this.title, required this.body, required this.granted, required this.onTap, this.action = 'Allow', this.busy = false});
  final IconData icon;
  final String title, body;
  final bool granted, busy;
  final String action;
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
            : AppButton(action, tone: ButtonTone.outline, height: 44, busy: busy, onTap: onTap),
      ],
    ),
  );
}
