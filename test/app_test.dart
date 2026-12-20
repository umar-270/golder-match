import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_match/app/app.dart';
import 'package:golden_match/app/routes.dart';
import 'package:golden_match/core/widgets/widgets.dart';
import 'package:golden_match/features/account/presentation/bloc/settings_bloc.dart';
import 'package:golden_match/features/auth/presentation/bloc/session_bloc.dart';
import 'package:golden_match/features/chat/presentation/chat_bloc.dart';
import 'package:golden_match/features/discover/presentation/bloc/discover_bloc.dart';
import 'package:golden_match/features/invitations/domain/invitation.dart';
import 'package:golden_match/features/invitations/presentation/invitation_bloc.dart';
import 'package:golden_match/features/profiles/data/dummy_profile_repository.dart';
import 'package:golden_match/features/profiles/domain/profile.dart';
import 'package:golden_match/features/shortlist/presentation/shortlist_bloc.dart';

/// Lets timers, futures and finite animations run; the app has looping ones, so no pumpAndSettle.
Future<void> settle(WidgetTester t, [int ms = 1600]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<BuildContext> start(WidgetTester t, Size size, {String route = Routes.shell, Gender gender = Gender.male}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(GoldenMatchApp(initialRoute: route));
  final context = t.element(find.byType(Scaffold).first);
  context.read<SessionBloc>().add(GenderSwitched(gender));
  await settle(t);
  return context;
}

void expectClean(WidgetTester t, String where) => expect(t.takeException(), isNull, reason: where);

Future<void> scrollThrough(WidgetTester t, String where) async {
  final list = find.byType(Scrollable).hitTestable();
  for (var i = 0; i < 8 && list.evaluate().isNotEmpty; i++) {
    await t.drag(list.first, const Offset(0, -350), warnIfMissed: false);
    await settle(t, 400);
    expectClean(t, '$where scrolled');
  }
}

class _FailingRepository extends DummyProfileRepository {
  @override
  Future<List<Profile>> fetchAll() => Future.error(Exception('offline'));
}

/// Scrolls to the last match of [text] if needed, then taps it.
Future<void> tapText(WidgetTester t, String text) async {
  var finder = find.text(text);
  if (finder.evaluate().isEmpty) {
    await t.scrollUntilVisible(finder, 250, scrollable: find.byType(Scrollable).hitTestable().last);
  }
  await t.ensureVisible(finder.last);
  await settle(t, 400);
  await t.tap(finder.last);
  await settle(t);
}

Future<void> tapTab(WidgetTester t, String tab) async {
  await t.tap(find.byKey(ValueKey('tab-$tab')));
  await settle(t);
}

Future<void> enterBirthday(WidgetTester t, String d, String m, String y) async {
  for (final (hint, value) in [('DD', d), ('MM', m), ('YYYY', y)]) {
    await t.enterText(find.widgetWithText(TextField, hint), value);
    await t.pump();
  }
}

/// Walks through all eight steps as a man and lands on the app.
Future<void> signUp(WidgetTester t, Size size) async {
  await start(t, size, route: Routes.onboarding);
  Future<void> next(String step) async {
    expectClean(t, step);
    await tapText(t, 'Next');
  }

  await tapText(t, 'I am LGBTQ+');
  await tapText(t, 'I am a Man');
  await next('gender');
  await t.enterText(find.byType(TextFormField).first, 'Hamza');
  await enterBirthday(t, '05', '03', '1996');
  await next('name');

  await tapText(t, 'Allow Camera');
  await t.tap(find.text('Allow'));
  await settle(t);
  await tapText(t, 'Start');
  await settle(t, 9000);
  expectClean(t, 'scan');
  await tapText(t, 'Continue');
  await next('face');

  for (var i = 0; i < 3; i++) {
    final slot = find.bySemanticsLabel('Add photo').first;
    await t.ensureVisible(slot);
    await settle(t, 400);
    await t.tap(slot);
    await settle(t);
    await tapText(t, 'Use Camera');
    if (i == 0) {
      await tapText(t, 'Take photo');
    } else {
      // The camera stand-in always takes the same picture, so use the gallery afterwards.
      await t.tap(find.text('Cancel'));
      await settle(t);
      await t.ensureVisible(slot);
      await t.tap(slot);
      await settle(t);
      await tapText(t, 'Upload from Gallery');
      await t.tap(find.descendant(of: find.byType(Dialog), matching: find.byType(NetImage)).first);
      await settle(t);
    }
  }
  await next('photos');
  expect(find.text('Status: Not connected'), findsOneWidget);
  await next('telegram');
  await t.enterText(find.byType(TextFormField).first, 'Curious, kind and always up for chai.');
  await settle(t, 300);
  await next('about');
  await scrollThrough(t, 'tell more');
  await tapText(t, 'Marriage');
  expect(find.text('Almost there!'), findsOneWidget);
  await next('tell more');
  await tapText(t, 'Finish');
  await t.tap(find.text('Allow while using app'));
  await settle(t);
  expect(find.text('Hello, Hamza'), findsOneWidget);
  await tapTab(t, 'Invitations');
  expect(find.text("You haven't invited\nanyone yet"), findsOneWidget);
  await scrollThrough(t, 'empty invitations');
  await tapText(t, 'Invite Now');
  expectClean(t, 'signed up');
}

void main() {
  const sizes = [Size(320, 568), Size(430, 932)];
  const routes = <String, Object?>{
    Routes.onboarding: null,
    Routes.login: null,
    Routes.legal: null,
    Routes.privacy: null,
    Routes.filters: null,
    Routes.shortlist: null,
    Routes.membership: null,
    Routes.editProfile: null,
    Routes.settings: null,
    Routes.notifications: null,
    Routes.help: null,
    Routes.myProfile: null,
    Routes.aboutMe: null,
    Routes.telegram: null,
    Routes.verification: null,
    Routes.webLogin: null,
    Routes.howTo: null,
    Routes.support: null,
  };

  for (final size in sizes) {
    for (final gender in Gender.values) {
      final label = '${size.width.toInt()}w ${gender.name}';
      final partner = switch (gender) { Gender.male => 'w4', Gender.female => 'm2', Gender.lgbtq => 'x2' };
      final shown = switch (gender) { Gender.male => 'w1', Gender.female => 'm1', Gender.lgbtq => 'x1' };

      testWidgets('every screen lays out: $label', (t) async {
        final context = await start(t, size, gender: gender);
        final nav = Navigator.of(context);
        final all = <String, Object?>{...routes, Routes.detail: DetailArgs(shown), Routes.chat: partner};
        for (final entry in all.entries) {
          nav.pushNamed(entry.key, arguments: entry.value);
          await settle(t);
          expectClean(t, entry.key);
          await scrollThrough(t, entry.key);
          nav.popUntil((r) => r.isFirst);
          await settle(t, 600);
        }
      });

      testWidgets('all four tabs and sections lay out: $label', (t) async {
        await start(t, size, gender: gender);
        for (final tab in ['Discover', 'Invitations', 'About Me', 'Profile']) {
          await tapTab(t, tab);
          expectClean(t, tab);
          await scrollThrough(t, tab);
        }
        await tapTab(t, 'Invitations');
        for (final section in ['Sent', 'Received', 'Accepted']) {
          await t.tap(find.widgetWithText(Tab, section));
          await settle(t);
          expectClean(t, section);
        }
        await t.tap(find.byTooltip('Chats'));
        await settle(t);
        expectClean(t, 'chats');
      });
    }

    testWidgets('all eight sign-up steps: ${size.width.toInt()}w', (t) async {
      await signUp(t, size);
    });
  }

  testWidgets('splash leads to sign-up, and login validates', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(const GoldenMatchApp());
    await settle(t, 3500);
    expect(find.text('Where Privacy\nMeets Connection'), findsOneWidget);
    await settle(t, 3500);
    expect(find.text('100% Verified Members'), findsOneWidget);
    await settle(t, 4500);
    expect(find.text('Hey there!'), findsOneWidget);
    await t.tap(find.byTooltip('Back'));
    await settle(t);
    await t.tap(find.text('Sign in'));
    await settle(t);
    expect(find.text('Enter your email or phone number'), findsOneWidget);
    await t.enterText(find.byType(TextFormField).first, 'zayan@example.com');
    await t.enterText(find.byType(TextFormField).last, 'demo-pass');
    await t.tap(find.text('Sign in'));
    await settle(t, 3000);
    expect(find.text('Hello, Zayan'), findsOneWidget);
    expectClean(t, 'login');
  });

  testWidgets('send, accept, then chat replies', (t) async {
    final context = await start(t, const Size(390, 844));
    await t.tap(find.text('Send invitation').first);
    await settle(t);
    await t.tap(find.widgetWithText(AppButton, 'Send invitation').last);
    await settle(t);
    expect(context.read<InvitationBloc>().state.between('me_m', 'w1')?.status, InviteStatus.pending);
    await t.tap(find.text('Continue'));
    await settle(t);

    // The woman accepts a waiting invitation.
    context.read<SessionBloc>().add(GenderSwitched(Gender.female));
    await tapTab(t, 'Invitations');
    await t.tap(find.text('Accept').first);
    await settle(t);
    expect(context.read<InvitationBloc>().state.between('m1', 'me_f')?.status, InviteStatus.accepted);
    await t.tap(find.text('Lovely'));
    await settle(t);

    Navigator.of(context).pushNamed(Routes.chat, arguments: 'm1');
    await settle(t);
    await t.enterText(find.byType(TextField).last, 'Hello there');
    await t.tap(find.bySemanticsLabel('Send'));
    await settle(t, 2600);
    expect(find.text('Hello there'), findsOneWidget);
    expect(context.read<ChatBloc>().state.messages('m1|me_f').map((m) => m.senderId), ['me_f', 'm1']);
    expectClean(t, 'flow');
  });

  testWidgets('search, filters, shortlist and block change the list', (t) async {
    final context = await start(t, const Size(390, 844));
    final discover = context.read<DiscoverBloc>();
    List<Profile> visible() => discover.state.visible(Gender.male, context.read<SettingsBloc>().state.blocked);
    expect(visible().length, 14);

    await t.enterText(find.byType(TextField).first, 'zara');
    await settle(t);
    expect(visible().map((p) => p.id), ['w2']);

    discover
      ..add(QueryChanged(''))
      ..add(FilterApplied(const ProfileFilter(city: 'Dubai', verifiedOnly: true)));
    await settle(t);
    expect(visible(), isNotEmpty);
    expect(visible().every((p) => p.city == 'Dubai' && p.verified), isTrue);

    discover.add(FilterApplied(const ProfileFilter()));
    context.read<SettingsBloc>().add(ProfileBlocked('w1'));
    await settle(t);
    expect(visible().any((p) => p.id == 'w1'), isFalse);
    expectClean(t, 'filtering');
  });

  testWidgets('a woman only sees men with a live invitation', (t) async {
    final context = await start(t, const Size(390, 844), gender: Gender.female);
    final invitations = context.read<InvitationBloc>();
    final me = context.read<SessionBloc>().state.me;
    expect(invitations.state.scopeFor(me), {'m1', 'm2', 'm3', 'm6'});
    expect(find.text('4 profiles open to you'), findsOneWidget);

    final expired = invitations.state.between('m5', 'me_f')!;
    expect(expired.expired, isTrue);
    invitations.add(InvitationResponded(expired, accept: true));
    await settle(t);
    expect(invitations.state.between('m5', 'me_f')!.status, InviteStatus.pending);
    expectClean(t, 'expiry');
  });

  testWidgets('under-18 and unfinished steps cannot continue', (t) async {
    await start(t, const Size(390, 844), route: Routes.onboarding);
    bool nextEnabled() => t.widget<AppButton>(find.widgetWithText(AppButton, 'Next')).onTap != null;
    expect(nextEnabled(), isFalse);
    await tapText(t, 'I am a Woman');
    await tapText(t, 'Next');
    await t.enterText(find.byType(TextFormField).first, 'Sana');
    await enterBirthday(t, '01', '01', '${DateTime.now().year - 10}');
    expect(find.text('You must be at least 18 years old'), findsOneWidget);
    expect(nextEnabled(), isFalse);
    await enterBirthday(t, '31', '02', '1998');
    expect(find.text('Enter a real date'), findsOneWidget);
    expect(nextEnabled(), isFalse);
  });

  testWidgets('a pasted birthday fills all three boxes', (t) async {
    await start(t, const Size(390, 844), route: Routes.onboarding);
    await tapText(t, 'I am a Man');
    await tapText(t, 'Next');
    await t.enterText(find.byType(TextFormField).first, 'Ali');
    await t.enterText(find.widgetWithText(TextField, 'DD'), '05031996');
    await settle(t, 500);
    for (final part in ['05', '03', '1996']) {
      expect(find.text(part), findsOneWidget);
    }
    expect(t.widget<AppButton>(find.widgetWithText(AppButton, 'Next')).onTap, isNotNull);
  });

  testWidgets('blocked people leave invitations, matches and chats', (t) async {
    final context = await start(t, const Size(390, 844));
    context.read<SettingsBloc>().add(ProfileBlocked('w4'));
    await tapTab(t, 'Invitations');
    await t.tap(find.widgetWithText(Tab, 'Accepted'));
    await settle(t);
    expect(find.text('No matches yet'), findsOneWidget);
    await t.tap(find.byTooltip('Chats'));
    await settle(t);
    expect(find.text('No conversations yet'), findsOneWidget);
    await tapText(t, 'Discover Profiles');
    expect(find.text('Hello, Zayan'), findsOneWidget);
    expectClean(t, 'blocked');
  });

  testWidgets('contact unlocks, and delete profile restarts sign-up', (t) async {
    await start(t, const Size(390, 844));
    await tapTab(t, 'Invitations');
    await t.tap(find.widgetWithText(Tab, 'Accepted'));
    await settle(t);
    await tapText(t, 'WhatsApp');
    await t.tap(find.text('Send request'));
    await settle(t, 2600);
    expect(find.textContaining('WhatsApp unlocked'), findsOneWidget);

    await tapTab(t, 'Profile');
    await tapText(t, 'Delete My Profile');
    await t.tap(find.text('Delete'));
    await settle(t);
    expect(find.text('Hey there!'), findsOneWidget);
    expectClean(t, 'delete');
  });

  testWidgets('every settings row opens something', (t) async {
    await start(t, const Size(390, 844));
    await tapTab(t, 'Profile');
    for (final (row, title) in const [
      ('My Profile', 'Preview as invited'),
      ('Edit Profile', 'Save changes'),
      ('About me', 'Tell us more about yourself'),
      ('Shortlist', 'Shortlist'),
      ('Help & Safety', 'Safety tips'),
      ('Search Settings', 'Reset'),
      ('Get Premium', 'Become a member'),
      ('Telegram', 'Status: Not connected'),
      ('ID verification', 'Everyone is verified'),
      ('Preferences', 'Blocked users'),
      ('Login to web', 'Copy code'),
      ('How To Use', 'Safety tips and FAQ'),
      ('Privacy Policy', 'What we hold'),
      ('Terms and Conditions', 'Eligibility'),
      ('Chat With Us', 'Write a message'),
    ]) {
      await tapText(t, row);
      expect(find.text(title, skipOffstage: false), findsWidgets, reason: row);
      Navigator.of(t.element(find.byType(Scaffold).last)).popUntil((r) => r.isFirst);
      await settle(t);
      expectClean(t, row);
      // "About me" switches tab instead of opening a page.
      if (row == 'About me') await tapTab(t, 'Profile');
    }
    await tapText(t, 'Reset Location');
    await t.tap(find.text('Reset'));
    await settle(t);
    await t.tap(find.text('Allow while using app'));
    await settle(t);
    expect(find.textContaining('Location updated'), findsOneWidget);
    await settle(t, 3000);
    await tapText(t, 'Log Out');
    await t.tap(find.text('Log out'));
    await settle(t);
    expect(find.text('Welcome back'), findsOneWidget);
    expectClean(t, 'settings');
  });

  for (final size in sizes) {
    testWidgets('About Me saves, reloads and keeps the rest: ${size.width.toInt()}w', (t) async {
      final context = await start(t, size);
      final session = context.read<SessionBloc>();
      final before = session.state.me;
      context.read<DiscoverBloc>().add(FilterApplied(const ProfileFilter(minAge: 24, city: 'Karachi')));
      await tapTab(t, 'About Me');

      const picks = ['Slim', 'Elegant', 'French', 'Good', 'Asian', 'Never', '3+', 'Hookup', 'Marriage', r'$200k+'];
      for (final pick in picks) {
        await tapText(t, pick);
      }
      await t.ensureVisible(find.byType(Slider));
      await settle(t, 400);
      await t.drag(find.byType(Slider), const Offset(-40, 0));
      await settle(t);
      expect(session.state.me, before, reason: 'nothing is saved before Save');
      await tapText(t, 'Save');
      expect(find.text('Your profile has been updated.'), findsOneWidget);
      await tapText(t, 'Done');
      expectClean(t, 'saved');

      final me = session.state.me;
      expect(me.traits, {
        'Languages': ['English', 'Urdu', 'French'],
        'Body type': ['Slim'],
        'Appearance': ['Elegant'],
        'English level': ['Good'],
        'Race / ethnicity': ['Asian'],
        'Smoking': ['Never'],
        'Kids': ['3+'],
        'Net worth': [r'$200k+'],
      });
      expect(me.lookingFor, ['Marriage'], reason: 'only one goal at a time');
      expect(me.height, isNot(before.height));
      expect(me.copyWith(height: before.height, traits: before.traits, lookingFor: before.lookingFor), before);
      expect(context.read<DiscoverBloc>().state.filter, const ProfileFilter(minAge: 24, city: 'Karachi'));

      // Leaving and coming back shows the saved answers.
      await tapTab(t, 'Discover');
      await tapTab(t, 'About Me');
      expect(find.text(me.height), findsOneWidget);

      final nav = Navigator.of(context);
      nav.pushNamed(Routes.editProfile);
      await settle(t);
      await t.scrollUntilVisible(find.text('Edit About Me'), 250, scrollable: find.byType(Scrollable).hitTestable().last);
      expect(find.text('Kids: 3+'), findsOneWidget);
      nav.pop();
      await settle(t);
      nav.pushNamed(Routes.detail, arguments: const DetailArgs('me_m', '', true));
      await settle(t);
      await t.scrollUntilVisible(find.text('Kids: 3+'), 250, scrollable: find.byType(Scrollable).hitTestable().first);
      expectClean(t, 'detail');
    });
  }

  testWidgets('shortlist only shows the people a member is matched with', (t) async {
    final context = await start(t, const Size(390, 844), gender: Gender.lgbtq);
    context.read<ShortlistBloc>().add(ShortlistToggled('x2'));
    Navigator.of(context).pushNamed(Routes.shortlist);
    await settle(t);
    expect(find.textContaining('Alex'), findsOneWidget);
    for (final other in ['Hira', 'Alina', 'Rohan']) {
      expect(find.textContaining(other), findsNothing, reason: other);
    }
    expectClean(t, 'shortlist');
  });

  testWidgets('a failed load offers retry', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(GoldenMatchApp(initialRoute: Routes.shell, profiles: _FailingRepository()));
    await settle(t);
    expect(find.text('Try again'), findsOneWidget);
    expectClean(t, 'error state');
  });

  test('dummy data covers both genders and all cities', () async {
    final all = await DummyProfileRepository(latency: Duration.zero).fetchAll();
    expect(all.where((p) => p.gender == Gender.female).length, greaterThanOrEqualTo(12));
    expect(all.where((p) => p.gender == Gender.male).length, greaterThanOrEqualTo(6));
    expect(all.map((p) => p.photo).toSet().length, all.length);
    expect(all.map((p) => p.city).toSet().length, 6);
  });
}
