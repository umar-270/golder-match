import '../domain/invitation.dart';

class DummyInvitationRepository implements InvitationRepository {
  @override
  List<Invitation> seed() {
    final now = DateTime.now();
    Invitation inv(String m, String w, InviteStatus s, int hours, [String note = '']) => Invitation(
      fromId: m,
      toId: w,
      status: s,
      time: now.subtract(Duration(hours: hours)),
      note: note,
    );
    return [
      inv('me_m', 'w2', InviteStatus.pending, 3, 'I loved your note about old havelis.'),
      inv('me_m', 'w4', InviteStatus.accepted, 26),
      inv('me_m', 'w7', InviteStatus.declined, 70),
      inv('m1', 'me_f', InviteStatus.pending, 1, 'Your profile felt genuine. I would love to talk.'),
      inv('m3', 'me_f', InviteStatus.pending, 5, 'A fellow design lover, hello!'),
      inv('m6', 'me_f', InviteStatus.pending, 20),
      inv('m5', 'me_f', InviteStatus.pending, 60),
      inv('x1', 'me_x', InviteStatus.pending, 4, 'Your profile made me smile.'),
      inv('me_x', 'x2', InviteStatus.accepted, 30),
      inv('m2', 'me_f', InviteStatus.accepted, 48),
    ];
  }
}
