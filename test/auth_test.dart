import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_match/app/app.dart';
import 'package:golden_match/core/errors.dart';
import 'package:golden_match/core/network/api_client.dart';
import 'package:golden_match/core/storage/stores.dart';
import 'package:golden_match/features/auth/presentation/pages/auth_pages.dart';
import 'package:golden_match/features/onboarding/presentation/onboarding_page.dart';
import 'package:http/http.dart' as http;

import 'app_test.dart' show settle, size;
import 'fakes.dart';
import 'logic_test.dart' show member;

Matcher fails(String code, [String? message]) =>
    throwsA(isA<AppException>().having((e) => e.code, 'code', code).having((e) => e.message, 'message', message ?? anything));

void main() {
  late FakeServer server;
  late MemoryStore prefs;
  late MemorySecureStore secure;
  setUp(() {
    server = FakeServer();
    prefs = MemoryStore()..values.addAll({'installed': 'yes', 'intro_seen': 'yes'});
    secure = MemorySecureStore();
  });

  group('repository', () {
    test('sends the paths and fields the backend expects', () async {
      final auth = fakeDependencies(secure: secure, server: server).auth;
      void sent(String path, Map<String, dynamic> body) {
        expect(server.requests.last.method, 'POST');
        expect(server.requests.last.url.path, '/api/auth/$path');
        expect(server.last, body);
      }

      await auth.sendOtp('a@b.co');
      sent('send-otp', {'email': 'a@b.co'});
      await auth.register(email: 'a@b.co', phone: '+923001234567', password: 'abcdef', otp: '4821');
      sent('verify-register', {'email': 'a@b.co', 'phone': '+923001234567', 'password': 'abcdef', 'otp': '4821'});
      await auth.login('a@b.co', 'abcdef');
      sent('login', {'email': 'a@b.co', 'password': 'abcdef'});
      await auth.googleAuth('google-token');
      sent('google-auth', {'idToken': 'google-token'});
      await auth.forgotPassword('a@b.co');
      sent('forgot-password', {'email': 'a@b.co'});
      await auth.resetPassword(email: 'a@b.co', otp: '4821', newPassword: 'ghijkl');
      sent('verify-reset-password', {'email': 'a@b.co', 'otp': '4821', 'newPassword': 'ghijkl'});
    });

    test('the session survives a restart, logout clears it', () async {
      final user = await fakeDependencies(secure: secure, server: server).auth.login('a@b.co', 'abcdef');
      expect(user.id, '42');
      expect(secure.values[kAccessTokenKey], server.token);
      expect(secure.values.values.join(), isNot(contains('abcdef')));

      final restarted = fakeDependencies(secure: secure, server: server).auth;
      expect(await restarted.restore(), user);
      await restarted.logout();
      expect(secure.values, isEmpty);
      expect(await restarted.restore(), isNull);
    });

    test('an expired token is not restored', () async {
      server.token = jwt(DateTime.now().subtract(const Duration(minutes: 1)));
      final auth = fakeDependencies(secure: secure, server: server).auth;
      await auth.login('a@b.co', 'abcdef');
      expect(await auth.restore(), isNull);
      expect(secure.values, isEmpty);
    });

    test('shows the message of the backend, with or without a code', () async {
      final auth = fakeDependencies(server: server).auth;
      server.answer = (400, {'message': 'Invalid email or password'});
      await expectLater(auth.login('a@b.co', 'nope'), fails('http_400', 'Invalid email or password'));
      server.answer = (429, {'success': false, 'message': 'Please wait before requesting another code.', 'code': 'RATE_LIMITED'});
      await expectLater(auth.sendOtp('a@b.co'), fails('RATE_LIMITED', 'Please wait before requesting another code.'));
    });

    test('tells a missing network from a silent server', () async {
      final auth = fakeDependencies(server: server).auth;
      server.failure = http.ClientException("SocketException: Failed host lookup: 'test.invalid'");
      await expectLater(auth.sendOtp('a@b.co'), fails('offline'));
      server.failure = http.ClientException('SocketException: Operation timed out, errno = 60');
      await expectLater(auth.sendOtp('a@b.co'), fails('unreachable'));
      server.failure = TimeoutException('slow');
      await expectLater(auth.sendOtp('a@b.co'), fails('unreachable'));
    });

    test('deleting sends the token and removes local data', () async {
      final d = fakeDependencies(prefs: prefs, secure: secure, server: server);
      await signUp(d);
      await d.profiles.save(member);
      await d.auth.deleteAccount();
      expect(server.requests.last.method, 'DELETE');
      expect(server.requests.last.url.path, '/api/auth/delete-account/42');
      expect(server.requests.last.headers['authorization'], 'Bearer ${server.token}');
      expect(secure.values, isEmpty);
      expect(prefs.values['mock_db'], '{}');
    });

    test('only a rejected session signs out', () async {
      final d = fakeDependencies(secure: secure, server: server);
      final messages = <String>[];
      d.auth.sessionExpired.listen(messages.add);
      server.answer = (401, {'message': 'x', 'code': 'INVALID_GOOGLE_TOKEN'});
      await expectLater(d.auth.googleAuth('bad'), fails('INVALID_GOOGLE_TOKEN'));
      server.answer = null;
      await signUp(d);
      for (final (status, body) in [
        (403, {'message': 'You can only delete your own account', 'code': 'NOT_ACCOUNT_OWNER'}),
        (500, {'message': 'x'}),
      ]) {
        server.answer = (status, body);
        await expectLater(d.auth.deleteAccount(), throwsA(isA<AppException>()));
      }
      await pumpEventQueue();
      expect(messages, isEmpty);
      for (final (status, body) in [
        (401, {'message': 'Session expired, please log in again'}),
        (403, {'message': 'Invalid or expired token'}),
        (403, {'message': 'Suspended.', 'code': 'ACCOUNT_SUSPENDED'}),
      ]) {
        server.answer = (status, body);
        await expectLater(d.auth.deleteAccount(), throwsA(isA<AppException>()));
      }
      await pumpEventQueue();
      expect(messages, hasLength(3));
      expect(messages.last, 'Suspended.');
    });
  });

  group('screens', () {
    Finder field(String label) => find.widgetWithText(TextFormField, label);
    Future<void> press(WidgetTester tester, String text) async {
      final button = find.text(text).last;
      await tester.ensureVisible(button);
      await tester.tap(button);
      await settle(tester);
    }

    testWidgets('register, wrong code, right code, then profile setup', (tester) async {
      size(tester, const Size(320, 568));
      await tester.pumpWidget(
        GoldenMatchApp(
          dependencies: fakeDependencies(prefs: prefs, secure: secure, server: server),
        ),
      );
      await settle(tester);
      await press(tester, 'Create account');
      await tester.enterText(field('Email'), 'A@b.co');
      await tester.enterText(field('Password'), 'abcdef');
      await tester.enterText(field('Confirm password'), 'abcdef');
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));
      await settle(tester);
      await press(tester, 'Create account');
      expect(server.requests, isEmpty, reason: 'the phone number is required too');
      await tester.enterText(field('Phone with country code'), '+92 300 1234567');
      await settle(tester);
      await press(tester, 'Create account');
      expect(server.last, {'email': 'a@b.co'});
      expect(find.byType(OtpPage), findsOneWidget);
      expect(find.textContaining('Resend code in'), findsOneWidget);

      await tester.enterText(field('4-digit code'), '1111');
      await settle(tester);
      await press(tester, 'Verify');
      expect(find.text('Invalid or expired OTP'), findsOneWidget);
      await tester.enterText(field('4-digit code'), FakeServer.code);
      await settle(tester);
      await press(tester, 'Verify');
      expect(server.last['phone'], '+923001234567');
      expect(find.byType(OnboardingPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a failed resend can be tried again at once', (tester) async {
      size(tester, const Size(390, 844));
      await tester.pumpWidget(GoldenMatchApp(dependencies: fakeDependencies(prefs: prefs, secure: secure, server: server)));
      await settle(tester);
      await press(tester, 'Forgot password?');
      await tester.enterText(field('Email'), 'a@b.co');
      await settle(tester);
      await press(tester, 'Send code');
      for (var i = 0; i < 61; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      server.failure = TimeoutException('slow');
      await press(tester, 'Resend code');
      expect(find.text('Resend code'), findsOneWidget);
      expect(find.text(AppException.unreachable.message), findsOneWidget);
      server.failure = null;
      await press(tester, 'Resend code');
      expect(find.textContaining('Resend code in'), findsOneWidget);
      expect(server.requests, hasLength(3));
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('forgotten password goes back to sign in', (tester) async {
      size(tester, const Size(390, 844));
      await tester.pumpWidget(
        GoldenMatchApp(
          dependencies: fakeDependencies(prefs: prefs, secure: secure, server: server),
        ),
      );
      await settle(tester);
      await press(tester, 'Forgot password?');
      await tester.enterText(field('Email'), 'a@b.co');
      await settle(tester);
      await press(tester, 'Send code');
      await tester.enterText(field('4-digit code'), '4821');
      await tester.enterText(field('New password'), 'ghijkl');
      await tester.enterText(field('Confirm password'), 'ghijkl');
      await settle(tester);
      await press(tester, 'Change password');
      expect(server.last, {'email': 'a@b.co', 'otp': '4821', 'newPassword': 'ghijkl'});
      expect(find.text('Welcome back'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      expect(tester.takeException(), isNull);
    });

    testWidgets('a rejected session returns to sign in and says why', (tester) async {
      size(tester, const Size(390, 844));
      final d = fakeDependencies(prefs: prefs, secure: secure, server: server);
      await signUp(d);
      await d.profiles.save(member);
      await tester.pumpWidget(GoldenMatchApp(dependencies: d));
      await settle(tester);
      expect(find.byType(LoginPage), findsNothing);
      server.answer = (401, {'message': 'Session expired, please log in again'});
      await expectLater(d.auth.deleteAccount(), throwsA(isA<AppException>()));
      await settle(tester);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('Your session has expired. Please sign in again.'), findsOneWidget);
      expect(secure.values, isEmpty);
    });
  });
}
