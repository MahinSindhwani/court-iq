import 'dart:async';

import 'package:courtiq/app.dart';
import 'package:courtiq/data/repositories/auth_repository.dart';
import 'package:courtiq/data/repositories/firebase_auth_repository.dart';
import 'package:courtiq/data/repositories/firebase_group_repository.dart';
import 'package:courtiq/data/repositories/firebase_match_repository.dart';
import 'package:courtiq/data/repositories/firebase_session_repository.dart';
import 'package:courtiq/data/repositories/firebase_stake_repository.dart';
import 'package:courtiq/data/repositories/group_repository.dart';
import 'package:courtiq/data/repositories/match_repository.dart';
import 'package:courtiq/data/repositories/session_repository.dart';
import 'package:courtiq/data/repositories/stake_repository.dart';
import 'package:courtiq/domain/models/app_user.dart';
import 'package:courtiq/domain/models/group.dart';
import 'package:courtiq/domain/models/member.dart';
import 'package:courtiq/routing/router.dart';
import 'package:courtiq/ui/auth/view_models/auth_state_view_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const alice = AppUser(uid: 'alice', email: 'a@b.ca');

/// Like Firestore: the group's stream fails the moment it is deleted, before
/// the delete call is done.
class DeletingGroups extends FakeGroupRepository {
  final _group = StreamController<Group>.broadcast();

  @override
  Stream<Group> watchGroup(String groupId) async* {
    yield groups[groupId]!;
    yield* _group.stream;
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    _group.addError(const GroupException("Couldn't load the group."));
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await super.deleteGroup(groupId);
  }
}

class RecordingAuth extends FakeAuthRepository {
  final signIns = <String>[];

  @override
  Future<void> signIn(String email, String password) async =>
      signIns.add(email);
}

void main() {
  late StreamController<AppUser?> user;
  late DeletingGroups groups;
  late RecordingAuth auth;

  setUp(() {
    user = StreamController<AppUser?>();
    auth = RecordingAuth();
    groups = DeletingGroups();
    groups.groups['g1'] = Group(
      id: 'g1',
      name: 'Thursday',
      adminId: 'alice',
      inviteCode: 'ABCDEF',
      createdAt: DateTime(2026),
    );
    groups.members['g1'] = [
      Member(
        uid: 'alice',
        groupId: 'g1',
        name: 'Alice',
        groupName: 'Thursday',
        joinedAt: DateTime(2026),
      ),
    ];
    router.go('/groups');
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          authStateProvider.overrideWith((ref) => user.stream),
          authRepositoryProvider.overrideWithValue(auth),
          groupRepositoryProvider.overrideWithValue(groups),
          matchRepositoryProvider.overrideWithValue(FakeMatchRepository()),
          sessionRepositoryProvider.overrideWithValue(FakeSessionRepository()),
          stakeRepositoryProvider.overrideWithValue(FakeStakeRepository()),
        ],
        child: const CourtIqApp(),
      ),
    );
    await tester.pump();
  }

  String location() => router.routeInformationProvider.value.uri.toString();

  /// Lets the timers that keep a group's data run out.
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 6));
  }

  testWidgets('a link keeps its page through loading and sign-in', (
    tester,
  ) async {
    router.go('/groups/g1/leaderboard');
    await pumpApp(tester);
    expect(location(), '/groups/g1/leaderboard');

    user.add(null);
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
    expect(location(), '/groups/g1/leaderboard');

    user.add(alice);
    await tester.pumpAndSettle();
    expect(find.text('UNRANKED'), findsOneWidget);
    expect(location(), '/groups/g1/leaderboard');
    await close(tester);
  });

  testWidgets('signing out goes back to My groups', (tester) async {
    router.go('/groups/g1/profile');
    await pumpApp(tester);
    user.add(alice);
    await tester.pumpAndSettle();
    user.add(null);
    await tester.pumpAndSettle();
    expect(find.text('Sign in'), findsOneWidget);
    expect(location(), '/groups');
    await close(tester);
  });

  testWidgets('a wrong link offers My groups', (tester) async {
    router.go('/nothing/here');
    await pumpApp(tester);
    user.add(alice);
    await tester.pumpAndSettle();
    expect(find.text('Page not found'), findsOneWidget);
    await tester.tap(find.text('Go to My groups'));
    await tester.pumpAndSettle();
    expect(find.text('Thursday'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a link to an unknown player says so', (tester) async {
    router.go('/groups/g1/leaderboard/players/nobody');
    await pumpApp(tester);
    user.add(alice);
    await tester.pumpAndSettle();
    expect(find.text('Player not found.'), findsOneWidget);
    await close(tester);
  });

  testWidgets('deleting a group returns to My groups', (tester) async {
    router.go('/groups/g1/session/settings');
    await pumpApp(tester);
    user.add(alice);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete group'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text("Couldn't load the group."), findsNothing);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    expect(location(), '/groups');
    await close(tester);
  });

  testWidgets('a tab keeps its page, and tapping it again leaves it', (
    tester,
  ) async {
    router.go('/groups/g1/leaderboard/players/alice');
    await pumpApp(tester);
    user.add(alice);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Session').last);
    await tester.pumpAndSettle();
    expect(location(), '/groups/g1/session');
    await tester.tap(find.text('Leaderboard').last);
    await tester.pumpAndSettle();
    expect(location(), '/groups/g1/leaderboard/players/alice');
    await tester.tap(find.text('Leaderboard').last);
    await tester.pumpAndSettle();
    expect(location(), '/groups/g1/leaderboard');
    await close(tester);
  });

  testWidgets('swiping from the left edge goes back', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    router.go('/groups/g1/session/settings');
    await pumpApp(tester);
    user.add(alice);
    await tester.pumpAndSettle();
    for (final page in ['/groups/g1/session', '/groups']) {
      await tester.flingFrom(const Offset(5, 400), const Offset(300, 0), 900);
      await tester.pumpAndSettle();
      expect(location(), page);
    }
    await close(tester);
  });

  testWidgets('Enter in the password field signs in', (tester) async {
    await pumpApp(tester);
    user.add(null);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'a@b.ca');
    await tester.enterText(find.byType(TextFormField).last, 'secret1');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(auth.signIns, ['a@b.ca']);
    await close(tester);
  });
}
