import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../profiles/domain/profile.dart';

class ProfileDraftChanged {
  ProfileDraftChanged(this.draft);
  final Profile draft;
}

/// Unsaved edits shared by "About me" and "Edit profile".
class ProfileDraftBloc extends Bloc<ProfileDraftChanged, Profile> {
  ProfileDraftBloc(super.initialState) {
    on<ProfileDraftChanged>((e, emit) => emit(e.draft));
  }
}
