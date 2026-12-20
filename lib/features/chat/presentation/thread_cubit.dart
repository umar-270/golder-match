import '../../../core/bloc/load_cubit.dart';
import '../../../core/validation/validators.dart';
import '../domain/chat_repository.dart';
import '../domain/message.dart';

/// One conversation. A message shows at once as sending, then as sent or failed.
class ThreadCubit extends LoadCubit<List<Message>> {
  ThreadCubit(this.repo, this.matchId, this.myId);
  final ChatRepository repo;
  final String matchId, myId;
  final List<Message> _outbox = [];
  int _seq = 0;

  @override
  Future<List<Message>> fetch() async {
    final messages = await repo.messages(matchId);
    await repo.markRead(matchId);
    final known = {for (final m in messages) m.id};
    _outbox.removeWhere((m) => known.contains(m.id));
    return [...messages, ..._outbox];
  }

  Future<void> send({String text = '', String? localPhoto}) async {
    final body = text.trim();
    if (localPhoto == null && Validators.message(body) != null) return;
    final message = Message(
      id: '$myId-${DateTime.now().microsecondsSinceEpoch}-${_seq++}',
      matchId: matchId,
      senderId: myId,
      sentAt: DateTime.now(),
      text: body,
      mediaUrl: localPhoto,
      type: localPhoto == null ? MessageType.text : MessageType.image,
      status: MessageStatus.sending,
    );
    _outbox.add(message);
    _show(message);
    await _deliver(message);
  }

  Future<void> retry(Message message) async {
    if (message.status != MessageStatus.failed) return;
    final again = message.withStatus(MessageStatus.sending);
    _replace(again);
    await _deliver(again);
  }

  Future<void> _deliver(Message m) async {
    try {
      final sent = await repo.send(matchId, clientId: m.id, text: m.text, localPhoto: m.mediaUrl);
      _outbox.removeWhere((o) => o.id == m.id);
      _replace(sent, previousId: m.id);
    } catch (_) {
      _replace(m.withStatus(MessageStatus.failed));
    }
  }

  void _show(Message m) {
    if (isClosed) return;
    emit(Loadable(status: LoadStatus.ready, data: [...?state.data, m]));
  }

  void _replace(Message m, {String? previousId}) {
    final id = previousId ?? m.id;
    final i = _outbox.indexWhere((o) => o.id == id);
    if (i >= 0) _outbox[i] = m;
    if (isClosed) return;
    emit(Loadable(status: LoadStatus.ready, data: [for (final o in state.data ?? const <Message>[]) o.id == id ? m : o]));
  }
}
