import 'dart:convert';

import '../../../core/errors.dart';
import '../../../core/network/api_client.dart';
import '../domain/auth_repository.dart';
import '../domain/user.dart';

/// See docs/API.md, "Auth".
class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this.api, {this.onAccountDeleted});
  final ApiClient api;

  /// Removes what this device keeps about the deleted user.
  final Future<void> Function(String userId)? onAccountDeleted;

  static const _path = '/api/auth';
  static const _userKey = 'session_user';

  @override
  Stream<String> get sessionExpired => api.sessionExpired;

  Future<User> _startSession(dynamic data) async {
    if (data case {'token': final String token, 'user': final Map<String, dynamic> json} when json['id'] != null) {
      final user = User.fromJson(json);
      await api.tokens.write(_userKey, jsonEncode(user.toJson()));
      await api.tokens.write(kUserIdKey, user.id);
      await api.tokens.write(kAccessTokenKey, token);
      return user;
    }
    throw const AppException('bad_response', 'Something went wrong. Please try again.');
  }

  /// The server has no "who am I" call, so the user is kept next to the token.
  @override
  Future<User?> restore() async {
    final token = await api.tokens.read(kAccessTokenKey);
    final user = await api.tokens.read(_userKey);
    if (token == null || user == null || _expired(token)) {
      await logout();
      return null;
    }
    return User.fromJson(jsonDecode(user) as Map<String, dynamic>);
  }

  /// Reads the expiry of a JWT. The server still has the last word.
  static bool _expired(String token) {
    try {
      final payload = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(token.split('.')[1])))) as Map<String, dynamic>;
      final expiry = DateTime.fromMillisecondsSinceEpoch((payload['exp'] as int) * 1000);
      return !expiry.isAfter(DateTime.now());
    } catch (_) {
      return true;
    }
  }

  @override
  Future<void> sendOtp(String email) => api.post('$_path/send-otp', {'email': email});

  @override
  Future<User> register({required String email, required String phone, required String password, required String otp}) async =>
      _startSession(await api.post('$_path/verify-register', {'email': email, 'phone': phone, 'password': password, 'otp': otp}));

  @override
  Future<User> login(String email, String password) async =>
      _startSession(await api.post('$_path/login', {'email': email, 'password': password}));

  @override
  Future<User> googleAuth(String idToken, {String? googleId}) async =>
      _startSession(await api.post('$_path/google-auth', {'idToken': idToken, 'googleId': ?googleId}));

  @override
  Future<void> forgotPassword(String email) => api.post('$_path/forgot-password', {'email': email});

  @override
  Future<void> resetPassword({required String email, required String otp, required String newPassword}) =>
      api.post('$_path/verify-reset-password', {'email': email, 'otp': otp, 'newPassword': newPassword});

  /// The server keeps no sessions, so forgetting the token is enough.
  @override
  Future<void> logout() async {
    await api.tokens.delete(kAccessTokenKey);
    await api.tokens.delete(kUserIdKey);
    await api.tokens.delete(_userKey);
  }

  @override
  Future<void> deleteAccount() async {
    final id = await api.tokens.read(kUserIdKey);
    if (id == null) throw const AppException('unauthorized', 'Please sign in again.');
    await api.delete('$_path/delete-account/$id');
    await onAccountDeleted?.call(id);
    await logout();
  }
}
