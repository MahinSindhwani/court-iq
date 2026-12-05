import 'package:courtiq/data/repositories/firebase_stake_repository.dart';
import 'package:courtiq/data/repositories/stake_repository.dart';
import 'package:courtiq/domain/models/match.dart';
import 'package:courtiq/domain/models/match_type.dart';
import 'package:courtiq/domain/models/set_score.dart';
import 'package:courtiq/domain/models/stake.dart';
import 'package:courtiq/ui/stakes/view_models/stakes_view_model.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// Played for in match m1 unless [matchId] is null.
Stake _stake({String? matchId = 'm1'}) => Stake(
  id: 'k1',
  sessionId: 's1',
  item: '1 protein bar',
  teamA: const ['ana', 'ben'],
  teamB: const ['cal', 'dev'],
  acceptedBy: const ['ana', 'ben', 'cal', 'dev'],
  createdBy: 'ana',
  matchId: matchId,
);

Match _match(List<SetScore> sets, {String? stakeId = 'k1'}) => Match(
  id: 'm1',
  sessionId: 's1',
  type: MatchType.doubles,
  teamA: const ['ana', 'ben'],
  teamB: const ['cal', 'dev'],
  names: const {'ana': 'Ana', 'ben': 'Ben', 'cal': 'Cal', 'dev': 'Dev'},
  target: 21,
  sets: sets,
  recordedBy: 'ana',
  createdAt: DateTime(2026, 11, 26, 20),
  stakeId: stakeId,
);

void main() {
  test('stakeStatus: the losers owe the winners; a draw cancels it', () {
    final won = stakeStatus(_stake(), [
      _match(const [SetScore(15, 21)]),
    ], sessionOpen: true);
    expect(won.state, StakeState.owed);
    expect(won.winners, ['cal', 'dev']);
    expect(won.losers, ['ana', 'ben']);

    final draw = stakeStatus(_stake(), [
      _match(const [SetScore(21, 15), SetScore(15, 21)]),
    ], sessionOpen: true);
    expect(draw.state, StakeState.cancelled);
  });

  test('stakeStatus: not played waits, then is cancelled when the session '
      'ends', () {
    final other = [
      _match(const [SetScore(21, 15)], stakeId: null),
    ];
    expect(
      stakeStatus(_stake(matchId: null), other, sessionOpen: true).state,
      StakeState.waiting,
    );
    expect(
      stakeStatus(_stake(matchId: null), other, sessionOpen: false).state,
      StakeState.cancelled,
    );
  });

  test('stakesView: only the winners get Mark paid', () {
    final matches = [
      _match(const [SetScore(21, 15)]),
    ];
    final names = {'ana': 'Ana', 'ben': 'Ben', 'cal': 'Cal', 'dev': 'Dev'};
    StakesView view(String uid) => stakesView(
      uid: uid,
      stakes: [_stake()],
      matches: matches,
      sessions: const [],
      names: names,
    );
    expect(view('ana').owed.single.title, 'Cal or Dev owes you');
    expect(view('cal').owe.single.title, 'You owe Ana or Ben');
    expect(view('cal').owed, isEmpty);
    expect(view('cal').summary, 'owe 1 · owed 0');
  });

  test('StakeViewModel.markPaid settles the stake in the repository', () async {
    final repository = FakeStakeRepository()..stakes['g1'] = [_stake()];
    final container = ProviderContainer(
      overrides: [
        stakeRepositoryProvider.overrideWithValue(
          repository as StakeRepository,
        ),
      ],
    );
    addTearDown(container.dispose);
    final sub = container.listen(stakeViewModelProvider('g1'), (_, _) {});
    addTearDown(sub.close);

    await container.read(stakeViewModelProvider('g1').notifier).markPaid('k1');

    final stake = repository.stakes['g1']!.single;
    expect(stake.paid, isTrue);
    expect(stake.matchId, 'm1');
  });
}
