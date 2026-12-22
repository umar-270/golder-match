import 'package:flutter_test/flutter_test.dart';
import 'package:golden_match/core/errors.dart';
import 'package:golden_match/core/validation/validators.dart';
import 'package:golden_match/features/profiles/domain/profile.dart';

import 'fakes.dart';

const member = Profile(
  id: '',
  gender: Gender.male,
  name: 'Omar',
  age: 30,
  city: 'Karachi',
  about: 'A calm person who likes books.',
  photos: ['a', 'b', 'c'],
  lookingFor: ['Marriage'],
);

void main() {
  group('validators', () {
    test('email and phone', () {
      expect(Validators.email('a@b.co'), isNull);
      for (final bad in ['', 'a@b', 'a b@c.com', '@c.com']) {
        expect(Validators.email(bad), isNotNull, reason: bad);
      }
      expect(Validators.phone('+92 300 1234567'), isNull);
      expect(Validators.phone('12345'), isNotNull);
      expect(Validators.phone('03001234567'), isNotNull, reason: 'no country code');
    });

    test('password, OTP, name, about and photos', () {
      expect(Validators.password('abcdef'), isNull);
      for (final bad in ['', 'abcde', 'x' * 65]) {
        expect(Validators.password(bad), isNotNull, reason: bad);
      }
      expect(Validators.otp('4821'), isNull);
      expect(Validators.otp('482'), isNotNull);
      expect(Validators.name('Al'), isNull);
      expect(Validators.name('A'), isNotNull);
      expect(Validators.name('R2D2'), isNotNull);
      expect(Validators.about('short'), isNotNull);
      expect(Validators.about('x' * 151), isNotNull);
      expect(Validators.photos(['a', 'b']), isNotNull);
      expect(Validators.photos(['a', 'b', 'c']), isNull);
    });

    test('age is 18 or over, to the day', () {
      final now = DateTime(2026, 6, 15);
      expect(Validators.birthDate(DateTime(2008, 6, 15), now), isNull);
      expect(Validators.birthDate(DateTime(2008, 6, 16), now), isNotNull);
      expect(Validators.parseDate('31', '02', '2000', now), isNull);
    });
  });

  test('profile survives a JSON round trip', () {
    final p = member.copyWith(birthDate: DateTime(1996, 1, 2), latitude: 1.5, telegram: () => 'omar_1');
    expect(Profile.fromJson(p.toJson()), p);
  });

  group('demo data', () {
    test('chat, payment and verification never fake success', () async {
      final d = fakeDependencies();
      await signUp(d);
      await d.profiles.save(member);
      final match = (await d.chat.matches()).single;
      final before = (await d.chat.messages(match.id)).length;
      await d.chat.send(match.id, clientId: 'c1', text: 'Hi');
      expect((await d.chat.messages(match.id)).length, before + 1, reason: 'no canned reply');
      await expectLater(d.membership.checkout('gold', 'Card'), throwsA(isA<AppException>()));
      expect(await d.membership.current(), isNull);
      expect((await d.profiles.submitSelfie('file:s.jpg')).verification, Verification.pending);
    });
  });
}
