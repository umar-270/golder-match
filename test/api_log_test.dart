import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';
import 'logic_test.dart' show member;

void main() {
  test('the console shows each call and its result, but no private values', () async {
    final lines = <String>[];
    final original = debugPrint;
    debugPrint = (m, {wrapWidth}) => lines.add(m ?? '');
    addTearDown(() => debugPrint = original);

    final server = FakeServer();
    final d = fakeDependencies(server: server);
    await signUp(d);
    await d.auth.login('a@b.co', 'topsecret');
    await d.profiles.me();
    await d.profiles.save(member.copyWith(birthDate: DateTime(1996, 1, 2)));
    await d.profiles.discover();
    await d.shortlist.list();
    server.failure = TimeoutException('slow');
    await d.profiles.me();

    final all = lines.join('\n');
    expect(all, contains('[API] --> POST /api/auth/login | fields: email, password'));
    expect(all, contains('[API] <-- 200 OK POST /api/auth/login'));
    expect(all, contains('ERROR GET /api/profile/me'));
    expect(all, contains('Profile not found'));
    expect(all, contains('files: primary_image 1 KB, gallery_images 1 KB'));
    expect(all, contains('FAILED GET /api/profile/me'));
    expect(all, contains('[DEMO] Shortlist: list (no API call)'));
    for (final secret in ['topsecret', 'a@b.co', member.name, 'Bearer']) {
      expect(all, isNot(contains(secret)));
    }
  });
}
