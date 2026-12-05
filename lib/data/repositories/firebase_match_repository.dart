import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/match.dart';
import '../../domain/models/match_type.dart';
import '../../domain/models/set_score.dart';
import '../services/firestore_service.dart';
import 'match_repository.dart';

class FirebaseMatchRepository implements MatchRepository {
  FirebaseMatchRepository(this._service);

  final FirestoreService _service;

  String _matches(String groupId) => 'groups/$groupId/matches';

  @override
  Stream<List<Match>> watchMatches(String groupId) => _service
      .watchCollection(_matches(groupId))
      .map((maps) {
        final matches = maps.map(_toMatch).toList();
        // A match still waiting for its server time is the newest.
        final later = DateTime(9999);
        return matches..sort(
          (a, b) => (a.createdAt ?? later).compareTo(b.createdAt ?? later),
        );
      })
      .handleError(
        (Object _) => throw const MatchException("Couldn't load the matches."),
      );

  // A match played for a stake also points the stake at itself, in the
  // same batch, so the rules can let a stake have only one match.
  @override
  Future<void> addMatch(String groupId, Match match) async {
    final matchId = _service.newId(_matches(groupId));
    try {
      await _service.writeBatch(
        set: {
          '${_matches(groupId)}/$matchId': {
            'sessionId': match.sessionId,
            'type': match.type.name,
            'teamA': match.teamA,
            'teamB': match.teamB,
            'names': match.names,
            'target': match.target,
            'sets': [
              for (final set in match.sets) {'a': set.a, 'b': set.b},
            ],
            'recordedBy': match.recordedBy,
            'createdAt': null,
            'stakeId': match.stakeId,
          },
        },
        update: {
          if (match.stakeId != null)
            'groups/$groupId/stakes/${match.stakeId}': {'matchId': matchId},
        },
        serverTime: ['createdAt'],
      );
    } catch (_) {
      throw const MatchException("Couldn't save the match. Please try again.");
    }
  }

  @override
  Future<void> updateScore(
    String groupId,
    String matchId, {
    required int target,
    required List<SetScore> sets,
  }) async {
    try {
      await _service.updateDocument('${_matches(groupId)}/$matchId', {
        'target': target,
        'sets': [
          for (final set in sets) {'a': set.a, 'b': set.b},
        ],
      });
    } catch (_) {
      throw const MatchException(
        "Couldn't save the changes. Please try again.",
      );
    }
  }

  @override
  Future<void> deleteMatch(String groupId, String matchId) async {
    try {
      await _service.deleteDocument('${_matches(groupId)}/$matchId');
    } catch (_) {
      throw const MatchException(
        "Couldn't delete the match. Please try again.",
      );
    }
  }

  Match _toMatch(Map<String, dynamic> map) => Match(
    id: map['id'] as String,
    sessionId: map['sessionId'] as String,
    type: MatchType.values.byName(map['type'] as String),
    teamA: List<String>.from(map['teamA'] as List),
    teamB: List<String>.from(map['teamB'] as List),
    names: Map<String, String>.from(map['names'] as Map),
    target: map['target'] as int,
    sets: [
      for (final set in map['sets'] as List)
        SetScore((set as Map)['a'] as int, set['b'] as int),
    ],
    recordedBy: map['recordedBy'] as String,
    createdAt: map['createdAt'] as DateTime?,
    stakeId: map['stakeId'] as String?,
  );
}

final matchRepositoryProvider = Provider<MatchRepository>(
  (ref) => FirebaseMatchRepository(ref.watch(firestoreServiceProvider)),
);
