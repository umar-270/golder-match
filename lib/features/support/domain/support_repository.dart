import 'package:equatable/equatable.dart';

class SupportMessage extends Equatable {
  const SupportMessage({required this.id, required this.fromMember, required this.text, required this.sentAt});

  factory SupportMessage.fromJson(Map<String, dynamic> j) => SupportMessage(
    id: j['id'] as String,
    fromMember: j['from_member'] as bool,
    text: j['text'] as String,
    sentAt: DateTime.parse(j['sent_at'] as String).toLocal(),
  );

  final String id, text;
  final bool fromMember;
  final DateTime sentAt;

  Map<String, dynamic> toJson() => {'id': id, 'from_member': fromMember, 'text': text, 'sent_at': sentAt.toUtc().toIso8601String()};

  @override
  List<Object?> get props => [id, fromMember, text, sentAt];
}

abstract class SupportRepository {
  Future<List<SupportMessage>> messages();
  Future<void> send(String text);

  /// One-time code that signs the member in on the website.
  Future<String> webLoginCode();
}
