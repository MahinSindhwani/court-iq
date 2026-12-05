import '../../domain/models/match.dart';
import '../../domain/models/set_score.dart';

/// A short match error for the user.
class MatchException implements Exception {
  const MatchException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class MatchRepository {
  /// Every match in the group, oldest first.
  Stream<List<Match>> watchMatches(String groupId);

  /// Saves [match] with a new id and the server time.
  Future<void> addMatch(String groupId, Match match);

  /// Changes only the score: the points per set and the sets.
  Future<void> updateScore(
    String groupId,
    String matchId, {
    required int target,
    required List<SetScore> sets,
  });

  Future<void> deleteMatch(String groupId, String matchId);
}

class FakeMatchRepository implements MatchRepository {
  final matches = <String, List<Match>>{};
  var _nextId = 0;

  @override
  Stream<List<Match>> watchMatches(String groupId) =>
      Stream.value(matches[groupId] ?? const []);

  @override
  Future<void> addMatch(String groupId, Match match) async {
    (matches[groupId] ??= []).add(
      Match(
        id: 'match${_nextId++}',
        sessionId: match.sessionId,
        type: match.type,
        teamA: match.teamA,
        teamB: match.teamB,
        names: match.names,
        target: match.target,
        sets: match.sets,
        recordedBy: match.recordedBy,
        createdAt: DateTime(2026, 11, 26, 20),
        stakeId: match.stakeId,
      ),
    );
  }

  @override
  Future<void> updateScore(
    String groupId,
    String matchId, {
    required int target,
    required List<SetScore> sets,
  }) async {
    final list = matches[groupId] ?? [];
    final index = list.indexWhere((match) => match.id == matchId);
    if (index < 0) throw const MatchException('This match was deleted.');
    final match = list[index];
    list[index] = Match(
      id: match.id,
      sessionId: match.sessionId,
      type: match.type,
      teamA: match.teamA,
      teamB: match.teamB,
      names: match.names,
      target: target,
      sets: sets,
      recordedBy: match.recordedBy,
      createdAt: match.createdAt,
      stakeId: match.stakeId,
    );
  }

  @override
  Future<void> deleteMatch(String groupId, String matchId) async =>
      matches[groupId]?.removeWhere((match) => match.id == matchId);
}
