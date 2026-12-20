import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../errors.dart';
import '../storage/stores.dart';

const kAccessTokenKey = 'access_token';
const kRefreshTokenKey = 'refresh_token';

/// JSON over HTTPS with a bearer token. Error body: `{"error": {"code", "message"}}`.
///
/// TODO API: refresh the access token on 401 with `POST /auth/refresh`.
class ApiClient {
  ApiClient(this.baseUrl, this.tokens, {http.Client? client}) : _http = client ?? http.Client();
  final String baseUrl;
  final SecureStore tokens;
  final http.Client _http;

  Future<dynamic> get(String path, [Map<String, String>? query]) => _send('GET', path, query: query);
  Future<dynamic> post(String path, [Object? body]) => _send('POST', path, body: body);
  Future<dynamic> put(String path, [Object? body]) => _send('PUT', path, body: body);
  Future<dynamic> delete(String path) => _send('DELETE', path);

  /// Multipart upload of one file, returning the decoded response.
  Future<dynamic> upload(String path, String filePath) async {
    final request = http.MultipartRequest('POST', _uri(path))..files.add(await http.MultipartFile.fromPath('file', filePath));
    return _run(request);
  }

  Uri _uri(String path, [Map<String, String>? query]) => Uri.parse('$baseUrl$path').replace(queryParameters: query);

  Future<dynamic> _send(String method, String path, {Object? body, Map<String, String>? query}) {
    final request = http.Request(method, _uri(path, query));
    if (body != null) {
      request.headers['content-type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    return _run(request);
  }

  Future<dynamic> _run(http.BaseRequest request) async {
    final token = await tokens.read(kAccessTokenKey);
    if (token != null) request.headers['authorization'] = 'Bearer $token';
    final http.Response response;
    try {
      response = await http.Response.fromStream(await _http.send(request).timeout(const Duration(seconds: 20)));
    } on Exception {
      throw AppException.offline;
    }
    dynamic data;
    try {
      data = response.body.isEmpty ? null : jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      data = null;
    }
    if (response.statusCode >= 200 && response.statusCode < 300) return data;
    final error = data is Map ? data['error'] : null;
    throw AppException(
      error is Map ? '${error['code']}' : 'http_${response.statusCode}',
      error is Map ? '${error['message']}' : 'Something went wrong. Please try again.',
    );
  }
}

/// Decodes a JSON array of objects.
List<T> listOf<T>(dynamic data, T Function(Map<String, dynamic>) fromJson) => [
  for (final item in data as List) fromJson(item as Map<String, dynamic>),
];
