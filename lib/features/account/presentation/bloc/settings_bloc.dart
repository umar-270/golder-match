import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class SettingsEvent {}

class SettingsChanged extends SettingsEvent {
  SettingsChanged(this.settings);
  final SettingsState settings;
}

class ProfileBlocked extends SettingsEvent {
  ProfileBlocked(this.id);
  final String id;
}

class ProfileUnblocked extends SettingsEvent {
  ProfileUnblocked(this.id);
  final String id;
}

class SettingsState extends Equatable {
  const SettingsState({
    this.hideProfile = false,
    this.showOnline = true,
    this.whoCanInvite = 'Verified members',
    this.pushInvites = true,
    this.pushMessages = true,
    this.emailUpdates = false,
    this.language = 'English',
    this.blocked = const {},
  });
  final bool hideProfile, showOnline, pushInvites, pushMessages, emailUpdates;
  final String whoCanInvite, language;
  final Set<String> blocked;

  SettingsState copyWith({
    bool? hideProfile,
    bool? showOnline,
    String? whoCanInvite,
    bool? pushInvites,
    bool? pushMessages,
    bool? emailUpdates,
    String? language,
    Set<String>? blocked,
  }) => SettingsState(
    hideProfile: hideProfile ?? this.hideProfile,
    showOnline: showOnline ?? this.showOnline,
    whoCanInvite: whoCanInvite ?? this.whoCanInvite,
    pushInvites: pushInvites ?? this.pushInvites,
    pushMessages: pushMessages ?? this.pushMessages,
    emailUpdates: emailUpdates ?? this.emailUpdates,
    language: language ?? this.language,
    blocked: blocked ?? this.blocked,
  );

  @override
  List<Object?> get props => [hideProfile, showOnline, whoCanInvite, pushInvites, pushMessages, emailUpdates, language, blocked];
}

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc() : super(const SettingsState()) {
    on<SettingsChanged>((e, emit) => emit(e.settings));
    on<ProfileBlocked>((e, emit) => emit(state.copyWith(blocked: {...state.blocked, e.id})));
    on<ProfileUnblocked>((e, emit) => emit(state.copyWith(blocked: {...state.blocked}..remove(e.id))));
  }
}
