import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:golden_match/core/constants.dart';
import 'package:golden_match/core/storage/stores.dart';
import 'package:golden_match/features/onboarding/presentation/onboarding_cubit.dart';
import 'package:golden_match/features/profiles/data/profile_mapper.dart';
import 'package:golden_match/features/profiles/domain/profile.dart';
import 'package:golden_match/features/profiles/presentation/profile_widgets.dart';

import 'auth_test.dart' show fails;
import 'fakes.dart';
import 'logic_test.dart' show member;

/// The ENUM columns of the backend's models/Profile.js.
const enums = {
  'body_type': ['slim', 'athletic', 'average', 'few_extra_lbs', 'muscular', 'big_and_beautiful'],
  'english_level': ['basic', 'intermediate', 'fluent', 'native'],
  'smoking': ['yes', 'no', 'sometimes', 'socially'],
  'kids': ['have_and_want_more', 'have_and_dont_want_more', 'dont_have_but_want', 'dont_have_and_dont_want'],
  'looking_for': ['friendship', 'dating', 'long_term_relationship', 'marriage'],
  'relationship_status': ['single', 'divorced', 'widowed', 'separated', 'other'],
  'gender': ['male', 'female', 'other'],
  'occupation': [
    'doctor', 'software_engineer', 'architect', 'designer', 'professor', 'entrepreneur', 'lawyer', 'banker', //
    'marketing_professional', 'pilot', 'chef_cook', 'data_analyst',
  ],
};

void main() {
  final full = member.copyWith(birthDate: DateTime(1996, 1, 2), latitude: 24.86, longitude: 67.0, heightCm: 183);

  test('every answer in the app is one the server accepts, and comes back the same', () {
    void check(Profile p) {
      final form = profileToForm(p);
      for (final MapEntry(key: field, value: allowed) in enums.entries) {
        if (form[field]!.isNotEmpty) expect(allowed, contains(form[field]), reason: field);
      }
      final back = profileFromServer(form, userId: p.id, verification: Verification.none, local: p);
      expect(back.copyWith(age: p.age, photos: p.photos, interests: p.interests), p);
    }

    for (final MapEntry(key: name, value: (_, options)) in kTraits.entries) {
      for (final o in options) {
        check(full.copyWith(traits: {name: [o]}));
      }
    }
    for (final g in Gender.values) {
      check(full.copyWith(gender: g));
    }
    for (final v in kLookingFor) {
      check(full.copyWith(lookingFor: [v]));
    }
    for (final v in kProfessions) {
      check(full.copyWith(profession: v));
    }
    for (final v in kMarital) {
      check(full.copyWith(maritalStatus: v));
    }
    check(full.copyWith(traits: {'Languages': ['English', 'Urdu']}));
    expect(kInterests, hasLength(18));
  });

  group('repository', () {
    late FakeServer server;
    late MemoryStore prefs;
    late MemorySecureStore secure;
    setUp(() {
      server = FakeServer();
      prefs = MemoryStore();
      secure = MemorySecureStore();
    });

    test('creates once, then a new device gets the profile from the server', () async {
      final d = fakeDependencies(prefs: prefs, secure: secure, server: server);
      await signUp(d);
      expect(await d.profiles.me(), isNull);
      final saved = await d.profiles.save(full);
      final form = server.forms.single;
      expect(form.path, '/api/profile/create');
      expect(form.files, ['primary_image', 'gallery_images', 'gallery_images']);
      expect(form.fields, containsPair('dob', '1996-01-02'));
      expect(form.fields, containsPair('height', '1.83'));
      expect(jsonDecode(form.fields['preferences']!), {'gender_pref': 'female'});
      expect(form.fields.values, isNot(contains('')));
      expect(saved.id, '42');
      expect(saved.photos, everyElement(startsWith('https://')));

      final other = fakeDependencies(server: server);
      await other.auth.login('a@b.co', 'abcdef');
      expect(await other.profiles.me(), saved);
    });

    test('profile setup sends everything and ends with a profile', () async {
      final d = fakeDependencies(prefs: prefs, secure: secure, server: server);
      await signUp(d);
      expect(await d.profiles.me(), isNull);
      final setup = OnboardingCubit(d, '42')
        ..chooseGender(Gender.lgbtq)
        ..birthday(day: '02', month: '01', year: '1996')
        ..tookSelfie('file:s.jpg');
      setup.change(setup.state.draft!.copyWith(name: ' Omar ', photos: ['a', 'b', 'c'], about: 'A calm person who likes books.', lookingFor: ['Marriage'], city: 'Lahore'));
      for (var i = 1; i < kOnboardingSteps; i++) {
        setup.next();
      }
      expect(setup.state.step, kOnboardingSteps - 1);
      server.failure = TimeoutException('slow');
      expect(await setup.finish(), isNull);
      expect(setup.state.error, isNotNull);
      server.failure = null;
      final saved = await setup.finish();
      expect(saved?.verification, Verification.pending);
      expect(server.profile, containsPair('gender', 'other'));
      expect(server.profile, containsPair('full_name', 'Omar'));
      expect(server.forms.map((f) => f.path), ['/api/profile/create', '/api/profile/verify']);
      await setup.close();
    });

    test('an edit sends only the photos that changed', () async {
      final d = fakeDependencies(prefs: prefs, secure: secure, server: server);
      await signUp(d);
      final saved = await d.profiles.save(full);
      final edited = await d.profiles.save(saved.copyWith(about: 'Something else entirely.', interests: ['Coffee']));
      expect(server.forms.last.path, '/api/profile/update');
      expect(server.forms.last.files, isEmpty);
      expect(server.forms.last.fields, isNot(contains('gender')));
      expect(edited.interests, ['Coffee']);
      expect(edited.photos, saved.photos);
      await d.profiles.save(edited.copyWith(photos: ['file:new.jpg', ...edited.photos.skip(1)]));
      expect(server.forms.last.files, ['primary_image']);
      await d.profiles.save(edited.copyWith(photos: [edited.photos[0], edited.photos[2], edited.photos[1]]));
      expect(server.forms.last.files, containsAll(['gallery_images', 'gallery_images']));
    });

    test('finishing again after a lost answer does not fail', () async {
      final d = fakeDependencies(prefs: prefs, secure: secure, server: server);
      await signUp(d);
      expect(await d.profiles.me(), isNull);
      server.profile = {'id': 7, 'full_name': 'Omar', 'gender': 'male'};
      expect((await d.profiles.save(full)).city, 'Karachi');
      expect(server.forms.map((f) => f.path), ['/api/profile/create', '/api/profile/update']);
    });

    test('keeps working from the last copy while the server is silent', () async {
      final d = fakeDependencies(prefs: prefs, secure: secure, server: server);
      await signUp(d);
      server.failure = TimeoutException('slow');
      await expectLater(d.profiles.me(), fails('unreachable'));
      server.failure = null;
      final saved = await d.profiles.save(full);
      server.failure = TimeoutException('slow');
      expect(await d.profiles.me(), saved);
    });

    test('a selfie is pending, also after signing in again', () async {
      final d = fakeDependencies(prefs: prefs, secure: secure, server: server);
      await signUp(d);
      await d.profiles.save(full);
      expect((await d.profiles.submitSelfie('file:s.jpg')).verification, Verification.pending);
      expect(server.forms.last.files, ['selfie']);
      expect((await d.profiles.me())!.verification, Verification.pending);
    });
  });
}
