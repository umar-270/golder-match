import 'app_notification.dart';

abstract class NotificationRepository {
  Future<List<AppNotification>> list();
  Future<void> markAllRead();

  /// Tells the server where to deliver push messages.
  Future<void> registerPushToken(String token, String platform);
}
