import '../../domain/models/match.dart';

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
      ),
    );
  }
}
