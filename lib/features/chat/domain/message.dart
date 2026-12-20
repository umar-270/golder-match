import 'package:equatable/equatable.dart';

class Message extends Equatable {
  const Message({required this.senderId, required this.text, required this.time});
  final String senderId, text;
  final DateTime time;

  @override
  List<Object?> get props => [senderId, text, time];
}

abstract class ChatRepository {
  /// Threads keyed by `fromId|toId`.
  Map<String, List<Message>> seed();
  Map<String, int> seedUnread();
  String autoReply(int turn);
}
