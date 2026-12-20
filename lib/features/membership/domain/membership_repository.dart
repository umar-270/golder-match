import 'plan.dart';

abstract class MembershipRepository {
  Future<List<Plan>> plans();
  Future<Membership?> current();

  /// Returns the address of the gateway's checkout page.
  /// Throws `AppException('payments_unavailable')` until a gateway is connected.
  Future<Uri> checkout(String planId, String method);
  Future<Membership?> restore();
}
