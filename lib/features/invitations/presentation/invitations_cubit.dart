import '../../../core/bloc/load_cubit.dart';
import '../domain/invitation.dart';
import '../domain/invitation_repository.dart';

class InvitationsCubit extends LoadCubit<List<Invitation>> {
  InvitationsCubit(this.repo);
  final InvitationRepository repo;
  Object? lastError;

  @override
  Future<List<Invitation>> fetch() => repo.list();

  Invitation? withMember(String userId) => state.data?.where((i) => i.fromId == userId || i.toId == userId).firstOrNull;

  Future<String?> send(String toUserId, String note) => mutate(() async {
    lastError = null;
    try {
      await repo.send(toUserId, note.trim());
    } catch (e) {
      lastError = e;
      rethrow;
    }
  });

  Future<String?> respond(Invitation i, {required bool accept}) => mutate(() => repo.respond(i.id, accept: accept));

  Future<String?> withdraw(Invitation i) => mutate(() => repo.withdraw(i.id));
}
