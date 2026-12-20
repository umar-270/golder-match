import '../../../core/bloc/load_cubit.dart';
import '../domain/profile.dart';
import '../domain/profile_repository.dart';

/// One member's profile.
class ProfileCubit extends LoadCubit<Profile> {
  ProfileCubit(this.repo, this.id);
  final ProfileRepository repo;
  final String id;

  @override
  Future<Profile> fetch() => repo.byId(id);
}
