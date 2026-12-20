import 'package:equatable/equatable.dart';

enum NoticeType { invite, accepted, viewed, membership, safety }

class AppNotification extends Equatable {
  const AppNotification({required this.id, required this.type, required this.title, required this.body, required this.createdAt, this.read = false});

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
    id: j['id'] as String,
    type: NoticeType.values.byName(j['type'] as String),
    title: j['title'] as String,
    body: j['body'] as String,
    createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
    read: j['is_read'] as bool? ?? false,
  );

  final String id, title, body;
  final NoticeType type;
  final DateTime createdAt;
  final bool read;

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'title': title,
    'body': body,
    'created_at': createdAt.toUtc().toIso8601String(),
    'is_read': read,
  };

  @override
  List<Object?> get props => [id, type, title, body, createdAt, read];
}
