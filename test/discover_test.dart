import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:golden_match/app/app.dart';
import 'package:golden_match/features/discover/presentation/discover_cubit.dart';
import 'package:golden_match/features/invitations/presentation/invitations_cubit.dart';
import 'package:golden_match/features/profiles/domain/profile.dart';

import 'app_test.dart' show settle, signedIn, size;
import 'auth_test.dart' show fails;
import 'fakes.dart';

void main() {
  int pages(FakeServer s) => s.requests.where((r) => r.url.path == '/api/discover/profiles').length;

  group('feed', () {
    late FakeServer server;
    late DiscoverCubit cubit;
    setUp(() async {
      final (prefs, secure, s) = await signedIn(Gender.male);
      server = s..people = [for (var i = 1; i <= 45; i++) person(i, name: i == 44 ? 'Zara Khan' : null)];
      cubit = DiscoverCubit(fakeDependencies(prefs: prefs, secure: secure, server: s).profiles);
      addTearDown(cubit.close);
    });

    test('loads page by page, sharing one request, until the end', () async {
      await cubit.load();
      expect(cubit.state.data!.people, hasLength(20));
      expect(cubit.state.data!.total, 45);
      await Future.wait([cubit.loadMore(), cubit.loadMore()]);
      expect(cubit.state.data!.people, hasLength(40));
      expect(pages(server), 2);
      await cubit.loadMore();
      await cubit.loadMore();
      expect(cubit.state.data!.people.map((p) => p.id).toSet(), hasLength(45));
      expect(cubit.state.data!.hasMore, isFalse);
      expect(pages(server), 3);
    });

    test('search looks beyond the first page, and clearing it keeps what was loaded', () async {
      await cubit.load();
      await cubit.search('zara');
      expect(cubit.state.data!.people.single.name, 'Zara Khan');
      await cubit.reset();
      expect(cubit.state.data!.people, hasLength(45));
      expect(cubit.state.data!.total, 45);
    });

    test('a failed page keeps the list and can be tried again', () async {
      await cubit.load();
      server.failure = TimeoutException('slow');
      await cubit.loadMore();
      expect(cubit.state.data!.people, hasLength(20));
      expect(cubit.state.data!.moreError, isNotNull);
      server.failure = null;
      await cubit.loadMore();
      expect(cubit.state.data!.people, hasLength(40));
      expect(cubit.state.data!.moreError, isNull);
    });

    test('a page that arrives after a reload is dropped', () async {
      await cubit.load();
      await Future.wait([cubit.loadMore(), cubit.load(silent: true)]);
      expect(cubit.state.data!.people, hasLength(20));
      await cubit.loadMore();
      expect(cubit.state.data!.people, hasLength(40));
    });
  });

  test('a real member: details, shortlist, and no pretended success', () async {
    final (prefs, secure, server) = await signedIn(Gender.male);
    // Same number as the own user id, which must not be mixed up.
    server.people = [person(42, name: 'Sara Ali')];
    final d = fakeDependencies(prefs: prefs, secure: secure, server: server);
    final sara = await d.profiles.byId('42');
    expect((sara.name, sara.verified, sara.height, sara.distanceKm), ('Sara Ali', true, '', 3.4));
    expect(sara.photos, ['https://img.test/p42', 'https://img.test/g42']);
    await expectLater(d.profiles.byId('999'), fails('http_404'));

    final invitations = InvitationsCubit(d.invitations);
    await invitations.load();
    expect(invitations.state.data, isNotEmpty);
    expect(invitations.withMember('42'), isNull);
    await invitations.close();

    await d.shortlist.add('42');
    final restarted = fakeDependencies(prefs: prefs, secure: secure, server: server);
    expect((await restarted.shortlist.list()).where((p) => p.id == '42').single, sara);
    await restarted.shortlist.remove('42');
    expect((await restarted.shortlist.list()).where((p) => p.id == '42'), isEmpty);

    await expectLater(d.invitations.send('42', ''), fails('not_connected'));
    await expectLater(d.safety.block('42'), fails('not_connected'));
    await expectLater(d.safety.report('42', 'Fake profile'), fails('not_connected'));
  });

  testWidgets('home shows real members, loads more while scrolling and opens one', (tester) async {
    size(tester, const Size(390, 844));
    final (prefs, secure, server) = await signedIn(Gender.male);
    server.people = [for (var i = 1; i <= 45; i++) person(i)];
    await tester.pumpWidget(GoldenMatchApp(dependencies: fakeDependencies(prefs: prefs, secure: secure, server: server)));
    await settle(tester);
    expect(find.text('45 introductions'), findsOneWidget);
    expect(find.text('Lahore, 3 km away'), findsWidgets);
    expect(pages(server), 1);

    await tester.tap(find.text('Lahore, 3 km away').first);
    await settle(tester);
    expect(find.text('Member 1, ${member1Age()}'), findsOneWidget);
    expect(find.text('Education'), findsNothing);
    expect(tester.takeException(), isNull);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await settle(tester);

    for (var i = 0; i < 12; i++) {
      await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -700));
      await settle(tester);
    }
    expect(pages(server), 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('an empty server says so', (tester) async {
    size(tester, const Size(390, 844));
    final (prefs, secure, server) = await signedIn(Gender.female);
    await tester.pumpWidget(GoldenMatchApp(dependencies: fakeDependencies(prefs: prefs, secure: secure, server: server)));
    await settle(tester);
    expect(find.text('No profiles yet'), findsOneWidget);
  });
}

int member1Age() {
  final now = DateTime.now();
  return now.year - 1996 - (now.month == 1 && now.day < 2 ? 1 : 0);
}
