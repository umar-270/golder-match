import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors.dart';
import '../../profiles/domain/profile.dart';
import '../../profiles/domain/profile_repository.dart';

class ProfileEdit extends Equatable {
  const ProfileEdit(this.draft, {this.saving = false});
  final Profile draft;
  final bool saving;

  @override
  List<Object?> get props => [draft, saving];
}

/// Unsaved edits to the member's own profile.
class ProfileEditCubit extends Cubit<ProfileEdit> {
  ProfileEditCubit(this.repo, Profile me) : super(ProfileEdit(me));
  final ProfileRepository repo;

  void change(Profile draft) => emit(ProfileEdit(draft));

  /// Uploads new photos, then saves. `saved` is null when it failed.
  Future<({Profile? saved, String? error})> save() async {
    final draft = state.draft;
    emit(ProfileEdit(draft, saving: true));
    try {
      final photos = [for (final p in draft.photos) await repo.uploadPhoto(p)];
      final saved = await repo.save(draft.copyWith(photos: photos));
      if (!isClosed) emit(ProfileEdit(saved));
      return (saved: saved, error: null);
    } catch (e) {
      if (!isClosed) emit(ProfileEdit(draft));
      return (saved: null, error: errorText(e));
    }
  }
}
