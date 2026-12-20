import 'package:equatable/equatable.dart';

enum InviteStatus { pending, accepted, declined }

/// Sent by one member (`fromId`) and answered by another (`toId`).
class Invitation extends Equatable {
  const Invitation({required this.fromId, required this.toId, required this.status, required this.time, this.note = ''});
  final String fromId, toId, note;
  final InviteStatus status;
  final DateTime time;

  /// How long the invited member has to answer.
  static const window = Duration(hours: 48);

  DateTime get expiresAt => time.add(window);
  bool get expired => status == InviteStatus.pending && !DateTime.now().isBefore(expiresAt);

  /// Accepted, or still waiting for an answer in time.
  bool get live => status == InviteStatus.accepted || (status == InviteStatus.pending && !expired);
  String get key => '$fromId|$toId';
  String partnerOf(String id) => id == fromId ? toId : fromId;

  Invitation withStatus(InviteStatus s) => Invitation(fromId: fromId, toId: toId, status: s, time: DateTime.now(), note: note);

  @override
  List<Object?> get props => [fromId, toId, status, time, note];
}

abstract class InvitationRepository {
  List<Invitation> seed();
}
