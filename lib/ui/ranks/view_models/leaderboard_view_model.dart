import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/member.dart';
import '../../../domain/models/player_rating.dart';
import '../../../domain/models/rank.dart';
import '../../auth/view_models/auth_state_view_model.dart';
import '../../groups/view_models/group_view_model.dart';
import 'ratings_view_model.dart';

/// Rating, then matches played, then name. Players no longer in the group
/// ([names] holds the current members) are left out.
List<PlayerRating> sortLeaderboard(
  Iterable<PlayerRating> ratings,
  Map<String, String> names,
) {
  final players = [
    for (final rating in ratings)
      if (names.containsKey(rating.uid)) rating,
  ];
  return players..sort((a, b) {
    final byRating = b.rating.compareTo(a.rating);
    if (byRating != 0) return byRating;
    final byMatches = b.matches.compareTo(a.matches);
    if (byMatches != 0) return byMatches;
    return names[a.uid]!.toLowerCase().compareTo(names[b.uid]!.toLowerCase());
  });
}

/// One player on the leaderboard, ready to show.
class LeaderboardRow {
  const LeaderboardRow({
    required this.uid,
    required this.name,
    required this.isMe,
    required this.place,
    required this.rating,
    required this.rank,
    required this.played,
    required this.progress,
    this.streak,
  });

  final String uid;
  final String name;
  final bool isMe;

  /// "4", or empty for Unranked and Inactive players.
  final String place;

  /// "1139"
  final String rating;
  final Rank rank;

  /// "17 played", "2 of 5 games" or "No match in 4 sessions".
  final String played;

  /// Share of the 5 placement games played, for Unranked players.
  final double progress;

  /// "3" on a win streak of 3 or more, otherwise null.
  final String? streak;
}

/// Everything the Leaderboard screen shows for one mode.
class Leaderboard {
  const Leaderboard({
    required this.podium,
    required this.rows,
    required this.unranked,
    required this.inactive,
    required this.me,
    this.myStreak,
  });

  /// The top 3 ranked players, first place first.
  final List<LeaderboardRow> podium;

  /// Ranked players from 4th.
  final List<LeaderboardRow> rows;
  final List<LeaderboardRow> unranked;
  final List<LeaderboardRow> inactive;

  /// "Mahin (you) · 23 played", or null when you have no matches.
  final String? me;

  /// "3-win streak", or null.
  final String? myStreak;
}

Leaderboard leaderboard({
  required List<Member> members,
  required Map<String, PlayerRating> ratings,
  required String uid,
}) {
  final names = {for (final member in members) member.uid: member.name};
  PlayerRating ratingOf(String id) =>
      ratings[id] ??
      PlayerRating(
        uid: id,
        rating: startingRating,
        matches: 0,
        wins: 0,
        draws: 0,
        losses: 0,
        history: const [],
        unranked: true,
        inactive: true,
      );
  final sorted = sortLeaderboard(names.keys.map(ratingOf), names);
  final ranked = [
    for (final rating in sorted)
      if (!rating.unranked && !rating.inactive) rating,
  ];

  LeaderboardRow row(PlayerRating rating, String place, String played) =>
      LeaderboardRow(
        uid: rating.uid,
        name: names[rating.uid]!,
        isMe: rating.uid == uid,
        place: place,
        rating: rating.rating.round().toString(),
        rank: rankFor(rating.rating),
        played: played,
        progress: rating.matches / placementMatches,
        streak: rating.streak >= streakLength ? '${rating.streak}' : null,
      );
  final placed = [
    for (final (index, rating) in ranked.indexed)
      row(rating, '${index + 1}', '${rating.matches} played'),
  ];
  final me = ratingOf(uid);

  return Leaderboard(
    podium: placed.take(3).toList(),
    rows: placed.skip(3).toList(),
    // Closest to ranked first; sort is not stable, so names break ties.
    unranked: [
      for (final rating
          in sorted.where((rating) => rating.unranked).toList()..sort((a, b) {
            final byMatches = b.matches.compareTo(a.matches);
            if (byMatches != 0) return byMatches;
            return names[a.uid]!.toLowerCase().compareTo(
              names[b.uid]!.toLowerCase(),
            );
          }))
        row(rating, '', '${rating.matches} of $placementMatches games'),
    ],
    inactive: [
      for (final rating in sorted)
        if (!rating.unranked && rating.inactive)
          row(rating, '', 'No match in 4 sessions'),
    ],
    me: names.containsKey(uid) && me.matches > 0
        ? '${names[uid]} (you) · ${me.matches} played'
        : null,
    myStreak: names.containsKey(uid) ? streakText(me.streak) : null,
  );
}

/// "3-win streak" from 3 wins in a row, otherwise null.
String? streakText(int streak) =>
    streak >= streakLength ? '$streak-win streak' : null;

final leaderboardProvider = FutureProvider.autoDispose
    .family<Leaderboard, String>((ref, groupId) async {
      final members = await ref.watch(membersProvider(groupId).future);
      final ratings = await ref.watch(ratingsProvider(groupId).future);
      final mode = ref.watch(ratingModeProvider);
      final uid = ref.watch(authStateProvider).value?.uid ?? '';
      return leaderboard(
        members: members,
        ratings: ratings[mode] ?? const {},
        uid: uid,
      );
    });
