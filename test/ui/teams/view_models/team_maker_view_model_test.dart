import 'dart:math';

import 'package:courtiq/ui/teams/view_models/team_maker_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const players = ['ana', 'ben', 'cal', 'dev'];

  test('a large gap always picks the fairest split', () {
    // Ana and Dev together average 1000, the same as Ben and Cal.
    const ratings = {'ana': 1400.0, 'ben': 1000.0, 'cal': 1000.0, 'dev': 600.0};
    for (var seed = 0; seed < 20; seed++) {
      final split = pickSplit(fairSplits(players, ratings), Random(seed));
      expect(
        sameSplit(split, (
          teamA: ['ana', 'dev'],
          teamB: ['ben', 'cal'],
          gap: 0,
        )),
        isTrue,
      );
    }
  });

  test('equal ratings give a random fair split', () {
    const ratings = {
      'ana': 1000.0,
      'ben': 1000.0,
      'cal': 1000.0,
      'dev': 1000.0,
    };
    final fair = fairSplits(players, ratings);
    expect(fair, hasLength(3));
    final partners = {
      for (var seed = 0; seed < 20; seed++)
        pickSplit(fair, Random(seed)).teamA[1],
    };
    expect(partners.length, greaterThan(1));
  });

  test('nobody sits out twice in a row', () {
    for (var seed = 0; seed < 20; seed++) {
      final playing = pickPlayers(
        [...players, 'eve'],
        4,
        Random(seed),
        satOutLast: {'eve'},
      );
      expect(playing, contains('eve'));
    }
  });
}
