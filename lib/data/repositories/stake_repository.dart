import '../../domain/models/stake.dart';

/// A short stake error for the user.
class StakeException implements Exception {
  const StakeException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class StakeRepository {
  /// Every stake in the group.
  Stream<List<Stake>> watchStakes(String groupId);

  /// Saves [stake] with a new id and the server time.
  Future<void> addStake(String groupId, Stake stake);

  Future<void> removeStake(String groupId, String stakeId);

  /// A winner of the stake's match marks it paid.
  Future<void> markPaid(String groupId, String stakeId);
}

class FakeStakeRepository implements StakeRepository {
  final stakes = <String, List<Stake>>{};
  var _nextId = 0;

  @override
  Stream<List<Stake>> watchStakes(String groupId) =>
      Stream.value(stakes[groupId] ?? const []);

  @override
  Future<void> addStake(String groupId, Stake stake) async {
    (stakes[groupId] ??= []).add(
      Stake(
        id: 'stake${_nextId++}',
        sessionId: stake.sessionId,
        item: stake.item,
        teamA: stake.teamA,
        teamB: stake.teamB,
        acceptedBy: stake.acceptedBy,
        createdBy: stake.createdBy,
        createdAt: DateTime(2026, 11, 26, 20),
      ),
    );
  }

  @override
  Future<void> removeStake(String groupId, String stakeId) async =>
      stakes[groupId]?.removeWhere((stake) => stake.id == stakeId);

  @override
  Future<void> markPaid(String groupId, String stakeId) async {
    final list = stakes[groupId] ?? [];
    final index = list.indexWhere((stake) => stake.id == stakeId);
    if (index < 0) throw const StakeException('This stake was removed.');
    final stake = list[index];
    list[index] = Stake(
      id: stake.id,
      sessionId: stake.sessionId,
      item: stake.item,
      teamA: stake.teamA,
      teamB: stake.teamB,
      acceptedBy: stake.acceptedBy,
      createdBy: stake.createdBy,
      createdAt: stake.createdAt,
      paid: true,
      matchId: stake.matchId,
    );
  }
}
