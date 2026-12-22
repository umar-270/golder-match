import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../../core/errors.dart';
import '../../../core/mock/mock_db.dart';
import '../../../core/mock/mock_repositories.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/photo_service.dart';
import '../domain/profile.dart';
import '../domain/profile_repository.dart';
import 'profile_mapper.dart';

/// The member's own profile, and other members, on the server. See docs/API.md, "Profile".
///
/// A copy is kept in [demo], which the demo invitations and chat are built on.
class ApiProfileRepository implements ProfileRepository {
  ApiProfileRepository(this.api, this.demo, {Future<Uint8List> Function(String photo)? readPhoto}) {
    _read = readPhoto ?? (p) => PhotoFiles.isLocal(p) ? File(PhotoFiles.path(p)).readAsBytes() : api.download(p);
  }
  final ApiClient api;
  final MockProfileRepository demo;
  late final Future<Uint8List> Function(String photo) _read;

  /// The profile as the server last sent it.
  Map<String, dynamic>? _server;

  /// True once the server said there is no profile yet.
  bool _missing = false;
  Map<String, int>? _interestIds;

  Future<void> _fetch() async {
    _server = null;
    _missing = false;
    try {
      _server = (await api.get('/api/profile/me'))['profile'] as Map<String, dynamic>;
    } on AppException catch (e) {
      if (e.code != 'http_404') rethrow;
      _missing = true;
    }
  }

  Future<Verification> _verification(Profile? local) async {
    if (_server!['is_verified'] == true) return Verification.verified;
    try {
      final data = (await api.get('/api/profile/verification'))['data'];
      return data['verification_status'] == 'pending' ? Verification.pending : Verification.none;
    } catch (e) {
      debugPrint('Verification status unavailable: $e');
      return local?.verification == Verification.pending ? Verification.pending : Verification.none;
    }
  }

  /// Turns [_server] into a profile and keeps a copy for the demo features.
  Future<Profile> _keep(Profile? local) async => demo.save(
    profileFromServer(_server!, userId: await demo.db.userId(), verification: await _verification(local), local: local),
  );

  @override
  Future<Profile?> me() async {
    final local = await demo.me();
    try {
      await _fetch();
    } on AppException catch (e) {
      // The app stays usable with the last known profile.
      if (local != null && (e.code == AppException.offline.code || e.code == AppException.unreachable.code)) return local;
      rethrow;
    }
    return _missing ? null : _keep(local);
  }

  @override
  Future<Profile> save(Profile profile) async {
    if (_server == null && !_missing) await _fetch();
    if (_server == null) {
      try {
        await _create(profile);
      } on AppException catch (e) {
        // An earlier attempt got through although its answer was lost.
        if (e.code != 'http_409') rethrow;
        await _fetch();
        await _update(profile);
      }
    } else {
      await _update(profile);
    }
    await _fetch();
    if (_server == null) throw const AppException('bad_response', 'Something went wrong. Please try again.');
    return _keep(profile);
  }

  Future<void> _create(Profile p) async {
    final interests = await _interests(p);
    await api.form('POST', '/api/profile/create', {
      for (final e in profileToForm(p).entries)
        if (e.value.isNotEmpty) e.key: e.value,
      if (interests.isNotEmpty) 'interests': jsonEncode(interests),
      'preferences': jsonEncode({
        'gender_pref': switch (p.gender) { Gender.male => 'female', Gender.female => 'male', Gender.lgbtq => 'both' },
      }),
    }, [
      for (final (i, photo) in p.photos.indexed) await _file(i == 0 ? 'primary_image' : 'gallery_images', photo),
    ]);
  }

  Future<void> _update(Profile p) async {
    final gallery = p.photos.skip(1).toList();
    await api.form('PUT', '/api/profile/update', {
      // Gender cannot change after creation.
      ...profileToForm(p)..remove('gender'),
      'interests': jsonEncode(await _interests(p)),
    }, [
      if (p.photos.isNotEmpty && p.photo != primaryPhotoOf(_server!)) await _file('primary_image', p.photo),
      // Uploaded gallery photos replace the whole gallery, so a change sends all of them.
      if (!listEquals(gallery, galleryOf(_server!)))
        for (final photo in gallery) await _file('gallery_images', photo),
    ]);
  }

  /// The server knows interests by number.
  Future<List<int>> _interests(Profile p) async {
    if (p.interests.isEmpty) return const [];
    final ids = _interestIds ??= {
      for (final i in (await api.get('/api/interests'))['data'] as List) i['name'] as String: i['id'] as int,
    };
    return [for (final name in p.interests) ?ids[name]];
  }

  Future<http.MultipartFile> _file(String field, String photo) async {
    final bytes = await _read(photo);
    // The server accepts JPEG, PNG and WebP, and checks the declared type.
    final type = switch (bytes) {
      [0x89, 0x50, ...] => 'png',
      [0x52, 0x49, 0x46, 0x46, ...] => 'webp',
      _ => 'jpeg',
    };
    return http.MultipartFile.fromBytes(field, bytes, filename: 'photo.$type', contentType: MediaType('image', type));
  }

  /// Photos travel with the profile in [save].
  @override
  Future<String> uploadPhoto(String localPhoto) async => localPhoto;

  @override
  Future<Profile> submitSelfie(String localPhoto) async {
    try {
      await api.form('POST', '/api/profile/verify', const {}, [await _file('selfie', localPhoto)]);
    } on AppException catch (e) {
      // Already pending or verified: show that instead.
      if (e.code != 'http_409') rethrow;
      final current = await me();
      if (current == null) rethrow;
      return current;
    }
    return demo.submitSelfie(localPhoto);
  }

  /// The demo members, who still appear in invitations and chat, have ids such as `w4`.
  @override
  Future<Profile> byId(String id) async {
    if (!isServerId(id)) return demo.byId(id);
    return _seen(memberFromServer((await api.get('/api/profile/$id'))['profile'] as Map<String, dynamic>));
  }

  @override
  Future<DiscoverPage> discover({int page = 1}) async {
    const size = 20;
    final data = await api.get('/api/discover/profiles', {'page': '$page', 'limit': '$size'});
    final rows = (data['profiles'] as List).cast<Map<String, dynamic>>();
    final pages = data['pagination'] as Map<String, dynamic>? ?? const {};
    return (
      people: [for (final row in rows) _seen(memberFromServer(row))],
      total: pages['totalRecords'] as int? ?? rows.length,
      hasMore: pages['hasNextPage'] as bool? ?? rows.length == size,
    );
  }

  /// Remembered so the shortlist, which is kept on the phone, can store the member.
  Profile _seen(Profile p) => demo.db.seen[p.id] = p;
}
