/// An error with a message that can be shown to the member.
class AppException implements Exception {
  const AppException(this.code, this.message);
  final String code, message;

  static const offline = AppException('offline', 'No connection. Check your internet and try again.');

  @override
  String toString() => 'AppException($code): $message';
}

String errorText(Object error) => error is AppException ? error.message : 'Something went wrong. Please try again.';
