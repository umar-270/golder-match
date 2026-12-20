import 'package:equatable/equatable.dart';

import '../../profiles/domain/profile.dart';
import 'message.dart';

class Match extends Equatable {
  const Match({required this.id, required this.profile, required this.matchedAt, this.lastMessage, this.unreadCount = 0, this.contactRequests = const {}});

  factory Match.fromJson(Map<String, dynamic> j) => Match(
    id: j['id'] as String,
    profile: Profile.fromJson(j['profile'] as Map<String, dynamic>),
    matchedAt: DateTime.parse(j['matched_at'] as String).toLocal(),
    lastMessage: j['last_message'] == null ? null : Message.fromJson(j['last_message'] as Map<String, dynamic>),
    unreadCount: j['unread_count'] as int? ?? 0,
    contactRequests: {
      for (final e in (j['contact_requests'] as Map? ?? const {}).entries) e.key as String: e.value as String?,
    },
  );

  final String id;
  final Profile profile;
  final DateTime matchedAt;
  final Message? lastMessage;
  final int unreadCount;

  /// Channel (`whatsapp`, `telegram`) to the shared handle, null while the other member has not agreed.
  final Map<String, String?> contactRequests;

  DateTime get lastActivity => lastMessage?.sentAt ?? matchedAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'profile': profile.toJson(),
    'matched_at': matchedAt.toUtc().toIso8601String(),
    'last_message': lastMessage?.toJson(),
    'unread_count': unreadCount,
    'contact_requests': contactRequests,
  };

  @override
  List<Object?> get props => [id, profile, matchedAt, lastMessage, unreadCount, contactRequests];
}
