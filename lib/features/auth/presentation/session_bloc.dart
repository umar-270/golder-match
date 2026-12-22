import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../app/dependencies.dart';
import '../../../core/errors.dart';
import '../../../core/services/photo_service.dart';
import '../../profiles/domain/profile.dart';
import '../domain/user.dart';

const _installedKey = 'installed', _introKey = 'intro_seen';

sealed class SessionEvent {}

class SessionStarted extends SessionEvent {}

class IntroFinished extends SessionEvent {}

class SignedIn extends SessionEvent {
  SignedIn(this.user);
  final User user;
}

/// The profile was saved through the repository.
class ProfileChanged extends SessionEvent {
  ProfileChanged(this.profile);
  final Profile profile;
}

class LoggedOut extends SessionEvent {}

/// The server no longer accepts the session.
class SessionExpired extends SessionEvent {
  SessionExpired(this.message);
  final String message;
}

class AccountDeleted extends SessionEvent {}

enum SessionStatus { starting, failed, signedOut, needsProfile, ready }

class SessionState extends Equatable {
  const SessionState({this.status = SessionStatus.starting, this.introSeen = false, this.user, this.profile, this.error});
  final SessionStatus status;
  final bool introSeen;
  final User? user;
  final Profile? profile;

  /// Why starting failed, or why the member was signed out.
  final String? error;

  /// Meaningful only while [status] is ready.
  Profile get me => profile ?? const Profile(id: '', gender: Gender.male);

  @override
  List<Object?> get props => [status, introSeen, user, profile, error];
}

class SessionBloc extends Bloc<SessionEvent, SessionState> {
  SessionBloc(this.deps) : super(const SessionState()) {
    _expiry = deps.auth.sessionExpired.listen((message) => add(SessionExpired(message)));
    on<SessionStarted>(_start);
    on<IntroFinished>((e, emit) async {
      await deps.prefs.write(_introKey, '1');
      emit(SessionState(status: state.status, introSeen: true));
    });
    on<SignedIn>((e, emit) => _enter(e.user, emit));
    on<ProfileChanged>((e, emit) => emit(SessionState(status: SessionStatus.ready, introSeen: true, user: state.user, profile: e.profile)));
    on<LoggedOut>((e, emit) async {
      await deps.auth.logout();
      emit(const SessionState(status: SessionStatus.signedOut, introSeen: true));
    });
    on<SessionExpired>((e, emit) async {
      await deps.auth.logout();
      emit(SessionState(status: SessionStatus.signedOut, introSeen: true, error: e.message));
    });
    on<AccountDeleted>((e, emit) async {
      await PhotoFiles.clear();
      emit(const SessionState(status: SessionStatus.signedOut, introSeen: true));
    });
  }

  final Dependencies deps;
  late final StreamSubscription<String> _expiry;

  @override
  Future<void> close() async {
    await _expiry.cancel();
    return super.close();
  }

  Future<void> _start(SessionStarted e, Emitter<SessionState> emit) async {
    emit(const SessionState());
    final splash = Future<void>.delayed(deps.splash);
    try {
      // iOS keeps the Keychain after an uninstall, so a fresh install clears it.
      if (deps.prefs.read(_installedKey) == null) {
        await deps.secure.clear();
        await deps.prefs.write(_installedKey, '1');
      }
      final user = await deps.auth.restore();
      await splash;
      if (user == null) {
        emit(SessionState(status: SessionStatus.signedOut, introSeen: deps.prefs.read(_introKey) != null));
      } else {
        await _enter(user, emit);
      }
    } catch (error) {
      await splash;
      emit(SessionState(status: SessionStatus.failed, error: errorText(error)));
    }
  }

  Future<void> _enter(User user, Emitter<SessionState> emit) async {
    try {
      final profile = await deps.profiles.me();
      emit(SessionState(status: profile == null ? SessionStatus.needsProfile : SessionStatus.ready, introSeen: true, user: user, profile: profile));
    } catch (error) {
      emit(SessionState(status: SessionStatus.failed, introSeen: true, error: errorText(error)));
    }
  }
}
