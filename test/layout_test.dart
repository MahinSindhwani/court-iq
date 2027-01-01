import 'package:courtiq/app.dart';
import 'package:courtiq/data/repositories/firebase_auth_repository.dart';
import 'package:courtiq/data/repositories/firebase_group_repository.dart';
import 'package:courtiq/data/repositories/firebase_match_repository.dart';
import 'package:courtiq/data/repositories/firebase_session_repository.dart';
import 'package:courtiq/data/repositories/firebase_stake_repository.dart';
import 'package:courtiq/data/repositories/auth_repository.dart';
import 'package:courtiq/data/repositories/group_repository.dart';
import 'package:courtiq/data/repositories/match_repository.dart';
import 'package:courtiq/data/repositories/session_repository.dart';
import 'package:courtiq/data/repositories/stake_repository.dart';
import 'package:courtiq/domain/models/app_user.dart';
import 'package:courtiq/domain/models/group.dart';
import 'package:courtiq/domain/models/match.dart';
import 'package:courtiq/domain/models/match_type.dart';
import 'package:courtiq/domain/models/member.dart';
import 'package:courtiq/domain/models/session.dart';
import 'package:courtiq/domain/models/set_score.dart';
import 'package:courtiq/domain/models/stake.dart';
import 'package:courtiq/routing/router.dart';
import 'package:courtiq/ui/auth/view_models/auth_state_view_model.dart';
import 'package:courtiq/ui/core/page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Every page with long names and five-set scores. A row that doesn't fit
/// fails the test.
void main() {
  const names = {
    'a': 'Alex Park',
    'b': 'Bo Li',
    'c': 'Christopher Montgomery-Smythe',
    'd': 'Dana Fox',
    'e': '🏸 Zoe',
  };
  const sets = [
    SetScore(21, 19),
    SetScore(18, 21),
    SetScore(24, 22),
    SetScore(12, 21),
    SetScore(30, 28),
  ];

  const pages = [
    '/groups',
    '/groups/new',
    '/groups/new?mode=join',
    '/groups/g/session',
    '/groups/g/session/settings',
    '/groups/g/session/teams',
    '/groups/g/session/teams/record',
    '/groups/g/session/matches/m1',
    '/groups/g/leaderboard',
    '/groups/g/leaderboard/players/c',
    '/groups/g/profile',
    '/groups/g/profile/matches',
    '/groups/g/profile/head-to-head',
    '/groups/g/profile/stakes',
    '/groups/empty/session',
    '/groups/empty/leaderboard',
    '/groups/empty/profile/matches',
    '/groups/empty/profile/stakes',
    '/groups/empty/session/teams',
    '/nothing',
  ];

  Future<void> openAll(
    WidgetTester tester,
    Size size,
    double text, {
    Brightness brightness = Brightness.light,
  }) async {
    tester.platformDispatcher.platformBrightnessTestValue = brightness;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    final groups = FakeGroupRepository();
    for (final id in ['g', 'empty']) {
      groups.groups[id] = Group(
        id: id,
        name: 'Thursday Badminton Crew 2027',
        adminId: 'c',
        inviteCode: 'MMMMMM',
        createdAt: DateTime(2026),
      );
      groups.members[id] = [
        for (final MapEntry(:key, :value) in names.entries)
          if (id == 'g' || key == 'c')
            Member(
              uid: key,
              groupId: id,
              name: value,
              groupName: 'Thursday Badminton Crew 2027',
              joinedAt: DateTime(2026),
            ),
      ];
    }
    Match match(int index, List<String> a, List<String> b, {String? stake}) =>
        Match(
          id: 'm$index',
          sessionId: 's',
          type: a.length == 1 ? MatchType.singles : MatchType.doubles,
          teamA: a,
          teamB: b,
          names: {
            for (final uid in [...a, ...b]) uid: names[uid]!,
          },
          target: 21,
          sets: sets,
          recordedBy: 'c',
          createdAt: DateTime.now(),
          stakeId: stake,
        );
    final matches = FakeMatchRepository()
      ..matches['g'] = [
        match(1, ['a', 'c'], ['b', 'd'], stake: 'k'),
        for (var i = 2; i < 8; i++) match(i, ['c'], ['ab'[i % 2]]),
        for (var i = 8; i < 14; i++) match(i, ['d'], ['ab'[i % 2]]),
      ];
    final sessions = FakeSessionRepository()
      ..sessions['g'] = [
        Session(
          id: 's',
          startedBy: 'c',
          startedAt: DateTime.now(),
          open: true,
          checkedIn: names.keys.toList(),
          onBreak: const ['e'],
        ),
      ];
    final stakes = FakeStakeRepository()
      ..stakes['g'] = [
        Stake(
          id: 'k',
          sessionId: 's',
          item: "Buying Tim's for the whole winning team",
          teamA: const ['a', 'c'],
          teamB: const ['b', 'd'],
          acceptedBy: const ['a', 'b', 'c', 'd'],
          createdBy: 'c',
          createdAt: DateTime.now(),
          paid: false,
          matchId: 'm1',
        ),
      ];

    router.go('/groups');
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          authStateProvider.overrideWith(
            (ref) => Stream.value(const AppUser(uid: 'c', email: 'c@b.ca')),
          ),
          authRepositoryProvider.overrideWithValue(
            FakeAuthRepository()..names['c'] = names['c']!,
          ),
          groupRepositoryProvider.overrideWithValue(groups),
          matchRepositoryProvider.overrideWithValue(matches),
          sessionRepositoryProvider.overrideWithValue(sessions),
          stakeRepositoryProvider.overrideWithValue(stakes),
        ],
        child: const CourtIqApp(),
      ),
    );
    for (final page in pages) {
      router.go(page);
      // The result's countdown never settles, so pump a fixed time.
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(tester.takeException(), isNull, reason: page);
      expect(
        find.byType(CupertinoActivityIndicator),
        findsNothing,
        reason: page,
      );
      // Nothing starts under the title bar.
      for (final list in tester.widgetList<PageList>(find.byType(PageList))) {
        final padding = pagePadding(tester.element(find.byWidget(list)));
        expect(padding.top, greaterThan(44), reason: page);
      }
      final list = find.byType(Scrollable).hitTestable();
      if (list.evaluate().isNotEmpty) {
        await tester.drag(
          list.first,
          const Offset(0, -2000),
          warnIfMissed: false,
        );
        await tester.pump(const Duration(milliseconds: 500));
        expect(tester.takeException(), isNull, reason: '$page, scrolled');
      }
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 6));
  }

  for (final (name, size, text) in const [
    ('an iPhone', Size(390, 844), 1.0),
    ('a small phone', Size(320, 568), 1.0),
    ('a computer', Size(1440, 900), 1.0),
    ('an iPhone with double text', Size(390, 844), 2.0),
    ('a small phone with larger text', Size(320, 568), 1.5),
  ]) {
    testWidgets('every page fits $name', (tester) async {
      await openAll(tester, size, text);
    });
  }

  testWidgets('every page opens in the dark', (tester) async {
    await openAll(tester, const Size(390, 844), 1, brightness: Brightness.dark);
  });
}
