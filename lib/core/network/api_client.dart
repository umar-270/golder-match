import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../errors.dart';
import '../storage/stores.dart';
import 'api_log.dart';

const kAccessTokenKey = 'access_token';

/// Id of the signed-in user. The demo data is kept per user under it.
const kUserIdKey = 'session_user_id';

/// JSON over HTTPS with a bearer token. Error body: `{"message", "code"}`, where `code` may be missing.
class ApiClient {
  ApiClient(this.baseUrl, this.tokens, {http.Client? client}) : _http = client ?? http.Client();
  final String baseUrl;
  final SecureStore tokens;
  final http.Client _http;
  final _expired = StreamController<String>.broadcast();

  /// Emits the message to show when the server rejects the stored token.
  Stream<String> get sessionExpired => _expired.stream;

  Future<dynamic> get(String path, [Map<String, String>? query]) => _send('GET', path, query: query);
  Future<dynamic> post(String path, [Object? body]) => _send('POST', path, body: body);
  Future<dynamic> put(String path, [Object? body]) => _send('PUT', path, body: body);
  Future<dynamic> delete(String path) => _send('DELETE', path);

  /// Multipart upload of one file, returning the decoded response.
  Future<dynamic> upload(String path, String filePath) async {
    final request = http.MultipartRequest('POST', _uri(path))..files.add(await http.MultipartFile.fromPath('file', filePath));
    return _run(request);
  }

  /// Multipart form with files. Photos over a slow connection need more time.
  Future<dynamic> form(String method, String path, Map<String, String> fields, List<http.MultipartFile> files) => _run(
    http.MultipartRequest(method, _uri(path))
      ..fields.addAll(fields)
      ..files.addAll(files),
    fields: fields.keys,
    timeout: const Duration(minutes: 3),
  );

  /// A public file from anywhere, so the token is not sent.
  Future<Uint8List> download(String url) async {
    apiLog('--> GET photo');
    try {
      final response = await _http.get(Uri.parse(url)).timeout(const Duration(seconds: 60));
      apiLog('<-- ${response.statusCode} GET photo');
      if (response.statusCode == 200) return response.bodyBytes;
    } on Exception catch (e) {
      // Reported below.
      apiLog('<-- FAILED GET photo | ${e.runtimeType}');
    }
    throw const AppException('download_failed', 'A photo could not be loaded. Please try again.');
  }

  Uri _uri(String path, [Map<String, String>? query]) => Uri.parse('$baseUrl$path').replace(queryParameters: query);

  Future<dynamic> _send(String method, String path, {Object? body, Map<String, String>? query}) {
    final request = http.Request(method, _uri(path, query));
    if (body != null) {
      request.headers['content-type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    return _run(request, fields: body is Map ? body.keys.map((k) => '$k') : const []);
  }

  Future<dynamic> _run(http.BaseRequest request, {Iterable<String> fields = const [], Duration timeout = const Duration(seconds: 20)}) async {
    final token = await tokens.read(kAccessTokenKey);
    if (token != null) request.headers['authorization'] = 'Bearer $token';
    final call = '${request.method} ${request.url.path}';
    final clock = Stopwatch()..start();
    apiLog('--> ${describeRequest(request, fields)}');
    final http.Response response;
    try {
      response = await http.Response.fromStream(await _http.send(request).timeout(timeout));
    } on Exception catch (e) {
      apiLog('<-- FAILED $call | ${clock.elapsedMilliseconds} ms | no answer: ${e.runtimeType}');
      throw _offline.hasMatch('$e') ? AppException.offline : AppException.unreachable;
    }
    dynamic data;
    try {
      data = response.body.isEmpty ? null : jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      data = null;
    }
    final ok = response.statusCode >= 200 && response.statusCode < 300;
    final reason = !ok && data is Map ? ' | ${data['message'] ?? data['error'] ?? ''}' : '';
    apiLog('<-- ${response.statusCode} ${ok ? 'OK' : 'ERROR'} $call | ${clock.elapsedMilliseconds} ms$reason');
    if (ok) return data;
    final body = data is Map ? data : const <String, dynamic>{};
    final error = AppException(
      body['code'] is String ? body['code'] as String : 'http_${response.statusCode}',
      body['message'] is String ? body['message'] as String : 'Something went wrong. Please try again.',
    );
    // Ignored when the member signed out or in again while this call was running.
    if (token != null && _endsSession(response.statusCode, error) && await tokens.read(kAccessTokenKey) == token) {
      _expired.add(error.code == 'ACCOUNT_SUSPENDED' ? error.message : 'Your session has expired. Please sign in again.');
    }
    throw error;
  }

  /// What the system reports when the device itself has no network.
  static final _offline = RegExp('Failed host lookup|Network is unreachable|Network is down|No route to host');

  /// The server answers 401 after a password change, but 403 for an expired token or a suspended account.
  static bool _endsSession(int status, AppException e) =>
      status == 401 || (status == 403 && (e.code == 'ACCOUNT_SUSPENDED' || e.message == 'Invalid or expired token'));
}

/// Decodes a JSON array of objects.
List<T> listOf<T>(dynamic data, T Function(Map<String, dynamic>) fromJson) => [
  for (final item in data as List) fromJson(item as Map<String, dynamic>),
];
