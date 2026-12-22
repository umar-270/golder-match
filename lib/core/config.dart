/// Build-time configuration.
///
/// Sign-in uses the real server. Everything else still runs on the on-device demo data.
/// Another server (staging, local) can be chosen with `--dart-define=API_BASE_URL=https://...`.
class AppConfig {
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'https://riyameet.org');
}
