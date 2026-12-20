/// Build-time configuration.
///
/// Without `API_BASE_URL` the app runs on the on-device mock repositories.
/// Run with `--dart-define=API_BASE_URL=https://api.example.com/v1` to use the API ones.
class AppConfig {
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');
  static bool get useMocks => apiBaseUrl.isEmpty;

  /// TODO API: mock only. The server sends and checks real one-time codes.
  static const mockOtp = '123456';
}
