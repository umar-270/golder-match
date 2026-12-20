import 'user.dart';

enum OtpPurpose { register, resetPassword }

/// `identifier` is a lower-case email or a phone number in digits.
abstract class AuthRepository {
  /// The user of the stored session, or null when signed out.
  Future<User?> restore();

  /// Creates the account and sends a 6-digit code.
  Future<void> register(String identifier, String password);

  /// Confirms a new account and starts its session.
  Future<User> verifyOtp(String identifier, String code);
  Future<void> resendOtp(String identifier, OtpPurpose purpose);

  /// Throws `AppException('unverified')` when the code was never entered.
  Future<User> login(String identifier, String password);
  Future<void> requestPasswordReset(String identifier);
  Future<void> resetPassword(String identifier, String code, String newPassword);
  Future<void> logout();
  Future<void> deleteAccount();
}
