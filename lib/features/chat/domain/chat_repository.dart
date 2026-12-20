import 'match.dart';
import 'message.dart';

abstract class ChatRepository {
  Future<List<Match>> matches();

  /// Oldest first.
  Future<List<Message>> messages(String matchId);

  /// `clientId` lets the server ignore a repeated send.
  Future<Message> send(String matchId, {required String clientId, String text = '', String? localPhoto});
  Future<void> markRead(String matchId);
  Future<void> requestContact(String matchId, String channel);
}
