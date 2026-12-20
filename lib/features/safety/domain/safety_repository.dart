import '../../profiles/domain/profile.dart';

const kReportReasons = ['Fake profile', 'Inappropriate messages', 'Asking for money', 'Harassment', 'Something else'];

abstract class SafetyRepository {
  Future<List<Profile>> blocked();
  Future<void> block(String userId);
  Future<void> unblock(String userId);

  /// `userId` is null for a general problem report.
  Future<void> report(String? userId, String reason);
}
