import '../../features/chat/domain/message.dart';
import '../../features/invitations/domain/invitation.dart';
import '../../features/notifications/domain/app_notification.dart';
import '../../features/profiles/domain/profile.dart';
import 'mock_db.dart';
import 'mock_profiles.dart';

/// TODO API: a new mock account starts with a little sample activity so that
/// invitations and chat can be exercised without a server.
void seedNewMember(MockDb db, Map<String, dynamic> data, String userId, Gender gender) {
  final now = DateTime.now();
  Profile person(String id) => kPlaceholderProfiles.firstWhere((p) => p.id == id);

  Map<String, dynamic> invite(String other, {required bool incoming, InviteStatus status = InviteStatus.pending, int hours = 2, String note = ''}) => Invitation(
    id: 'inv-$other',
    fromId: incoming ? other : userId,
    toId: incoming ? userId : other,
    status: status,
    sentAt: now.subtract(Duration(hours: hours)),
    note: note,
    profile: person(other),
  ).toJson();

  final (matchWith, invites) = switch (gender) {
    Gender.male => ('w4', [invite('w4', incoming: false, status: InviteStatus.accepted, hours: 26)]),
    Gender.female => (
      'm2',
      [
        invite('m1', incoming: true, hours: 1, note: 'Your profile felt genuine. I would love to talk.'),
        invite('m3', incoming: true, hours: 5, note: 'A fellow design lover, hello!'),
        invite('m2', incoming: true, status: InviteStatus.accepted, hours: 48),
      ],
    ),
    Gender.lgbtq => (
      'x2',
      [invite('x1', incoming: true, hours: 4, note: 'Your profile made me smile.'), invite('x2', incoming: false, status: InviteStatus.accepted, hours: 30)],
    ),
  };

  data['invitations'] = invites;
  data['messages'] = {
    'inv-$matchWith': [
      Message(
        id: 'seed-1',
        matchId: 'inv-$matchWith',
        senderId: matchWith,
        sentAt: now.subtract(const Duration(minutes: 40)),
        text: 'Hello, I am glad we matched.',
        status: MessageStatus.read,
      ).toJson(),
    ],
  };
  data['unread'] = {'inv-$matchWith': 1};
  data['notifications'] = [
    AppNotification(
      id: db.newId('ntf'),
      type: NoticeType.safety,
      title: 'Stay safe',
      body: 'Never send money to someone you met online.',
      createdAt: now,
    ).toJson(),
  ];
}
