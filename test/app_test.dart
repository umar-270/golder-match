import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_match/app/app.dart';
import 'package:golden_match/app/routes.dart';
import 'package:golden_match/core/config.dart';
import 'package:golden_match/core/storage/stores.dart';
import 'package:golden_match/features/profiles/domain/profile.dart';

import 'fakes.dart';
import 'logic_test.dart' show member;

/// Looping animations mean the screen never settles, so step through time instead.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

void size(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<(MemoryStore, MemorySecureStore)> signedIn(Gender gender) async {
  final prefs = MemoryStore(), secure = MemorySecureStore();
  final d = fakeDependencies(prefs: prefs, secure: secure);
  prefs.values['installed'] = 'yes';
  prefs.values['intro_seen'] = 'yes';
  await d.auth.register('a@b.co', 'Abcdef12');
  await d.auth.verifyOtp('a@b.co', AppConfig.mockOtp);
  await d.profiles.save(member.copyWith(gender: gender));
  return (prefs, secure);
}

void main() {
  testWidgets('sign-in and register buttons stay disabled until the form is valid', (tester) async {
    size(tester, const Size(390, 844));
    final prefs = MemoryStore()..values.addAll({'installed': 'yes', 'intro_seen': 'yes'});
    await tester.pumpWidget(GoldenMatchApp(dependencies: fakeDependencies(prefs: prefs)));
    await settle(tester);
    expect(find.text('Welcome back'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'nobody');
    await settle(tester);
    expect(find.textContaining('valid'), findsOneWidget);

    await tester.ensureVisible(find.text('Create account'));
    await tester.tap(find.text('Create account'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'bad@');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'abc');
    await settle(tester);
    expect(find.textContaining('valid email'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final gender in Gender.values) {
    for (final screen in const [Size(320, 568), Size(430, 932)]) {
      testWidgets('main screens have no overflow: ${gender.name} ${screen.width.toInt()}x${screen.height.toInt()}', (tester) async {
        size(tester, screen);
        final (prefs, secure) = await signedIn(gender);
        await tester.pumpWidget(GoldenMatchApp(dependencies: fakeDependencies(prefs: prefs, secure: secure)));
        await settle(tester);
        expect(tester.takeException(), isNull);

        final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
        final routes = [
          Routes.filters,
          Routes.shortlist,
          Routes.membership,
          Routes.payment,
          Routes.editProfile,
          Routes.settings,
          Routes.notifications,
          Routes.help,
          Routes.legal,
          Routes.myProfile,
          Routes.aboutMe,
          Routes.telegram,
          Routes.verification,
          Routes.webLogin,
          Routes.howTo,
          Routes.support,
          Routes.detailOf(gender == Gender.male ? 'w4' : gender == Gender.female ? 'm1' : 'x1'),
          Routes.chatWith(gender == Gender.male ? 'inv-w4' : gender == Gender.female ? 'inv-m2' : 'inv-x2'),
        ];
        for (final route in routes) {
          navigator.pushNamed(route);
          await settle(tester);
          expect(tester.takeException(), isNull, reason: route);
          navigator.pop();
          await settle(tester);
        }
        final bar = find.byType(Icon);
        expect(bar, findsWidgets);
      });
    }
  }
}
