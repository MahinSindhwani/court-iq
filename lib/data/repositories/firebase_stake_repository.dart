import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/stake.dart';
import '../services/firestore_service.dart';
import 'stake_repository.dart';

class FirebaseStakeRepository implements StakeRepository {
  FirebaseStakeRepository(this._service);

  final FirestoreService _service;

  String _stakes(String groupId) => 'groups/$groupId/stakes';

  @override
  Stream<List<Stake>> watchStakes(String groupId) => _service
      .watchCollection(_stakes(groupId))
      .map((maps) => maps.map(_toStake).toList())
      .handleError(
        (Object _) => throw const StakeException("Couldn't load the stakes."),
      );

  @override
  Future<void> addStake(String groupId, Stake stake) async {
    try {
      await _service.setDocument(
        '${_stakes(groupId)}/${_service.newId(_stakes(groupId))}',
        {
          'sessionId': stake.sessionId,
          'item': stake.item,
          'teamA': stake.teamA,
          'teamB': stake.teamB,
          'acceptedBy': stake.acceptedBy,
          'createdBy': stake.createdBy,
          'createdAt': null,
          'paid': false,
          'matchId': null,
        },
        serverTime: ['createdAt'],
      );
    } catch (_) {
      throw const StakeException("Couldn't add the stake. Please try again.");
    }
  }

  @override
  Future<void> removeStake(String groupId, String stakeId) async {
    try {
      await _service.deleteDocument('${_stakes(groupId)}/$stakeId');
    } catch (_) {
      throw const StakeException(
        "Couldn't remove the stake. Please try again.",
      );
    }
  }

  @override
  Future<void> markPaid(String groupId, String stakeId) async {
    try {
      await _service.updateDocument('${_stakes(groupId)}/$stakeId', {
        'paid': true,
      });
    } catch (_) {
      throw const StakeException("Couldn't mark it paid. Please try again.");
    }
  }

  Stake _toStake(Map<String, dynamic> map) => Stake(
    id: map['id'] as String,
    sessionId: map['sessionId'] as String,
    item: map['item'] as String,
    teamA: List<String>.from(map['teamA'] as List),
    teamB: List<String>.from(map['teamB'] as List),
    acceptedBy: List<String>.from(map['acceptedBy'] as List),
    createdBy: map['createdBy'] as String,
    createdAt: map['createdAt'] as DateTime?,
    paid: map['paid'] as bool,
    matchId: map['matchId'] as String?,
  );
}

final stakeRepositoryProvider = Provider<StakeRepository>(
  (ref) => FirebaseStakeRepository(ref.watch(firestoreServiceProvider)),
);
