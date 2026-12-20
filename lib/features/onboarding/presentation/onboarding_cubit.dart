import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/dependencies.dart';
import '../../../core/errors.dart';
import '../../../core/validation/validators.dart';
import '../../profiles/domain/profile.dart';

const kOnboardingSteps = 8;

class OnboardingState extends Equatable {
  const OnboardingState({
    this.step = 0,
    this.draft,
    this.day = '',
    this.month = '',
    this.year = '',
    this.selfie,
    this.telegram = '',
    this.locationAllowed = false,
    this.notifications = false,
    this.busy = false,
    this.error,
  });

  final int step;

  /// Null until a gender is chosen.
  final Profile? draft;
  final String day, month, year, telegram;
  final String? selfie, error;
  final bool locationAllowed, notifications, busy;

  DateTime? get birthDate => Validators.parseDate(day, month, year, DateTime.now());

  /// Null while the date is unfinished or acceptable.
  String? get birthError => year.length < 4 ? null : Validators.birthDate(birthDate, DateTime.now());

  /// Whether the current step is complete enough to move on.
  bool get canContinue => switch (step) {
    0 => draft != null,
    1 => Validators.name(draft?.name) == null && year.length == 4 && birthError == null,
    3 => Validators.photos(draft?.photos ?? const []) == null,
    4 => telegram.isEmpty || Validators.telegram(telegram) == null,
    5 => Validators.about(draft?.about) == null,
    6 => draft?.lookingFor.isNotEmpty ?? false,
    7 => Validators.city(draft?.city) == null,
    _ => true,
  };

  OnboardingState copyWith({
    int? step,
    Profile? draft,
    String? day,
    String? month,
    String? year,
    String? selfie,
    String? telegram,
    bool? locationAllowed,
    bool? notifications,
    bool? busy,
    String? error,
  }) => OnboardingState(
    step: step ?? this.step,
    draft: draft ?? this.draft,
    day: day ?? this.day,
    month: month ?? this.month,
    year: year ?? this.year,
    selfie: selfie ?? this.selfie,
    telegram: telegram ?? this.telegram,
    locationAllowed: locationAllowed ?? this.locationAllowed,
    notifications: notifications ?? this.notifications,
    busy: busy ?? this.busy,
    // An error is cleared by the next change.
    error: error,
  );

  @override
  List<Object?> get props => [step, draft, day, month, year, selfie, telegram, locationAllowed, notifications, busy, error];
}

/// Profile setup after the account is created.
class OnboardingCubit extends Cubit<OnboardingState> {
  OnboardingCubit(this.deps, this.userId) : super(const OnboardingState());
  final Dependencies deps;
  final String userId;

  void chooseGender(Gender g) =>
      emit(state.copyWith(draft: state.draft?.copyWith(gender: g) ?? Profile(id: userId, gender: g)));

  void change(Profile draft) => emit(state.copyWith(draft: draft));
  void birthday({String? day, String? month, String? year}) => emit(state.copyWith(day: day, month: month, year: year));
  void tookSelfie(String ref) => emit(state.copyWith(selfie: ref));
  void setTelegram(String handle) => emit(state.copyWith(telegram: handle.trim()));
  void allowedNotifications() => emit(state.copyWith(notifications: true));

  Future<void> useLocation() async {
    emit(state.copyWith(busy: true, locationAllowed: true));
    try {
      final fix = await deps.location.current();
      final draft = state.draft!;
      emit(state.copyWith(
        busy: false,
        draft: draft.copyWith(latitude: fix.latitude, longitude: fix.longitude, city: fix.city.isEmpty ? null : fix.city),
        error: fix.city.isEmpty ? 'Position found. Type your city name below.' : null,
      ));
    } catch (e) {
      emit(state.copyWith(busy: false, error: errorText(e)));
    }
  }

  void next() {
    if (state.canContinue && state.step < kOnboardingSteps - 1) emit(state.copyWith(step: state.step + 1));
  }

  void back() {
    if (state.step > 0) emit(state.copyWith(step: state.step - 1));
  }

  /// Saves the profile. Returns it, or null with [OnboardingState.error] set.
  Future<Profile?> finish() async {
    if (state.busy || !state.canContinue) return null;
    emit(state.copyWith(busy: true));
    try {
      final born = state.birthDate!;
      final photos = [for (final p in state.draft!.photos) await deps.profiles.uploadPhoto(p)];
      var saved = await deps.profiles.save(state.draft!.copyWith(
        birthDate: born,
        age: Validators.ageOn(born, DateTime.now()),
        name: state.draft!.name.trim(),
        about: state.draft!.about.trim(),
        city: state.draft!.city.trim(),
        photos: photos,
        telegram: () => state.telegram.isEmpty ? null : state.telegram,
      ));
      if (state.selfie != null) {
        // A failed upload does not lose the profile; it can be retried under ID verification.
        try {
          saved = await deps.profiles.submitSelfie(state.selfie!);
        } catch (e) {
          debugPrint('Selfie upload failed: $e');
        }
      }
      if (state.notifications) {
        try {
          final token = await deps.push.token();
          if (token != null) await deps.notifications.registerPushToken(token, defaultTargetPlatform.name.toLowerCase());
        } catch (e) {
          debugPrint('Push registration failed: $e');
        }
      }
      return saved;
    } catch (e) {
      emit(state.copyWith(busy: false, error: errorText(e)));
      return null;
    }
  }
}
