import 'package:courtiq/domain/models/match.dart';
import 'package:courtiq/domain/models/match_type.dart';
import 'package:courtiq/domain/models/rank.dart';
import 'package:courtiq/domain/models/session.dart';
import 'package:courtiq/domain/models/set_score.dart';
import 'package:courtiq/ui/ranks/view_models/ratings_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

final _sessions = [
  Session(
    id: 's1',
    startedBy: 'ana',
    startedAt: DateTime(2026, 11, 26),
    open: true,
    checkedIn: const [],
    onBreak: const [],
  ),
];

var _id = 0;

Match _singles(String a, String b, List<SetScore> sets) => Match(
  id: 'm${_id++}',
  sessionId: 's1',
  type: MatchType.singles,
  teamA: [a],
  teamB: [b],
  names: {a: a, b: b},
  target: 21,
  sets: sets,
  recordedBy: a,
);

double _change(List<Match> matches, String uid) => computeRatings(
  matches,
  _sessions,
  MatchType.singles,
)[uid]!.history.last.change;

void main() {
  test(
    'equal ratings with M = 1 move each side by 24; an upset moves more',
    () {
      expect(ratingChange(1000, 1000, 1, 1), closeTo(24, 1e-9));
      expect(ratingChange(1000, 1000, 0, 1), closeTo(-24, 1e-9));
      expect(ratingChange(900, 1100, 1, 1), greaterThan(24));
    },
  );

  test('a close loss costs less than a blowout', () {
    final close = _change([
      _singles('ana', 'ben', const [SetScore(21, 19)]),
    ], 'ben');
    final blowout = _change([
      _singles('ana', 'ben', const [SetScore(21, 5)]),
    ], 'ben');
    expect(close, lessThan(0));
    expect(close.abs(), lessThan(blowout.abs()));
  });

  test('placement multiplies the change by 1.5 for the first 5 matches', () {
    const draw = [SetScore(21, 15), SetScore(15, 21)];
    const win = [SetScore(21, 10)];
    // Ana and Ben draw 5 times, so they stay at 1000 but finish placement.
    final veterans = [
      for (var i = 0; i < 5; i++) _singles('ana', 'ben', draw),
      _singles('ana', 'ben', win),
    ];
    final newcomers = [_singles('cal', 'dev', win)];
    expect(
      _change(newcomers, 'cal'),
      closeTo(1.5 * _change(veterans, 'ana'), 1e-9),
    );
  });

  test('a draw moves the lower-rated player up', () {
    final matches = [
      _singles('ana', 'ben', const [SetScore(21, 5)]),
      _singles('ana', 'ben', const [SetScore(21, 15), SetScore(15, 21)]),
    ];
    final ratings = computeRatings(matches, _sessions, MatchType.singles);
    expect(ratings['ben']!.draws, 1);
    expect(ratings['ben']!.history.last.change, greaterThan(0));
  });

  test('the 3rd win in a row adds 3; a draw or loss resets the streak', () {
    const win = [SetScore(21, 15)];
    const draw = [SetScore(21, 15), SetScore(15, 21)];
    // The change a win would bring without a bonus, from the ratings before.
    double plain(Map<String, double> before, Match match) =>
        ratingChange(before['ana']!, before['ben']!, 1, closeness(match)) *
        placementMultiplier;

    final three = [for (var i = 0; i < 3; i++) _singles('ana', 'ben', win)];
    final ana = computeRatings(three, _sessions, MatchType.singles)['ana']!;
    final ben = computeRatings(three, _sessions, MatchType.singles)['ben']!;
    final before = {'ana': ana.history[1].rating, 'ben': ben.history[1].rating};
    expect(ana.streak, 3);
    expect(
      ana.history[2].change,
      closeTo(plain(before, three[2]) + streakBonus, 1e-9),
    );

    final broken = computeRatings(
      [
        _singles('ana', 'ben', win),
        _singles('ana', 'ben', win),
        _singles('ana', 'ben', draw),
      ],
      _sessions,
      MatchType.singles,
    )['ana']!;
    expect(broken.streak, 0);

    final again = computeRatings(
      [
        _singles('ana', 'ben', win),
        _singles('ben', 'ana', win),
        _singles('ana', 'ben', win),
        _singles('ana', 'ben', win),
      ],
      _sessions,
      MatchType.singles,
    )['ana']!;
    expect(again.streak, 2);
  });

  test('rankFor at each boundary', () {
    expect(rankFor(1400), Rank.shuttleLegend);
    expect(rankFor(1399.9), Rank.courtCommander);
    expect(rankFor(1300), Rank.courtCommander);
    expect(rankFor(1200), Rank.smashArtist);
    expect(rankFor(1100), Rank.netHunter);
    expect(rankFor(1000), Rank.dropShot);
    expect(rankFor(999.9), Rank.clearHitter);
    expect(rankFor(800), Rank.rallyStarter);
    expect(rankFor(799.9), Rank.shuttleRookie);
  });
}
