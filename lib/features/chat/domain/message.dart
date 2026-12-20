import 'package:equatable/equatable.dart';

enum MessageType { text, image }

/// `sending` and `failed` exist only on the device; the rest come from the server.
enum MessageStatus { sending, sent, delivered, read, failed }

class Message extends Equatable {
  const Message({
    required this.id,
    required this.matchId,
    required this.senderId,
    required this.sentAt,
    this.text = '',
    this.mediaUrl,
    this.type = MessageType.text,
    this.status = MessageStatus.sent,
  });

  factory Message.fromJson(Map<String, dynamic> j) => Message(
    id: j['id'] as String,
    matchId: j['match_id'] as String,
    senderId: j['sender_id'] as String,
    sentAt: DateTime.parse(j['sent_at'] as String).toLocal(),
    text: j['text'] as String? ?? '',
    mediaUrl: j['media_url'] as String?,
    type: MessageType.values.byName(j['type'] as String? ?? 'text'),
    status: MessageStatus.values.byName(j['status'] as String? ?? 'sent'),
  );

  final String id, matchId, senderId, text;
  final String? mediaUrl;
  final DateTime sentAt;
  final MessageType type;
  final MessageStatus status;

  String get preview => type == MessageType.image ? '📷 Photo' : text;

  Message withStatus(MessageStatus s) =>
      Message(id: id, matchId: matchId, senderId: senderId, sentAt: sentAt, text: text, mediaUrl: mediaUrl, type: type, status: s);

  Map<String, dynamic> toJson() => {
    'id': id,
    'match_id': matchId,
    'sender_id': senderId,
    'sent_at': sentAt.toUtc().toIso8601String(),
    'text': text,
    'media_url': mediaUrl,
    'type': type.name,
    'status': status.name,
  };

  @override
  List<Object?> get props => [id, matchId, senderId, text, mediaUrl, sentAt, type, status];
}
