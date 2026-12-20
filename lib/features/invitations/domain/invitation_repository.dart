import 'invitation.dart';

abstract class InvitationRepository {
  /// Everything the member sent or received, newest first.
  Future<List<Invitation>> list();

  /// Throws `AppException('invite_limit')` when the free allowance is used up.
  Future<void> send(String toUserId, String note);
  Future<void> respond(String id, {required bool accept});
  Future<void> withdraw(String id);
}
