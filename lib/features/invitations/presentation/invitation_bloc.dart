import 'package:flutter_bloc/flutter_bloc.dart';

import '../../profiles/domain/profile.dart';
import '../domain/invitation.dart';

sealed class InvitationEvent {}

class InvitationSent extends InvitationEvent {
  InvitationSent(this.fromId, this.toId, [this.note = '']);
  final String fromId, toId, note;
}

class InvitationResponded extends InvitationEvent {
  InvitationResponded(this.invitation, {required this.accept});
  final Invitation invitation;
  final bool accept;
}

class InvitationWithdrawn extends InvitationEvent {
  InvitationWithdrawn(this.invitation);
  final Invitation invitation;
}

/// A freshly signed-up member has sent nothing and matched nobody yet.
class NewMemberStarted extends InvitationEvent {
  NewMemberStarted(this.id);
  final String id;
}

class InvitationBloc extends Bloc<InvitationEvent, List<Invitation>> {
  InvitationBloc(InvitationRepository repo) : super(repo.seed()) {
    on<NewMemberStarted>(
      (e, emit) => emit([
        for (final i in state)
          if (i.fromId != e.id && !(i.toId == e.id && i.status == InviteStatus.accepted)) i,
      ]),
    );
    on<InvitationSent>((e, emit) {
      if (state.any((i) => i.key == '${e.fromId}|${e.toId}')) return;
      emit([Invitation(fromId: e.fromId, toId: e.toId, status: InviteStatus.pending, time: DateTime.now(), note: e.note), ...state]);
    });
    on<InvitationResponded>((e, emit) {
      if (e.invitation.expired) return;
      emit([for (final i in state) i.key == e.invitation.key ? i.withStatus(e.accept ? InviteStatus.accepted : InviteStatus.declined) : i]);
    });
    on<InvitationWithdrawn>(
      (e, emit) => emit([
        for (final i in state)
          if (i.key != e.invitation.key) i,
      ]),
    );
  }
}

extension VisibleInvitations on List<Invitation> {
  /// Invitations involving [me], leaving out people [me] has blocked.
  List<Invitation> visibleTo(String me, Set<String> blocked) => [
    for (final i in this)
      if ((i.fromId == me || i.toId == me) && !blocked.contains(i.partnerOf(me))) i,
  ];
}

extension InvitationQueries on List<Invitation> {
  List<Invitation> involving(String id) => [
    for (final i in this)
      if (i.fromId == id || i.toId == id) i,
  ];

  List<Invitation> acceptedFor(String id) => [
    for (final i in involving(id))
      if (i.status == InviteStatus.accepted) i,
  ];

  /// Senders may browse (null). A woman only sees men whose invitation to her is live.
  Set<String>? scopeFor(Profile me) => me.gender != Gender.female
      ? null
      : {
          for (final i in involving(me.id))
            if (i.live) i.fromId,
        };

  Invitation? between(String a, String b) {
    for (final i in this) {
      if ((i.fromId == a && i.toId == b) || (i.fromId == b && i.toId == a)) return i;
    }
    return null;
  }
}
