import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../profiles/domain/profile.dart';
import '../domain/birthday.dart';

const kOnboardingSteps = 8;

sealed class OnboardingEvent {}

class GenderChosen extends OnboardingEvent {
  GenderChosen(this.gender);
  final Gender gender;
}

class DraftChanged extends OnboardingEvent {
  DraftChanged(this.draft);
  final Profile draft;
}

class BirthdayChanged extends OnboardingEvent {
  BirthdayChanged({this.day, this.month, this.year});
  final String? day, month, year;
}

class TelegramSet extends OnboardingEvent {
  TelegramSet(this.handle);
  final String handle;
}

class PermissionGranted extends OnboardingEvent {
  PermissionGranted({this.location, this.notifications});
  final bool? location, notifications;
}

class StepForward extends OnboardingEvent {}

class StepBack extends OnboardingEvent {}

class OnboardingState extends Equatable {
  const OnboardingState({this.step = 0, this.draft, this.day = '', this.month = '', this.year = '', this.telegram, this.location = false, this.notifications = false});
  final int step;

  /// Null until a gender is chosen.
  final Profile? draft;
  final String day, month, year;
  final String? telegram;
  final bool location, notifications;

  int? get age => ageFrom(day, month, year, DateTime.now());

  /// Whether the current step is complete enough to move on.
  bool get canContinue => switch (step) {
    0 => draft != null,
    1 => (draft?.name.trim().length ?? 0) >= 2 && (age ?? 0) >= 18 && age! <= 100,
    2 => draft?.verified ?? false,
    3 => (draft?.photos.length ?? 0) >= 3,
    5 => (draft?.about.trim().length ?? 0) >= 10,
    6 => draft?.lookingFor.isNotEmpty ?? false,
    7 => location,
    _ => true,
  };

  OnboardingState copyWith({int? step, Profile? draft, String? day, String? month, String? year, String? telegram, bool? location, bool? notifications}) => OnboardingState(
    step: step ?? this.step,
    draft: draft ?? this.draft,
    day: day ?? this.day,
    month: month ?? this.month,
    year: year ?? this.year,
    telegram: telegram ?? this.telegram,
    location: location ?? this.location,
    notifications: notifications ?? this.notifications,
  );

  @override
  List<Object?> get props => [step, draft, day, month, year, telegram, location, notifications];
}

class OnboardingBloc extends Bloc<OnboardingEvent, OnboardingState> {
  OnboardingBloc(ProfileRepository repo) : super(const OnboardingState()) {
    on<GenderChosen>((e, emit) {
      if (state.draft?.gender == e.gender) return;
      final blank = repo.me(e.gender).copyWith(name: '', photos: const [], about: '', lookingFor: const [], traits: const {}, verification: Verification.none);
      emit(state.copyWith(draft: blank));
    });
    on<DraftChanged>((e, emit) => emit(state.copyWith(draft: e.draft)));
    on<BirthdayChanged>((e, emit) => emit(state.copyWith(day: e.day, month: e.month, year: e.year)));
    on<TelegramSet>((e, emit) => emit(state.copyWith(telegram: e.handle)));
    on<PermissionGranted>((e, emit) => emit(state.copyWith(location: e.location, notifications: e.notifications)));
    on<StepForward>((e, emit) {
      if (state.canContinue && state.step < kOnboardingSteps - 1) emit(state.copyWith(step: state.step + 1));
    });
    on<StepBack>((e, emit) {
      if (state.step > 0) emit(state.copyWith(step: state.step - 1));
    });
  }
}
