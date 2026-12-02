import 'package:courtiq/domain/models/player_rating.dart';
import 'package:courtiq/ui/ranks/view_models/leaderboard_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

PlayerRating _rating(String uid, double rating, int matches) => PlayerRating(
  uid: uid,
  rating: rating,
  matches: matches,
  wins: 0,
  draws: 0,
  losses: 0,
  history: const [],
  unranked: false,
  inactive: false,
);

void main() {
  test(
    'sortLeaderboard: rating, then matches, then name; removed left out',
    () {
      final sorted = sortLeaderboard(
        [
          _rating('cal', 1000, 8),
          _rating('ana', 1100, 6),
          _rating('ben', 1000, 8),
          _rating('dev', 1000, 12),
          _rating('gone', 1300, 20),
        ],
        {'ana': 'Ana', 'ben': 'Ben', 'cal': 'Cal', 'dev': 'Dev'},
      );
      expect(sorted.map((rating) => rating.uid), ['ana', 'dev', 'ben', 'cal']);
    },
  );
}
