import '../domain/app_notification.dart';

class DummyNotificationRepository implements NotificationRepository {
  @override
  List<AppNotification> seed() {
    final now = DateTime.now();
    AppNotification n(NoticeType t, String title, String body, int hours, {bool men = true, bool women = true, bool read = false}) =>
        AppNotification(
          type: t,
          title: title,
          body: body,
          time: now.subtract(Duration(hours: hours)),
          forMen: men,
          forWomen: women,
          read: read,
        );
    return [
      n(NoticeType.invite, 'New invitation', 'Hamza Tariq invited you to connect.', 1, men: false),
      n(NoticeType.accepted, 'Invitation accepted', 'Priya Sharma accepted. Chat is now open.', 2, women: false),
      n(NoticeType.viewed, 'Profile viewed', 'Someone from Dubai viewed your profile.', 6),
      n(NoticeType.membership, 'Membership', 'Quarterly plan: save 25% this week.', 30, women: false),
      n(NoticeType.membership, 'Free for women', 'All your features are unlocked at no cost.', 30, men: false, read: true),
      n(NoticeType.safety, 'Stay safe', 'Never send money to someone you met online.', 52, read: true),
    ];
  }
}
