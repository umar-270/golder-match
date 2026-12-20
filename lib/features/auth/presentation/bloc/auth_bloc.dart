import 'package:flutter_bloc/flutter_bloc.dart';

sealed class AuthEvent {}

/// Demo sign in: any well formed input succeeds.
class AuthSubmitted extends AuthEvent {}

enum AuthStatus { idle, loading, success }

class AuthBloc extends Bloc<AuthEvent, AuthStatus> {
  AuthBloc() : super(AuthStatus.idle) {
    on<AuthSubmitted>((e, emit) async {
      if (state == AuthStatus.loading) return;
      emit(AuthStatus.loading);
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      emit(AuthStatus.success);
    });
  }
}

