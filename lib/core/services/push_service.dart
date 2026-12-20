/// Device token for push messages.
abstract class PushService {
  Future<String?> token();
}

/// TODO API: add Firebase Cloud Messaging (and APNs) and return the real token here.
class PlaceholderPushService implements PushService {
  @override
  Future<String?> token() async => null;
}
