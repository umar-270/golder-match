import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/config.dart';
import '../core/mock/mock_db.dart';
import '../core/mock/mock_repositories.dart';
import '../core/network/api_client.dart';
import '../core/services/location_service.dart';
import '../core/services/permission_service.dart';
import '../core/services/photo_service.dart';
import '../core/services/push_service.dart';
import '../core/storage/stores.dart';
import '../features/auth/data/api_auth_repository.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/chat/domain/chat_repository.dart';
import '../features/invitations/domain/invitation_repository.dart';
import '../features/membership/domain/membership_repository.dart';
import '../features/notifications/domain/notification_repository.dart';
import '../features/profiles/data/api_profile_repository.dart';
import '../features/profiles/domain/profile_repository.dart';
import '../features/safety/domain/safety_repository.dart';
import '../features/settings/domain/settings.dart';
import '../features/shortlist/domain/shortlist_repository.dart';
import '../features/support/domain/support_repository.dart';

/// The one place that decides which implementation each contract gets.
class Dependencies {
  Dependencies({
    required this.prefs,
    required this.secure,
    required this.permissions,
    required this.photos,
    required this.location,
    required this.push,
    required this.auth,
    required this.profiles,
    required this.invitations,
    required this.chat,
    required this.membership,
    required this.notifications,
    required this.settings,
    required this.safety,
    required this.shortlist,
    required this.support,
    this.splash = const Duration(milliseconds: 2500),
  });

  /// Real sign-in and own profile; everything else is demo data kept on this device.
  /// TODO API: swap in the Api* repositories feature by feature.
  factory Dependencies.demo({
    required KeyValueStore prefs,
    required SecureStore secure,
    required PermissionService permissions,
    required PhotoService photos,
    required LocationService location,
    required ApiClient api,
    Future<Uint8List> Function(String photo)? readPhoto,
    PushService? push,
    Duration latency = const Duration(milliseconds: 500),
    Duration splash = const Duration(milliseconds: 2500),
  }) {
    final db = MockDb(prefs: prefs, secure: secure, latency: latency);
    return Dependencies(
      prefs: prefs,
      secure: secure,
      permissions: permissions,
      photos: photos,
      location: location,
      push: push ?? PlaceholderPushService(),
      splash: splash,
      auth: ApiAuthRepository(api, onAccountDeleted: db.remove),
      profiles: ApiProfileRepository(api, MockProfileRepository(db), readPhoto: readPhoto),
      invitations: MockInvitationRepository(db),
      chat: MockChatRepository(db),
      membership: MockMembershipRepository(db),
      notifications: MockNotificationRepository(db),
      settings: MockSettingsRepository(db),
      safety: MockSafetyRepository(db),
      shortlist: MockShortlistRepository(db),
      support: MockSupportRepository(db),
    );
  }

  /// What `main` uses.
  static Future<Dependencies> device() async {
    final prefs = PrefsStore(await SharedPreferences.getInstance());
    const secure = KeychainStore();
    await PhotoFiles.init();
    return Dependencies.demo(
      prefs: prefs,
      secure: secure,
      permissions: DevicePermissionService(),
      photos: DevicePhotoService(),
      location: DeviceLocationService(),
      api: ApiClient(AppConfig.apiBaseUrl, secure),
    );
  }

  final KeyValueStore prefs;
  final SecureStore secure;
  final PermissionService permissions;
  final PhotoService photos;
  final LocationService location;
  final PushService push;
  final AuthRepository auth;
  final ProfileRepository profiles;
  final InvitationRepository invitations;
  final ChatRepository chat;
  final MembershipRepository membership;
  final NotificationRepository notifications;
  final SettingsRepository settings;
  final SafetyRepository safety;
  final ShortlistRepository shortlist;
  final SupportRepository support;

  /// Shortest time the splash stays up.
  final Duration splash;
}
