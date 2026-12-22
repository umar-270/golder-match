import '../../../core/bloc/load_cubit.dart';
import '../domain/invitation.dart';
import '../domain/invitation_repository.dart';

class InvitationsCubit extends LoadCubit<List<Invitation>> {
  InvitationsCubit(this.repo);
  final InvitationRepository repo;
  Object? lastError;

  @override
  Future<List<Invitation>> fetch() => repo.list();

  /// Compares the other side only: the own user id can equal someone's profile id.
  Invitation? withMember(String id) => state.data?.where((i) => i.profile?.id == id).firstOrNull;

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
