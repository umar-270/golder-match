import '../../features/chat/domain/chat_repository.dart';
import '../../features/chat/domain/match.dart';
import '../../features/chat/domain/message.dart';
import '../../features/invitations/domain/invitation.dart';
import '../../features/invitations/domain/invitation_repository.dart';
import '../../features/membership/domain/membership_repository.dart';
import '../../features/membership/domain/plan.dart';
import '../../features/notifications/domain/app_notification.dart';
import '../../features/notifications/domain/notification_repository.dart';
import '../../features/profiles/domain/profile.dart';
import '../../features/safety/domain/safety_repository.dart';
import '../../features/settings/domain/settings.dart';
import '../../features/shortlist/domain/shortlist_repository.dart';
import '../../features/support/domain/support_repository.dart';
import '../constants.dart';
import '../errors.dart';
import 'mock_db.dart';
import 'mock_profiles.dart';
import 'mock_seed.dart';

// TODO API: replaced by the Api* repositories once the server exists.

Profile _profile(String id) => kPlaceholderProfiles.firstWhere(
  (p) => p.id == id,
  orElse: () => throw const AppException('not_found', 'This profile is no longer available.'),
);

/// These features do not reach the server yet, so they must not claim success for a real member.
void _demoOnly(String id, String feature) {
  if (isServerId(id)) throw AppException('not_connected', '$feature is not available for this member yet.');
}

Set<String> _blocked(Map<String, dynamic> data) => {for (final id in data['blocked'] as List? ?? const []) id as String};

List<Invitation> _invitations(Map<String, dynamic> data) {
  final blocked = _blocked(data);
  return [
    for (final r in rows(data, 'invitations').map(Invitation.fromJson))
      if (!blocked.contains(r.profile?.id)) r,
  ];
}

class MockProfileRepository {
  MockProfileRepository(this.db);
  final MockDb db;

  Profile? _mine(Map<String, dynamic> data) => data['profile'] == null ? null : Profile.fromJson(data['profile'] as Map<String, dynamic>);

  Future<Profile?> me() async => _mine(await db.mine());

  Future<Profile> save(Profile profile) async {
    await db.wait();
    final userId = await db.userId();
    final saved = Profile.fromJson({...profile.toJson(), 'id': userId});
    await db.update((data) {
      if (data['profile'] == null) seedNewMember(db, data, userId, saved.gender);
      data['profile'] = saved.toJson();
    });
    return saved;
  }

  Future<Profile> byId(String id) async {
    await db.log('Profile: byId').wait();
    final mine = _mine(await db.mine());
    return mine?.id == id ? mine! : _profile(id);
  }

  Future<Profile> submitSelfie(String localPhoto) async {
    await db.wait();
    final mine = _mine(await db.mine());
    if (mine == null) throw const AppException('not_found', 'Finish your profile first.');
    // Only the server can mark a member verified.
    final pending = mine.copyWith(verification: Verification.pending);
    await db.update((data) => data['profile'] = pending.toJson());
    return pending;
  }
}

class MockInvitationRepository implements InvitationRepository {
  MockInvitationRepository(this.db);
  final MockDb db;

  @override
  Future<List<Invitation>> list() async {
    await db.log('Invitation: list').wait();
    return _invitations(await db.mine())..sort((a, b) => b.sentAt.compareTo(a.sentAt));
  }

  @override
  Future<void> send(String toUserId, String note) async {
    await db.log('Invitation: send').wait();
    _demoOnly(toUserId, 'Sending invitations');
    final userId = await db.userId();
    final data = await db.mine();
    final all = _invitations(data);
    if (all.any((i) => i.profile?.id == toUserId)) throw const AppException('already_invited', 'You are already connected.');
    final gender = (data['profile'] as Map<String, dynamic>)['gender'];
    if (gender == Gender.male.name && data['membership'] == null && all.where((i) => i.fromId == userId).length >= kFreeInvitations) {
      throw const AppException('invite_limit', 'You have used your free invitations.');
    }
    final invitation = Invitation(
      id: db.newId('inv'),
      fromId: userId,
      toId: toUserId,
      status: InviteStatus.pending,
      sentAt: DateTime.now(),
      note: note,
      profile: _profile(toUserId),
    );
    await db.update((d) => d['invitations'] = [invitation.toJson(), ...rows(d, 'invitations')]);
  }

  @override
  Future<void> respond(String id, {required bool accept}) async {
    await db.log('Invitation: respond').wait();
    final invitation = _invitations(await db.mine()).where((i) => i.id == id).firstOrNull;
    if (invitation == null || invitation.expired) throw const AppException('expired', 'This invitation has expired.');
    await db.update((d) {
      for (final r in rows(d, 'invitations')) {
        if (r['id'] == id) r['status'] = (accept ? InviteStatus.accepted : InviteStatus.declined).name;
      }
    });
  }

  @override
  Future<void> withdraw(String id) async {
    await db.log('Invitation: withdraw').wait();
    await db.update((d) => d['invitations'] = [...rows(d, 'invitations').where((r) => r['id'] != id)]);
  }
}

class MockChatRepository implements ChatRepository {
  MockChatRepository(this.db);
  final MockDb db;

  List<Message> _thread(Map<String, dynamic> data, String matchId) => [
    for (final r in (data['messages'] as Map?)?[matchId] as List? ?? const []) Message.fromJson(r as Map<String, dynamic>),
  ];

  @override
  Future<List<Match>> matches() async {
    await db.log('Chat: matches').wait();
    final data = await db.mine();
    final contacts = data['contacts'] as Map? ?? const {};
    return [
      for (final i in _invitations(data))
        if (i.status == InviteStatus.accepted)
          Match(
            id: i.id,
            profile: i.profile!,
            matchedAt: i.sentAt,
            lastMessage: _thread(data, i.id).lastOrNull,
            unreadCount: (data['unread'] as Map?)?[i.id] as int? ?? 0,
            contactRequests: {for (final c in contacts[i.id] as List? ?? const []) c as String: null},
          ),
    ]..sort((a, b) => b.lastActivity.compareTo(a.lastActivity));
  }

  @override
  Future<List<Message>> messages(String matchId) async {
    await db.log('Chat: messages').wait();
    return _thread(await db.mine(), matchId);
  }

  @override
  Future<Message> send(String matchId, {required String clientId, String text = '', String? localPhoto}) async {
    await db.log('Chat: send').wait();
    final message = Message(
      id: clientId,
      matchId: matchId,
      senderId: await db.userId(),
      sentAt: DateTime.now(),
      text: text,
      mediaUrl: localPhoto,
      type: localPhoto == null ? MessageType.text : MessageType.image,
    );
    await db.update((d) {
      final all = d['messages'] as Map<String, dynamic>? ?? <String, dynamic>{};
      final thread = [...all[matchId] as List? ?? const []];
      if (!thread.any((m) => (m as Map)['id'] == clientId)) thread.add(message.toJson());
      all[matchId] = thread;
      d['messages'] = all;
    });
    return message;
  }

  @override
  Future<void> markRead(String matchId) => db.log('Chat: markRead').update((d) => (d['unread'] as Map<String, dynamic>?)?.remove(matchId));

  @override
  Future<void> requestContact(String matchId, String channel) async {
    await db.log('Chat: requestContact').wait();
    await db.update((d) {
      final contacts = d['contacts'] as Map<String, dynamic>? ?? <String, dynamic>{};
      contacts[matchId] = {...contacts[matchId] as List? ?? const [], channel}.toList();
      d['contacts'] = contacts;
    });
  }
}

class MockMembershipRepository implements MembershipRepository {
  MockMembershipRepository(this.db);
  final MockDb db;

  @override
  Future<List<Plan>> plans() async {
    await db.log('Membership: plans').wait();
    return const [
      Plan(id: 'monthly', title: 'Monthly', priceCents: 1999, currency: 'USD', intervalMonths: 1, benefits: ['Unlimited invitations', 'Chat after acceptance', 'See who viewed you']),
      Plan(
        id: 'quarterly',
        title: 'Quarterly',
        priceCents: 4499,
        currency: 'USD',
        intervalMonths: 3,
        popular: true,
        benefits: ['Unlimited invitations', 'Chat after acceptance', 'See who viewed you', 'Priority in her inbox', 'Advanced filters'],
      ),
      Plan(
        id: 'yearly',
        title: 'Yearly',
        priceCents: 11999,
        currency: 'USD',
        intervalMonths: 12,
        benefits: ['Everything in Quarterly', 'Profile spotlight every week', 'Dedicated matchmaker support', 'Verified priority review'],
      ),
    ];
  }

  @override
  Future<Membership?> current() async {
    final m = (await db.log('Membership: current').mine())['membership'];
    return m == null ? null : Membership.fromJson(m as Map<String, dynamic>);
  }

  @override
  Future<Uri> checkout(String planId, String method) async {
    await db.log('Membership: checkout').wait();
    throw const AppException('payments_unavailable', 'Payments are not open yet. You have not been charged.');
  }

  @override
  Future<Membership?> restore() async {
    await db.log('Membership: restore').wait();
    return current();
  }
}

class MockNotificationRepository implements NotificationRepository {
  MockNotificationRepository(this.db);
  final MockDb db;

  @override
  Future<List<AppNotification>> list() async {
    await db.log('Notification: list').wait();
    return [...rows(await db.mine(), 'notifications').map(AppNotification.fromJson)]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> markAllRead() => db.log('Notification: markAllRead').update((d) {
    for (final r in rows(d, 'notifications')) {
      r['is_read'] = true;
    }
  });

  @override
  Future<void> registerPushToken(String token, String platform) => db.log('Notification: registerPushToken').wait();
}

class MockSettingsRepository implements SettingsRepository {
  MockSettingsRepository(this.db);
  final MockDb db;

  @override
  Future<Settings> load() async => Settings.fromJson((await db.log('Settings: load').mine())['settings'] as Map<String, dynamic>? ?? const {});

  @override
  Future<void> save(Settings settings) => db.log('Settings: save').update((d) => d['settings'] = settings.toJson());
}

class MockSafetyRepository implements SafetyRepository {
  MockSafetyRepository(this.db);
  final MockDb db;

  @override
  Future<List<Profile>> blocked() async {
    await db.log('Safety: blocked').wait();
    return [for (final id in _blocked(await db.mine())) _profile(id)];
  }

  @override
  Future<void> block(String userId) async {
    _demoOnly(userId, 'Blocking');
    await db.log('Safety: block').update((d) => d['blocked'] = {..._blocked(d), userId}.toList());
  }

  @override
  Future<void> unblock(String userId) => db.log('Safety: unblock').update((d) => d['blocked'] = (_blocked(d)..remove(userId)).toList());

  @override
  Future<void> report(String? userId, String reason) async {
    await db.log('Safety: report').wait();
    if (userId != null) _demoOnly(userId, 'Reporting');
    await db.update((d) => d['reports'] = [...rows(d, 'reports'), {'user_id': userId, 'reason': reason}]);
  }
}

class MockShortlistRepository implements ShortlistRepository {
  MockShortlistRepository(this.db);
  final MockDb db;

  List<String> _ids(Map<String, dynamic> d) => [for (final id in d['shortlist'] as List? ?? const []) id as String];

  @override
  Future<List<Profile>> list() async {
    await db.log('Shortlist: list').wait();
    final data = await db.mine();
    final blocked = _blocked(data);
    final people = data['people'] as Map? ?? const {};
    return [
      for (final id in _ids(data))
        if (people[id] case final Map<String, dynamic> saved) Profile.fromJson(saved) else if (!blocked.contains(id)) _profile(id),
    ];
  }

  @override
  Future<void> add(String userId) => db.log('Shortlist: add').update((d) {
    d['shortlist'] = {..._ids(d), userId}.toList();
    // A real member is stored as last seen.
    if (db.seen[userId] case final p?) d['people'] = {...d['people'] as Map? ?? const {}, userId: p.toJson()};
  });

  @override
  Future<void> remove(String userId) => db.log('Shortlist: remove').update((d) {
    d['shortlist'] = [..._ids(d).where((id) => id != userId)];
    (d['people'] as Map?)?.remove(userId);
  });
}

class MockSupportRepository implements SupportRepository {
  MockSupportRepository(this.db);
  final MockDb db;

  @override
  Future<List<SupportMessage>> messages() async {
    await db.log('Support: messages').wait();
    return [...rows(await db.mine(), 'support').map(SupportMessage.fromJson)];
  }

  @override
  Future<void> send(String text) async {
    await db.log('Support: send').wait();
    final message = SupportMessage(id: db.newId('sup'), fromMember: true, text: text, sentAt: DateTime.now());
    await db.update((d) => d['support'] = [...rows(d, 'support'), message.toJson()]);
  }

  @override
  Future<String> webLoginCode() async {
    await db.log('Support: webLoginCode').wait();
    throw const AppException('unavailable', 'Web sign-in is not open yet.');
  }
}
