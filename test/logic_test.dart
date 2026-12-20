import 'package:flutter_test/flutter_test.dart';
import 'package:golden_match/core/config.dart';
import 'package:golden_match/core/errors.dart';
import 'package:golden_match/core/storage/stores.dart';
import 'package:golden_match/core/validation/validators.dart';
import 'package:golden_match/features/auth/domain/auth_repository.dart';
import 'package:golden_match/features/profiles/domain/profile.dart';

import 'fakes.dart';

Matcher fails(String code) => throwsA(isA<AppException>().having((e) => e.code, 'code', code));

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
    test('email, phone and identifier', () {
      expect(Validators.email('a@b.co'), isNull);
      for (final bad in ['', 'a@b', 'a b@c.com', '@c.com']) {
        expect(Validators.email(bad), isNotNull, reason: bad);
      }
      expect(Validators.phone('+92 300 1234567'), isNull);
      expect(Validators.phone('12345'), isNotNull);
    });

    test('password, OTP, name, about and photos', () {
      expect(Validators.password('Abcdef12'), isNull);
      for (final bad in ['Abc12', 'abcdefg1', 'ABCDEFG1', 'Abcdefgh']) {
        expect(Validators.password(bad), isNotNull, reason: bad);
      }
      expect(Validators.otp('123456'), isNull);
      expect(Validators.otp('12345'), isNotNull);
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

  group('mock backend', () {
    test('register needs the code, then the session persists and logout clears it', () async {
      final prefs = MemoryStore(), secure = MemorySecureStore();
      final auth = fakeDependencies(prefs: prefs, secure: secure).auth;
      await auth.register('a@b.co', 'Abcdef12');
      await expectLater(auth.login('a@b.co', 'Abcdef12'), fails('unverified'));
      await expectLater(auth.verifyOtp('a@b.co', '000000'), fails('invalid_otp'));
      await auth.verifyOtp('a@b.co', AppConfig.mockOtp);
      expect(secure.values.values.join(), isNot(contains('Abcdef12')));

      final restarted = fakeDependencies(prefs: prefs, secure: secure).auth;
      expect((await restarted.restore())?.identifier, 'a@b.co');
      await restarted.logout();
      expect(await restarted.restore(), isNull);
      await expectLater(restarted.login('a@b.co', 'Wrong123'), fails('invalid_credentials'));
      await restarted.login('a@b.co', 'Abcdef12');
    });

    test('password reset replaces the old password', () async {
      final auth = fakeDependencies().auth;
      await auth.register('a@b.co', 'Abcdef12');
      await auth.verifyOtp('a@b.co', AppConfig.mockOtp);
      await auth.resendOtp('a@b.co', OtpPurpose.resetPassword);
      await auth.resetPassword('a@b.co', AppConfig.mockOtp, 'Zyxwvu98');
      await auth.logout();
      await expectLater(auth.login('a@b.co', 'Abcdef12'), fails('invalid_credentials'));
      await auth.login('a@b.co', 'Zyxwvu98');
    });

    test('chat, payment and verification never fake success', () async {
      final d = fakeDependencies();
      await d.auth.register('a@b.co', 'Abcdef12');
      await d.auth.verifyOtp('a@b.co', AppConfig.mockOtp);
      await d.profiles.save(member);
      final match = (await d.chat.matches()).single;
      final before = (await d.chat.messages(match.id)).length;
      await d.chat.send(match.id, clientId: 'c1', text: 'Hi');
      expect((await d.chat.messages(match.id)).length, before + 1, reason: 'no canned reply');
      await expectLater(d.membership.checkout('gold', 'Card'), throwsA(isA<AppException>()));
      expect(await d.membership.current(), isNull);
      expect((await d.profiles.submitSelfie('file:s.jpg')).verification, Verification.pending);
    });

    test('deleting the account removes it', () async {
      final d = fakeDependencies();
      await d.auth.register('a@b.co', 'Abcdef12');
      await d.auth.verifyOtp('a@b.co', AppConfig.mockOtp);
      await d.auth.deleteAccount();
      await expectLater(d.auth.login('a@b.co', 'Abcdef12'), fails('invalid_credentials'));
    });
  });
}
