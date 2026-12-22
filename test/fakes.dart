import 'dart:convert';
import 'dart:typed_data';

import 'package:golden_match/app/dependencies.dart';
import 'package:golden_match/core/errors.dart';
import 'package:golden_match/core/network/api_client.dart';
import 'package:golden_match/core/services/location_service.dart';
import 'package:golden_match/core/services/permission_service.dart';
import 'package:golden_match/core/services/photo_service.dart';
import 'package:golden_match/core/storage/stores.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class FakePermissions implements PermissionService {
  PermissionResult result = PermissionResult.granted;
  int settingsOpened = 0;

  @override
  Future<PermissionResult> status(AppPermission permission) async => result;
  @override
  Future<PermissionResult> request(AppPermission permission) async => result;
  @override
  Future<void> openSettings() async => settingsOpened++;
}

class FakePhotos implements PhotoService {
  int taken = 0;

  @override
  Future<String?> pick(PhotoSource source, {bool crop = true, bool frontCamera = false}) async => 'file:${taken++}.jpg';
}

class FakeLocation implements LocationService {
  bool fails = false;

  @override
  Future<LocationFix> current() async {
    if (fails) throw const AppException('location_off', 'Location services are off.');
    return const LocationFix(24.86, 67.0, 'Karachi');
  }
}

String jwt(DateTime expires) =>
    'h.${base64Url.encode(utf8.encode(jsonEncode({'exp': expires.millisecondsSinceEpoch ~/ 1000}))).replaceAll('=', '')}.s';

/// Answers like the backend's auth controller. The emailed code is always [code].
class FakeServer {
  static const code = '4821';
  final requests = <http.Request>[];

  /// The stored profile, and the forms that were sent.
  Map<String, dynamic>? profile;
  final forms = <({String path, Map<String, String> fields, List<String> files})>[];
  bool selfie = false;

  /// Other members, as the discover endpoint sends them.
  List<Map<String, dynamic>> people = [];

  Map<String, dynamic> _discover(Map<String, String> q) {
    final page = int.parse(q['page']!), limit = int.parse(q['limit']!);
    return {
      'success': true,
      'pagination': {'totalRecords': people.length, 'currentPage': page, 'hasNextPage': page * limit < people.length},
      'profiles': people.skip((page - 1) * limit).take(limit).toList(),
    };
  }
  String token = jwt(DateTime.now().add(const Duration(days: 7)));

  /// Thrown instead of answering when set.
  Exception? failure;

  /// Replaces the next answers when set.
  (int, Map<String, dynamic>)? answer;

  Map<String, dynamic> get last => jsonDecode(requests.lastWhere((r) => r.body.isNotEmpty).body) as Map<String, dynamic>;

  Future<http.Response> _handle(http.Request r) async {
    requests.add(r);
    if (failure != null) throw failure!;
    final isForm = (r.headers['content-type'] ?? '').startsWith('multipart/');
    if (isForm) _readForm(r);
    final body = isForm || r.body.isEmpty ? const <String, dynamic>{} : jsonDecode(r.body) as Map<String, dynamic>;
    final user = {'id': 42, 'email': body['email'], 'phone': body['phone']};
    final (status, json) =
        answer ??
        switch (r.url.path) {
          '/api/auth/verify-register' when body['otp'] != code => (400, {'message': 'Invalid or expired OTP'}),
          '/api/auth/verify-register' => (201, {'success': true, 'message': 'ok', 'token': token, 'user': user}),
          '/api/auth/login' || '/api/auth/google-auth' => (200, {'success': true, 'message': 'ok', 'token': token, 'user': user}),
          '/api/auth/send-otp' ||
          '/api/auth/forgot-password' ||
          '/api/auth/verify-reset-password' ||
          '/api/auth/delete-account/42' => (200, {'success': true, 'message': 'ok'}),
          '/api/interests' => (200, {'success': true, 'data': [{'id': 5, 'name': 'Reading'}, {'id': 18, 'name': 'Coffee'}]}),
          '/api/profile/me' when profile == null => (404, {'success': false, 'message': 'Profile not found'}),
          '/api/profile/me' => (200, {'success': true, 'profile': profile}),
          '/api/profile/create' when profile != null => (409, {'success': false, 'message': 'A profile already exists for this account'}),
          '/api/profile/create' || '/api/profile/update' => (201, _store()),
          '/api/profile/verification' => (200, {'success': true, 'data': {'verification_status': selfie ? 'pending' : 'none'}}),
          '/api/profile/verify' => (200, _review()),
          '/api/discover/profiles' => (200, _discover(r.url.queryParameters)),
          final path when people.any((p) => path == '/api/profile/${p['id']}') => (
            200,
            {'success': true, 'profile': people.firstWhere((p) => path == '/api/profile/${p['id']}')},
          ),
          _ => (404, {'success': false, 'message': 'Route not found'}),
        };
    return http.Response(jsonEncode(json), status, headers: {'content-type': 'application/json'});
  }

  void _readForm(http.Request r) {
    final boundary = r.headers['content-type']!.split('boundary=').last.replaceAll('"', '');
    final fields = <String, String>{}, files = <String>[];
    for (final part in latin1.decode(r.bodyBytes).split('--$boundary')) {
      final name = RegExp('name="([^"]+)"').firstMatch(part)?.group(1);
      if (name == null) continue;
      final split = part.indexOf('\r\n\r\n');
      final head = part.substring(0, split).toLowerCase();
      if (!head.contains('filename=')) {
        fields[name] = utf8.decode(latin1.encode(part.substring(split + 4, part.length - 2)));
      } else {
        files.add(head.contains('content-type: image/jpeg') ? name : '$name (wrong type)');
      }
    }
    forms.add((path: r.url.path, fields: fields, files: files));
  }

  int _photo = 0;

  /// Keeps the form the way the database would: decimals as text, empty as null.
  Map<String, dynamic> _store() {
    final (path: _, :fields, :files) = forms.last;
    final gallery = [for (final f in files) if (f == 'gallery_images') {'url': 'https://img.test/${_photo++}', 'public_id': 'x'}];
    profile = {
      'id': 7,
      'is_verified': false,
      ...?profile,
      for (final e in fields.entries) if (e.key != 'interests' && e.key != 'preferences') e.key: e.value.isEmpty ? null : e.value,
      if (files.contains('primary_image')) 'primary_image': 'https://img.test/${_photo++}',
      if (gallery.isNotEmpty) 'gallery_urls': gallery,
      if (fields['interests'] case final ids?) 'Interests': [for (final id in jsonDecode(ids) as List) {'id': id, 'name': id == 5 ? 'Reading' : 'Coffee'}],
    };
    return {'success': true};
  }

  Map<String, dynamic> _review() {
    selfie = true;
    return {'success': true};
  }

  ApiClient client(SecureStore secure) => ApiClient('https://test.invalid', secure, client: MockClient(_handle));
}

Dependencies fakeDependencies({MemoryStore? prefs, MemorySecureStore? secure, FakeServer? server}) {
  final store = secure ?? MemorySecureStore();
  return Dependencies.demo(
    prefs: prefs ?? MemoryStore(),
    secure: store,
    api: (server ?? FakeServer()).client(store),
    readPhoto: (_) async => Uint8List.fromList([0xff, 0xd8, 0xff]),
    permissions: FakePermissions(),
    photos: FakePhotos(),
    location: FakeLocation(),
    latency: Duration.zero,
    splash: Duration.zero,
  );
}

Future<void> signUp(Dependencies d) => d.auth.register(email: 'a@b.co', phone: '+923001234567', password: 'abcdef', otp: FakeServer.code);

/// A discover row the way the database gives it: decimals as text, unset fields null.
Map<String, dynamic> person(int id, {String? name, String city = 'Lahore'}) => {
  'id': id,
  'full_name': name ?? 'Member $id',
  'dob': '1996-01-02',
  'gender': 'female',
  'location': city,
  'height': null,
  'is_verified': id.isEven,
  'primary_image': 'https://img.test/p$id',
  'gallery_urls': [{'url': 'https://img.test/g$id'}],
  'Interests': const [],
  'distance_km': 3.4,
};
