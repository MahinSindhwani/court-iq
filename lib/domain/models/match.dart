import 'match_type.dart';
import 'set_score.dart';

/// One recorded match. [names] keeps each player's name at the time, so a
/// player who left still shows up.
class Match {
  const Match({
    required this.id,
    required this.sessionId,
    required this.type,
    required this.teamA,
    required this.teamB,
    required this.names,
    required this.target,
    required this.sets,
    required this.recordedBy,
    this.createdAt,
    this.stakeId,
  });

  final String id;
  final String sessionId;
  final MatchType type;
  final List<String> teamA;
  final List<String> teamB;
  final Map<String, String> names;
  final int target;
  final List<SetScore> sets;
  final String recordedBy;

  /// Null until the server stamps it.
  final DateTime? createdAt;
  final String? stakeId;

  List<String> get players => [...teamA, ...teamB];
}
