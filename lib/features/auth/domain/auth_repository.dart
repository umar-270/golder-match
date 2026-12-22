import 'user.dart';

/// Emails are lower-case; phone numbers are `+`, country code and digits.
abstract class AuthRepository {
  /// Emits the message to show when the server no longer accepts the session.
  Stream<String> get sessionExpired;

  /// The user of the stored session, or null when signed out or expired.
  Future<User?> restore();

  /// Emails a 4-digit sign-up code. Also used to send another one.
  /// The answer is the same when the email already has an account, but then no code is sent.
  Future<void> sendOtp(String email);

  /// Creates the account and starts its session.
  Future<User> register({required String email, required String phone, required String password, required String otp});
  Future<User> login(String email, String password);

  /// Signs in, or signs up, with an ID token from Google.
  Future<User> googleAuth(String idToken, {String? googleId});

  /// Emails a 4-digit reset code. Also used to send another one.
  Future<void> forgotPassword(String email);
  Future<void> resetPassword({required String email, required String otp, required String newPassword});
  Future<void> logout();
  Future<void> deleteAccount();
}
