import 'package:equatable/equatable.dart';

import '../../profiles/domain/profile.dart';

enum InviteStatus { pending, accepted, declined }

/// Sent by one member (`fromId`) and answered by another (`toId`).
class Invitation extends Equatable {
  const Invitation({required this.id, required this.fromId, required this.toId, required this.status, required this.sentAt, this.note = '', this.profile});

  factory Invitation.fromJson(Map<String, dynamic> j) => Invitation(
    id: j['id'] as String,
    fromId: j['from_user_id'] as String,
    toId: j['to_user_id'] as String,
    status: InviteStatus.values.byName(j['status'] as String),
    sentAt: DateTime.parse(j['sent_at'] as String).toLocal(),
    note: j['note'] as String? ?? '',
    profile: j['profile'] == null ? null : Profile.fromJson(j['profile'] as Map<String, dynamic>),
  );

  final String id, fromId, toId, note;
  final InviteStatus status;
  final DateTime sentAt;

  /// The other member, as the server includes it.
  final Profile? profile;

  /// How long the invited member has to answer.
  static const window = Duration(hours: 48);
  static const noteMax = 160;

  DateTime get expiresAt => sentAt.add(window);
  bool get expired => status == InviteStatus.pending && !DateTime.now().isBefore(expiresAt);

  /// Accepted, or still waiting for an answer in time.
  bool get live => status == InviteStatus.accepted || (status == InviteStatus.pending && !expired);

  Map<String, dynamic> toJson() => {
    'id': id,
    'from_user_id': fromId,
    'to_user_id': toId,
    'status': status.name,
    'sent_at': sentAt.toUtc().toIso8601String(),
    'note': note,
    'profile': profile?.toJson(),
  };

  @override
  List<Object?> get props => [id, fromId, toId, status, sentAt, note, profile];
}
