enum NoticeType { invite, accepted, viewed, membership, safety }

class AppNotification {
  const AppNotification({
    required this.type,
    required this.title,
    required this.body,
    required this.time,
    this.forMen = true,
    this.forWomen = true,
    this.read = false,
  });
  final NoticeType type;
  final String title, body;
  final DateTime time;
  final bool forMen, forWomen, read;

  AppNotification asRead() =>
      AppNotification(type: type, title: title, body: body, time: time, forMen: forMen, forWomen: forWomen, read: true);
}

abstract class NotificationRepository {
  List<AppNotification> seed();
}
