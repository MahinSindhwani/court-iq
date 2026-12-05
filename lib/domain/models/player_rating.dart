/// A player's rating right after one match.
class RatingPoint {
  const RatingPoint({
    required this.matchId,
    required this.rating,
    required this.change,
  });

  final String matchId;
  final double rating;
  final double change;
}

/// One player's rating in one mode, calculated from the match history.
class PlayerRating {
  const PlayerRating({
    required this.uid,
    required this.rating,
    required this.matches,
    required this.wins,
    required this.draws,
    required this.losses,
    required this.history,
    required this.unranked,
    required this.inactive,
    this.streak = 0,
  });

  final String uid;
  final double rating;
  final int matches;
  final int wins;
  final int draws;
  final int losses;

  /// Oldest first.
  final List<RatingPoint> history;

  /// Fewer than 5 matches in this mode.
  final bool unranked;

  /// No match in this mode's last 4 sessions that had matches.
  final bool inactive;

  /// Wins in a row up to now; a draw or loss resets it.
  final int streak;
}
