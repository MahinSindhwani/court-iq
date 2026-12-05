import 'package:courtiq/domain/models/match.dart';
import 'package:courtiq/domain/models/match_type.dart';
import 'package:courtiq/domain/models/set_score.dart';
import 'package:courtiq/ui/head_to_head/view_models/head_to_head_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

var _id = 0;

Match _match(
  MatchType type,
  List<String> teamA,
  List<String> teamB,
  List<SetScore> sets,
) => Match(
  id: 'm${_id++}',
  sessionId: 's1',
  type: type,
  teamA: teamA,
  teamB: teamB,
  names: const {},
  target: 21,
  sets: sets,
  recordedBy: 'ana',
);

void main() {
  test('headToHead: a doubles match counts for both opponents and the '
      'partner', () {
    final h2h = headToHead(
      [
        _match(MatchType.doubles, ['cal', 'dev'], ['ana', 'ben'], const [
          SetScore(15, 21),
        ]),
      ],
      'ana',
      MatchType.doubles,
    );
    expect(h2h.opponents.keys, unorderedEquals(['cal', 'dev']));
    expect(h2h.opponents['cal']!.wins, 1);
    expect(h2h.opponents['dev']!.wins, 1);
    expect(h2h.partners.keys, ['ben']);
    expect(h2h.partners['ben']!.wins, 1);
  });

  test('headToHead: draws, losses, and the other mode left out', () {
    final h2h = headToHead(
      [
        _match(MatchType.singles, ['ana'], ['ben'], const [
          SetScore(21, 15),
          SetScore(15, 21),
        ]),
        _match(MatchType.singles, ['ben'], ['ana'], const [SetScore(21, 10)]),
        _match(MatchType.doubles, ['ana', 'cal'], ['ben', 'dev'], const [
          SetScore(21, 10),
        ]),
      ],
      'ana',
      MatchType.singles,
    );
    final ben = h2h.opponents['ben']!;
    expect([ben.wins, ben.draws, ben.losses], [0, 1, 1]);
    expect(h2h.opponents.keys, ['ben']);
    expect(h2h.partners, isEmpty);
  });
}
