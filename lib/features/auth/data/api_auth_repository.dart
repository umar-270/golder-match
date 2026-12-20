import '../../../core/errors.dart';
import '../../../core/network/api_client.dart';
import '../domain/auth_repository.dart';
import '../domain/user.dart';

/// TODO API: see docs/API.md, "Auth".
class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this.api);
  final ApiClient api;

  Future<User> _startSession(dynamic data) async {
    await api.tokens.write(kAccessTokenKey, data['access_token'] as String);
    await api.tokens.write(kRefreshTokenKey, data['refresh_token'] as String);
    return User.fromJson(data['user'] as Map<String, dynamic>);
  }

  Future<void> _clear() async {
    await api.tokens.delete(kAccessTokenKey);
    await api.tokens.delete(kRefreshTokenKey);
  }

  @override
  Future<User?> restore() async {
    if (await api.tokens.read(kAccessTokenKey) == null) return null;
    try {
      return User.fromJson(await api.get('/auth/me') as Map<String, dynamic>);
    } on AppException catch (e) {
      if (e.code != 'http_401' && e.code != 'unauthorized') rethrow;
      await _clear();
      return null;
    }
  }

  @override
  Future<void> register(String identifier, String password) => api.post('/auth/register', {'identifier': identifier, 'password': password});

  @override
  Future<User> verifyOtp(String identifier, String code) async =>
      _startSession(await api.post('/auth/otp/verify', {'identifier': identifier, 'code': code}));

  @override
  Future<void> resendOtp(String identifier, OtpPurpose purpose) =>
      api.post('/auth/otp/resend', {'identifier': identifier, 'purpose': purpose == OtpPurpose.register ? 'register' : 'reset_password'});

  @override
  Future<User> login(String identifier, String password) async =>
      _startSession(await api.post('/auth/login', {'identifier': identifier, 'password': password}));

  @override
  Future<void> requestPasswordReset(String identifier) => api.post('/auth/password/forgot', {'identifier': identifier});

  @override
  Future<void> resetPassword(String identifier, String code, String newPassword) =>
      api.post('/auth/password/reset', {'identifier': identifier, 'code': code, 'new_password': newPassword});

  @override
  Future<void> logout() async {
    try {
      await api.post('/auth/logout', {'refresh_token': await api.tokens.read(kRefreshTokenKey)});
    } on AppException {
      // The local session ends even when the server cannot be reached.
    }
    await _clear();
  }

  @override
  Future<void> deleteAccount() async {
    await api.delete('/me');
    await _clear();
  }
}
