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
import '../../features/profiles/domain/profile_repository.dart';
import '../../features/safety/domain/safety_repository.dart';
import '../../features/settings/domain/settings.dart';
import '../../features/shortlist/domain/shortlist_repository.dart';
import '../../features/support/domain/support_repository.dart';
import '../errors.dart';
import '../services/photo_service.dart';
import 'api_client.dart';

// TODO API: request and response fields are listed in docs/API.md.

Profile _profile(dynamic data) => Profile.fromJson(data as Map<String, dynamic>);

class ApiProfileRepository implements ProfileRepository {
  ApiProfileRepository(this.api);
  final ApiClient api;

  @override
  Future<Profile?> me() async {
    try {
      return _profile(await api.get('/me/profile'));
    } on AppException catch (e) {
      if (e.code == 'profile_missing' || e.code == 'http_404') return null;
      rethrow;
    }
  }

  @override
  Future<Profile> save(Profile profile) async => _profile(await api.put('/me/profile', profile.toJson()));

  @override
  Future<Profile> byId(String id) async => _profile(await api.get('/profiles/$id'));

  @override
  Future<List<Profile>> discover({ProfileFilter filter = const ProfileFilter(), String query = ''}) async =>
      listOf(await api.get('/discover', {...filter.toQuery(), if (query.trim().isNotEmpty) 'q': query.trim()}), Profile.fromJson);

  @override
  Future<String> uploadPhoto(String localPhoto) async {
    if (!PhotoFiles.isLocal(localPhoto)) return localPhoto;
    final data = await api.upload('/me/photos', PhotoFiles.path(localPhoto));
    return data['url'] as String;
  }

  @override
  Future<Profile> submitSelfie(String localPhoto) async => _profile(await api.upload('/me/verification', PhotoFiles.path(localPhoto)));
}

class ApiInvitationRepository implements InvitationRepository {
  ApiInvitationRepository(this.api);
  final ApiClient api;

  @override
  Future<List<Invitation>> list() async => listOf(await api.get('/invitations'), Invitation.fromJson);

  @override
  Future<void> send(String toUserId, String note) => api.post('/invitations', {'to_user_id': toUserId, 'note': note});

  @override
  Future<void> respond(String id, {required bool accept}) => api.post('/invitations/$id/${accept ? 'accept' : 'decline'}');

  @override
  Future<void> withdraw(String id) => api.delete('/invitations/$id');
}

/// TODO API: live delivery and read receipts need a socket or push; see docs/API.md.
class ApiChatRepository implements ChatRepository {
  ApiChatRepository(this.api);
  final ApiClient api;

  @override
  Future<List<Match>> matches() async => listOf(await api.get('/matches'), Match.fromJson);

  @override
  Future<List<Message>> messages(String matchId) async => listOf(await api.get('/matches/$matchId/messages'), Message.fromJson);

  @override
  Future<Message> send(String matchId, {required String clientId, String text = '', String? localPhoto}) async {
    String? mediaUrl;
    if (localPhoto != null) mediaUrl = (await api.upload('/media', PhotoFiles.path(localPhoto)))['url'] as String;
    final data = await api.post('/matches/$matchId/messages', {
      'client_id': clientId,
      'type': (mediaUrl == null ? MessageType.text : MessageType.image).name,
      'text': text,
      'media_url': mediaUrl,
    });
    return Message.fromJson(data as Map<String, dynamic>);
  }

  @override
  Future<void> markRead(String matchId) => api.post('/matches/$matchId/read');

  @override
  Future<void> requestContact(String matchId, String channel) => api.post('/matches/$matchId/contact-requests', {'channel': channel});
}

class ApiMembershipRepository implements MembershipRepository {
  ApiMembershipRepository(this.api);
  final ApiClient api;

  Membership? _membership(dynamic data) => data == null || data['plan_id'] == null ? null : Membership.fromJson(data as Map<String, dynamic>);

  @override
  Future<List<Plan>> plans() async => listOf(await api.get('/plans'), Plan.fromJson);

  @override
  Future<Membership?> current() async => _membership(await api.get('/me/membership'));

  @override
  Future<Uri> checkout(String planId, String method) async =>
      Uri.parse((await api.post('/checkout', {'plan_id': planId, 'method': method}))['checkout_url'] as String);

  @override
  Future<Membership?> restore() async => _membership(await api.post('/me/membership/restore'));
}

class ApiNotificationRepository implements NotificationRepository {
  ApiNotificationRepository(this.api);
  final ApiClient api;

  @override
  Future<List<AppNotification>> list() async => listOf(await api.get('/notifications'), AppNotification.fromJson);

  @override
  Future<void> markAllRead() => api.post('/notifications/read-all');

  @override
  Future<void> registerPushToken(String token, String platform) => api.post('/me/devices', {'push_token': token, 'platform': platform});
}

class ApiSettingsRepository implements SettingsRepository {
  ApiSettingsRepository(this.api);
  final ApiClient api;

  @override
  Future<Settings> load() async => Settings.fromJson(await api.get('/me/settings') as Map<String, dynamic>);

  @override
  Future<void> save(Settings settings) => api.put('/me/settings', settings.toJson());
}

class ApiSafetyRepository implements SafetyRepository {
  ApiSafetyRepository(this.api);
  final ApiClient api;

  @override
  Future<List<Profile>> blocked() async => listOf(await api.get('/blocks'), Profile.fromJson);

  @override
  Future<void> block(String userId) => api.post('/blocks', {'user_id': userId});

  @override
  Future<void> unblock(String userId) => api.delete('/blocks/$userId');

  @override
  Future<void> report(String? userId, String reason) => api.post('/reports', {'user_id': userId, 'reason': reason});
}

class ApiShortlistRepository implements ShortlistRepository {
  ApiShortlistRepository(this.api);
  final ApiClient api;

  @override
  Future<List<Profile>> list() async => listOf(await api.get('/shortlist'), Profile.fromJson);

  @override
  Future<void> add(String userId) => api.put('/shortlist/$userId');

  @override
  Future<void> remove(String userId) => api.delete('/shortlist/$userId');
}

class ApiSupportRepository implements SupportRepository {
  ApiSupportRepository(this.api);
  final ApiClient api;

  @override
  Future<List<SupportMessage>> messages() async => listOf(await api.get('/support/messages'), SupportMessage.fromJson);

  @override
  Future<void> send(String text) => api.post('/support/messages', {'text': text});

  @override
  Future<String> webLoginCode() async => (await api.post('/auth/web-code'))['code'] as String;
}
