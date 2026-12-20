import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/message.dart';

sealed class ChatEvent {}

class ThreadOpened extends ChatEvent {
  ThreadOpened(this.key);
  final String key;
}

class ThreadClosed extends ChatEvent {}

class MessageSent extends ChatEvent {
  MessageSent({required this.key, required this.meId, required this.partnerId, required this.text});
  final String key, meId, partnerId, text;
}

class ChatState extends Equatable {
  const ChatState({this.threads = const {}, this.unread = const {}, this.typing = const {}, this.open});
  final Map<String, List<Message>> threads;
  final Map<String, int> unread;
  final Set<String> typing;
  final String? open;

  List<Message> messages(String key) => threads[key] ?? const [];

  ChatState copyWith({Map<String, List<Message>>? threads, Map<String, int>? unread, Set<String>? typing, String? Function()? open}) =>
      ChatState(
        threads: threads ?? this.threads,
        unread: unread ?? this.unread,
        typing: typing ?? this.typing,
        open: open == null ? this.open : open(),
      );

  @override
  List<Object?> get props => [threads, unread, typing, open];
}

class ChatBloc extends Bloc<ChatEvent, ChatState> {
  ChatBloc(ChatRepository repo, {this.replyDelay = const Duration(milliseconds: 1800)})
    : super(ChatState(threads: repo.seed(), unread: repo.seedUnread())) {
    on<ThreadOpened>((e, emit) => emit(state.copyWith(open: () => e.key, unread: {...state.unread}..remove(e.key))));
    on<ThreadClosed>((e, emit) => emit(state.copyWith(open: () => null)));
    on<MessageSent>((e, emit) async {
      _append(emit, e.key, Message(senderId: e.meId, text: e.text, time: DateTime.now()));
      emit(state.copyWith(typing: {...state.typing, e.key}));
      final turn = state.messages(e.key).length;
      await Future<void>.delayed(replyDelay);
      _append(emit, e.key, Message(senderId: e.partnerId, text: repo.autoReply(turn), time: DateTime.now()));
      emit(
        state.copyWith(
          typing: {...state.typing}..remove(e.key),
          unread: state.open == e.key ? state.unread : {...state.unread, e.key: (state.unread[e.key] ?? 0) + 1},
        ),
      );
    });
  }

  final Duration replyDelay;

  void _append(Emitter<ChatState> emit, String key, Message m) => emit(
    state.copyWith(
      threads: {
        ...state.threads,
        key: [...state.messages(key), m],
      },
    ),
  );
}
