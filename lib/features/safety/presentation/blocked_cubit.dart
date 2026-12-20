import '../../../core/bloc/load_cubit.dart';
import '../../../core/errors.dart';
import '../../profiles/domain/profile.dart';
import '../domain/safety_repository.dart';

class BlockedCubit extends LoadCubit<List<Profile>> {
  BlockedCubit(this.repo);
  final SafetyRepository repo;

  @override
  Future<List<Profile>> fetch() => repo.blocked();

  Future<String?> block(String id) => mutate(() => repo.block(id));
  Future<String?> unblock(String id) => mutate(() => repo.unblock(id));

  Future<String?> report(String? userId, String reason) async {
    try {
      await repo.report(userId, reason);
      return null;
    } catch (e) {
      return errorText(e);
    }
  }
}
