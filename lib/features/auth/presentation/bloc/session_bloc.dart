import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../profiles/domain/profile.dart';

sealed class SessionEvent {}

class GenderSwitched extends SessionEvent {
  GenderSwitched(this.gender);
  final Gender gender;
}

class ProfileSaved extends SessionEvent {
  ProfileSaved(this.profile);
  final Profile profile;
}

class FaceVerified extends SessionEvent {}

class SignedIn extends SessionEvent {
  SignedIn(this.contact);
  final String contact;
}

class TelegramChanged extends SessionEvent {
  TelegramChanged(this.handle);
  final String? handle;
}

class PermissionsChanged extends SessionEvent {
  PermissionsChanged({this.location, this.notifications});
  final bool? location, notifications;
}

/// Who is signed in. The demo keeps one member of each kind so every side can be tried.
class SessionState extends Equatable {
  const SessionState({
    required this.gender,
    required this.male,
    required this.female,
    required this.lgbtq,
    this.contact = 'member@goldenmatch.example',
    this.telegram,
    this.location = false,
    this.notifications = false,
  });
  final Gender gender;
  final Profile male, female, lgbtq;
  final String contact;
  final String? telegram;
  final bool location, notifications;

  bool get isMale => gender == Gender.male;
  Profile get me => switch (gender) { Gender.male => male, Gender.female => female, Gender.lgbtq => lgbtq };

  SessionState copyWith({
    Gender? gender,
    Profile? male,
    Profile? female,
    Profile? lgbtq,
    String? contact,
    String? Function()? telegram,
    bool? location,
    bool? notifications,
  }) => SessionState(
    gender: gender ?? this.gender,
    male: male ?? this.male,
    female: female ?? this.female,
    lgbtq: lgbtq ?? this.lgbtq,
    contact: contact ?? this.contact,
    telegram: telegram == null ? this.telegram : telegram(),
    location: location ?? this.location,
    notifications: notifications ?? this.notifications,
  );

  SessionState withProfile(Profile p) => switch (p.gender) {
    Gender.male => copyWith(male: p),
    Gender.female => copyWith(female: p),
    Gender.lgbtq => copyWith(lgbtq: p),
  };

  @override
  List<Object?> get props => [gender, male, female, lgbtq, contact, telegram, location, notifications];
}

class SessionBloc extends Bloc<SessionEvent, SessionState> {
  SessionBloc(ProfileRepository repo)
    : super(SessionState(gender: Gender.male, male: repo.me(Gender.male), female: repo.me(Gender.female), lgbtq: repo.me(Gender.lgbtq))) {
    on<GenderSwitched>((e, emit) => emit(state.copyWith(gender: e.gender)));
    on<ProfileSaved>((e, emit) => emit(state.withProfile(e.profile)));
    on<FaceVerified>((e, emit) => emit(state.withProfile(state.me.copyWith(verification: Verification.verified))));
    on<SignedIn>((e, emit) => emit(state.copyWith(contact: e.contact)));
    on<TelegramChanged>((e, emit) => emit(state.copyWith(telegram: () => e.handle)));
    on<PermissionsChanged>((e, emit) => emit(state.copyWith(location: e.location, notifications: e.notifications)));
  }
}
