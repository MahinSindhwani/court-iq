import 'package:courtiq/data/repositories/auth_repository.dart';
import 'package:courtiq/data/repositories/firebase_auth_repository.dart';
import 'package:courtiq/data/repositories/firebase_group_repository.dart';
import 'package:courtiq/data/repositories/group_repository.dart';
import 'package:courtiq/domain/models/app_user.dart';
import 'package:courtiq/domain/models/match.dart';
import 'package:courtiq/domain/models/match_type.dart';
import 'package:courtiq/domain/models/member.dart';
import 'package:courtiq/domain/models/session.dart';
import 'package:courtiq/domain/models/set_score.dart';
import 'package:courtiq/ui/auth/view_models/auth_state_view_model.dart';
import 'package:courtiq/ui/profile/view_models/profile_view_model.dart';
import 'package:courtiq/ui/ranks/view_models/ratings_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

Member _member(String uid, String groupId) => Member(
  uid: uid,
  groupId: groupId,
  name: uid == 'ana' ? 'Ana Lee' : 'Ben Roy',
  groupName: groupId,
  joinedAt: DateTime(2026, 11),
);

Session _session(String id, int day) => Session(
  id: id,
  startedBy: 'ana',
  startedAt: DateTime(2026, 11, day),
  open: false,
  checkedIn: const [],
  onBreak: const [],
);

var _id = 0;

Match _win(String sessionId) => Match(
  id: 'm${_id++}',
  sessionId: sessionId,
  type: MatchType.singles,
  teamA: const ['ana'],
  teamB: const ['ben'],
  names: const {'ana': 'Ana Lee', 'ben': 'Ben Roy'},
  target: 21,
  sets: const [SetScore(21, 15)],
  recordedBy: 'ana',
);

void main() {
  test('profileView: change since the last session and games left', () {
    final matches = [_win('s1'), _win('s2'), _win('s2')];
    final ratings = computeRatings(matches, [
      _session('s1', 1),
      _session('s2', 8),
    ], MatchType.singles);
    final profile = profileView(
      uid: 'ana',
      me: 'ana',
      mode: MatchType.singles,
      members: [_member('ana', 'g1'), _member('ben', 'g1')],
      matches: matches,
      rating: ratings['ana'],
    );
    final history = ratings['ana']!.history;
    expect(profile.change, (history[2].rating - history[0].rating).round());
    expect(profile.lastSessionFrom, 1);
    expect(profile.status, 'Unranked · 2 games left');
    expect(profile.points, hasLength(4));
    expect(profile.matchCount, '3');
    expect(profile.days.first.matches.first.top, 'Ana L.');
    expect(profile.days.first.matches.first.topWon, isTrue);
  });

  test('EditNameViewModel renames you in every group', () async {
    final auth = FakeAuthRepository();
    final groups = FakeGroupRepository()
      ..members['g1'] = [_member('ana', 'g1'), _member('ben', 'g1')]
      ..members['g2'] = [_member('ana', 'g2')];
    final container = ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth as AuthRepository),
        groupRepositoryProvider.overrideWithValue(groups as GroupRepository),
        authStateProvider.overrideWith(
          (ref) => Stream.value(const AppUser(uid: 'ana', email: 'a@b.ca')),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(authStateProvider, (_, _) {});
    container.listen(editNameViewModelProvider, (_, _) {});
    await container.read(authStateProvider.future);

    await container.read(editNameViewModelProvider.notifier).save(' Ana Kay ');

    expect(auth.names['ana'], 'Ana Kay');
    String nameIn(String groupId, String uid) =>
        groups.members[groupId]!.firstWhere((m) => m.uid == uid).name;
    expect(nameIn('g1', 'ana'), 'Ana Kay');
    expect(nameIn('g2', 'ana'), 'Ana Kay');
    expect(nameIn('g1', 'ben'), 'Ben Roy');
  });
}
