/// A friendly bet on one match between these exact teams. The app only keeps
/// a record; who owes what comes from the match, never stored.
class Stake {
  const Stake({
    required this.id,
    required this.sessionId,
    required this.item,
    required this.teamA,
    required this.teamB,
    required this.acceptedBy,
    required this.createdBy,
    this.createdAt,
    this.paid = false,
    this.matchId,
  });

  final String id;
  final String sessionId;

  /// "1 protein bar"
  final String item;
  final List<String> teamA;
  final List<String> teamB;

  /// Everyone in the match, who agreed out loud.
  final List<String> acceptedBy;
  final String createdBy;

  /// Null until the server stamps it.
  final DateTime? createdAt;
  final bool paid;

  /// The one match played for it, set in the batch that saves the match.
  final String? matchId;

  List<String> get players => [...teamA, ...teamB];
}
