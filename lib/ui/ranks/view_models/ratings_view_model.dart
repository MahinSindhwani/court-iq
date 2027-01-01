import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/firebase_session_repository.dart';
import '../../../domain/models/match.dart';
import '../../../domain/models/match_result.dart';
import '../../../domain/models/match_type.dart';
import '../../../domain/models/player_rating.dart';
import '../../../domain/models/rank.dart';
import '../../../domain/models/session.dart';
import '../../auth/view_models/auth_state_view_model.dart';
import '../../core/keep_data.dart';
import '../../record/view_models/record_match_view_model.dart';
import '../../session/view_models/session_view_model.dart';

const startingRating = 1000.0;

/// How far one match moves ratings. 48 rather than chess's 32, so a good
/// night of wins usually earns a new rank.
const kFactor = 48.0;
const placementMatches = 5;
const placementMultiplier = 1.5;
const backInFormMultiplier = 1.5;

/// From the 3rd win in a row, each win adds 3 more points. Only winners get
/// it, so it adds a little rating over time; that is why it stays small.
const streakLength = 3;
const streakBonus = 3.0;

/// Team A's chance of winning, from 0 to 1.
double expectedScore(double ratingA, double ratingB) =>
    1 / (1 + pow(10, (ratingB - ratingA) / 400));

/// Team A's rating change before multipliers; team B gets the opposite.
/// [scoreA] is 1 for a win, 0.5 for a draw and 0 for a loss.
double ratingChange(double ratingA, double ratingB, double scoreA, double m) =>
    kFactor * m * (scoreA - expectedScore(ratingA, ratingB));

/// How much a result moves ratings: 0.6 for a close match up to 1.4 for a
/// blowout. Points are a share of the target, so 7- and 21-point sets
/// count the same.
double closeness(Match match) {
  final pointShare =
      match.sets
          .map((set) {
            final winner = max(set.a, set.b);
            return (winner - min(set.a, set.b)) / max(match.target, winner);
          })
          .reduce((a, b) => a + b) /
      match.sets.length;
  final wonA = match.sets.where((set) => set.a > set.b).length;
  final setShare = (2 * wonA - match.sets.length).abs() / match.sets.length;
  final margin = match.sets.length == 1
      ? pointShare
      : 0.5 * setShare + 0.5 * pointShare;
  return (0.6 + 0.8 * margin).clamp(0.6, 1.4);
}

/// The rank for a rating. Ranks are listed from highest to lowest.
Rank rankFor(double rating) => Rank.values.firstWhere(
  (rank) => rating >= rank.minRating,
  orElse: () => Rank.shuttleRookie,
);

class _Player {
  _Player(this.uid);

  final String uid;
  double rating = startingRating;
  int wins = 0;
  int draws = 0;
  int losses = 0;
  final history = <RatingPoint>[];

  /// Index of the last session-with-matches this player played in.
  int? lastSession;

  /// Matches left at ×1.5 after coming back from a break of 3+ sessions.
  int backInForm = 0;

  int streak = 0;

  int get matches => history.length;
}

/// Every player's rating in [mode], replaying the group's matches oldest
/// first. Only sessions with a match in this mode count for missed sessions
/// and for inactive.
Map<String, PlayerRating> computeRatings(
  List<Match> matches,
  List<Session> sessions,
  MatchType mode,
) {
  final played = [
    for (final match in matches)
      if (match.type == mode) match,
  ];
  final withMatches = {for (final match in played) match.sessionId};
  final order = [
    for (final session in [
      ...sessions,
    ]..sort((a, b) => a.startedAt.compareTo(b.startedAt)))
      if (withMatches.contains(session.id)) session.id,
  ];
  int sessionIndex(String id) => order.indexOf(id);

  final players = <String, _Player>{};
  for (final match in played) {
    final session = sessionIndex(match.sessionId);
    final teamA = [
      for (final uid in match.teamA) players[uid] ??= _Player(uid),
    ];
    final teamB = [
      for (final uid in match.teamB) players[uid] ??= _Player(uid),
    ];
    double average(List<_Player> team) =>
        team.map((p) => p.rating).reduce((a, b) => a + b) / team.length;
    final result = matchResult(match.sets);
    final scoreA = switch (result) {
      MatchResult.teamA => 1.0,
      MatchResult.teamB => 0.0,
      MatchResult.draw => 0.5,
    };
    final m = result == MatchResult.draw ? 1.0 : closeness(match);
    final delta = ratingChange(average(teamA), average(teamB), scoreA, m);

    for (final (team, change, score) in [
      (teamA, delta, scoreA),
      (teamB, -delta, 1 - scoreA),
    ]) {
      for (final player in team) {
        // Missed 3+ sessions that had matches in a row: back in form.
        final last = player.lastSession;
        if (last != null && session >= 0 && session - last - 1 >= 3) {
          player.backInForm = 3;
        }
        // The 3 matches after a comeback count down even during placement,
        // which takes priority.
        final returning = player.backInForm > 0;
        if (returning) player.backInForm--;
        final multiplier = player.matches < placementMatches
            ? placementMultiplier
            : returning
            ? backInFormMultiplier
            : 1.0;
        var gained = change * multiplier;
        if (score == 1) {
          player.wins++;
          player.streak++;
          if (player.streak >= streakLength) gained += streakBonus;
        } else {
          score == 0 ? player.losses++ : player.draws++;
          player.streak = 0;
        }
        player.rating += gained;
        player.history.add(
          RatingPoint(matchId: match.id, rating: player.rating, change: gained),
        );
        if (session >= 0) player.lastSession = session;
      }
    }
  }

  return {
    for (final player in players.values)
      player.uid: PlayerRating(
        uid: player.uid,
        rating: player.rating,
        matches: player.matches,
        wins: player.wins,
        draws: player.draws,
        losses: player.losses,
        history: player.history,
        unranked: player.matches < placementMatches,
        inactive:
            player.lastSession == null ||
            player.lastSession! < order.length - 4,
        streak: player.streak,
      ),
  };
}

/// Every session in the group, live, oldest first.
final sessionsProvider = StreamProvider.autoDispose
    .family<List<Session>, String>((ref, groupId) {
      ref.watch(authStateProvider);
      return ref.keepData(
        ref.watch(sessionRepositoryProvider).watchSessions(groupId),
      );
    });

typedef Ratings = Map<MatchType, Map<String, PlayerRating>>;

/// Singles or Doubles, shared by the Leaderboard and profiles so a profile
/// opens on the mode you were looking at. Singles first, as it is the left
/// tab.
class RatingModeViewModel extends Notifier<MatchType> {
  @override
  MatchType build() => MatchType.singles;

  void setMode(MatchType mode) => state = mode;
}

final ratingModeProvider = NotifierProvider<RatingModeViewModel, MatchType>(
  RatingModeViewModel.new,
);

/// Everyone's singles and doubles ratings in the group.
final ratingsProvider = FutureProvider.autoDispose.family<Ratings, String>((
  ref,
  groupId,
) async {
  final matches = await ref.watch(matchesProvider(groupId).future);
  final sessions = await ref.watch(sessionsProvider(groupId).future);
  return {
    for (final mode in MatchType.values)
      mode: computeRatings(matches, sessions, mode),
  };
});
