import '../domain/message.dart';

class DummyChatRepository implements ChatRepository {
  @override
  Map<String, List<Message>> seed() {
    final now = DateTime.now();
    Message m(String from, String text, int minutes) => Message(
      senderId: from,
      text: text,
      time: now.subtract(Duration(minutes: minutes)),
    );
    return {
      'me_m|w4': [
        m('w4', 'Hi Zayan, thank you for the thoughtful invitation.', 120),
        m('me_m', 'Thank you for accepting! How was your week?', 95),
        m('w4', 'Busy but lovely. We wrapped up a big campaign today 🎉', 12),
      ],
      'm2|me_f': [
        m('m2', 'Hello Mahira, I am glad we matched.', 300),
        m('me_f', 'Likewise! Your company sounds interesting.', 260),
        m('m2', 'Happy to tell you about it. Are you free this weekend for a call?', 40),
      ],
    };
  }

  @override
  Map<String, int> seedUnread() => {'me_m|w4': 1, 'm2|me_f': 1};

  @override
  String autoReply(int turn) => const [
    'That sounds lovely, tell me more.',
    'I was just thinking the same thing 😊',
    'My family would like that about you.',
    'Let us plan a proper call soon.',
  ][turn % 4];
}
