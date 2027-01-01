import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/firebase_stake_repository.dart';
import '../../../data/repositories/stake_repository.dart';
import '../../../domain/models/match.dart';
import '../../../domain/models/match_result.dart';
import '../../../domain/models/session.dart';
import '../../../domain/models/stake.dart';
import '../../auth/view_models/auth_state_view_model.dart';
import '../../core/keep_data.dart';
import '../../groups/view_models/group_view_model.dart';
import '../../ranks/view_models/ratings_view_model.dart';
import '../../record/view_models/record_match_view_model.dart';
import '../../session/view_models/session_view_model.dart';

/// Every stake in the group, live.
final stakesProvider = StreamProvider.autoDispose.family<List<Stake>, String>((
  ref,
  groupId,
) {
  ref.watch(authStateProvider);
  return ref.keepData(ref.watch(stakeRepositoryProvider).watchStakes(groupId));
});

const maxStakeItem = 40;

String? stakeItemError(String item) {
  final trimmed = item.trim();
  if (trimmed.isEmpty) return "Say what's at stake.";
  if (trimmed.length > maxStakeItem) {
    return 'Keep it to $maxStakeItem characters.';
  }
  return null;
}

/// "Priya S., Dev K., Mahin S. and Arjun S."
String everyone(List<String> names) {
  final short = [for (final name in names) shortName(name)];
  return short.length == 1
      ? short.first
      : '${short.take(short.length - 1).join(', ')} and ${short.last}';
}

/// "1 protein bar", or "1 protein bar each" in doubles, where each loser
/// owes one.
String stakeLabel(Stake stake) =>
    stake.teamA.length == 1 ? stake.item : '${stake.item} each';

enum StakeState {
  /// Not played yet, while its session is open.
  waiting,

  /// The losers owe the winners.
  owed,
  paid,

  /// A draw, or its session ended without a match for it.
  cancelled,
}

class StakeStatus {
  const StakeStatus({
    required this.state,
    this.match,
    this.winners = const [],
    this.losers = const [],
  });

  final StakeState state;

  /// The match played for it, or null.
  final Match? match;
  final List<String> winners;
  final List<String> losers;
}

/// Worked out from its match, like ratings. A deleted match leaves the stake
/// without one, which cancels it once the session ends.
StakeStatus stakeStatus(
  Stake stake,
  List<Match> matches, {
  required bool sessionOpen,
}) {
  final match = matches.where((m) => m.id == stake.matchId).firstOrNull;
  if (match == null) {
    return StakeStatus(
      state: sessionOpen ? StakeState.waiting : StakeState.cancelled,
    );
  }
  final result = matchResult(match.sets);
  if (result == MatchResult.draw) {
    return StakeStatus(state: StakeState.cancelled, match: match);
  }
  final aWon = result == MatchResult.teamA;
  return StakeStatus(
    state: stake.paid ? StakeState.paid : StakeState.owed,
    match: match,
    winners: aWon ? match.teamA : match.teamB,
    losers: aWon ? match.teamB : match.teamA,
  );
}

/// The stake for exactly these teams in this session that no match has
/// used yet.
Stake? stakeForTeams(
  List<Stake> stakes,
  String sessionId,
  List<String> teamA,
  List<String> teamB,
) {
  return stakes
      .where(
        (stake) =>
            stake.sessionId == sessionId &&
            stake.matchId == null &&
            listEquals(stake.teamA, teamA) &&
            listEquals(stake.teamB, teamB),
      )
      .firstOrNull;
}

/// The stake on the Team maker and Record match.
class StakeCard {
  const StakeCard({
    required this.id,
    required this.label,
    required this.note,
    required this.canRemove,
  });

  final String id;

  /// "Stake: 1 protein bar each"
  final String label;

  /// "Losers owe the winners. Added by Mahin S."
  final String note;
  final bool canRemove;
}

typedef TeamsKey = ({String groupId, String teams});

/// One string for two teams, so they can key a provider: "a1,a2|b1,b2".
String teamsKey(List<String> teamA, List<String> teamB) =>
    '${teamA.join(',')}|${teamB.join(',')}';

/// The stake for these teams in the open session, or null.
final teamStakeProvider = FutureProvider.autoDispose
    .family<StakeCard?, TeamsKey>((ref, key) async {
      final session = await ref.watch(openSessionProvider(key.groupId).future);
      if (session == null) return null;
      final stakes = await ref.watch(stakesProvider(key.groupId).future);
      final members = await ref.watch(membersProvider(key.groupId).future);
      final [teamA, teamB] = [
        for (final team in key.teams.split('|')) team.split(','),
      ];
      final stake = stakeForTeams(stakes, session.id, teamA, teamB);
      if (stake == null) return null;
      final names = {for (final member in members) member.uid: member.name};
      return StakeCard(
        id: stake.id,
        label: 'Stake: ${stakeLabel(stake)}',
        note:
            'Losers owe the winners. Added by '
            '${shortName(names[stake.createdBy] ?? 'Unknown')}.',
        canRemove: stake.createdBy == ref.watch(authStateProvider).value?.uid,
      );
    });

/// The stake line on Match result.
class StakeBanner {
  const StakeBanner({required this.title, required this.detail});

  /// "Priya S. + Dev K. owe Mahin S. + Arjun S." or "Draw · stake cancelled"
  final String title;

  /// "1 protein bar each"
  final String detail;
}

StakeBanner? stakeBanner(Stake? stake, Match match, Map<String, String> names) {
  if (stake == null) return null;
  final short = shortNames(matchNames(match, names));
  final status = stakeStatus(stake, [match], sessionOpen: true);
  if (status.state == StakeState.waiting) return null;
  return switch (status.state) {
    StakeState.owed => StakeBanner(
      title:
          '${teamName(status.losers, short)} '
          '${status.losers.length == 1 ? 'owes' : 'owe'} '
          '${teamName(status.winners, short)}',
      detail: stakeLabel(stake),
    ),
    StakeState.paid => StakeBanner(
      title: '${teamName(status.losers, short)} paid',
      detail: stakeLabel(stake),
    ),
    _ => StakeBanner(
      title: 'Draw · stake cancelled',
      detail: stakeLabel(stake),
    ),
  };
}

/// One stake on the Stakes screen.
class StakeLine {
  const StakeLine({
    required this.id,
    required this.title,
    required this.detail,
  });

  final String id;

  /// "Your team owes Priya S. + Dev K."
  final String title;

  /// "1 protein bar each · Thu, Nov 26"
  final String detail;
}

class StakesView {
  const StakesView({
    required this.owe,
    required this.owed,
    required this.settled,
    required this.summary,
  });

  final List<StakeLine> owe;
  final List<StakeLine> owed;

  /// Paid and cancelled, newest first.
  final List<StakeLine> settled;

  /// "owe 1 · owed 2", or empty when nothing is open.
  final String summary;
}

const settledStakes = 10;

/// Your stakes: what you owe, what is owed to you and what is settled.
StakesView stakesView({
  required String uid,
  required List<Stake> stakes,
  required List<Match> matches,
  required List<Session> sessions,
  required Map<String, String> names,
}) {
  final open = {
    for (final session in sessions)
      if (session.open) session.id,
  };
  final owe = <StakeLine>[];
  final owed = <StakeLine>[];
  final settled = <(DateTime, StakeLine)>[];
  for (final stake in stakes) {
    if (!stake.players.contains(uid)) continue;
    final status = stakeStatus(
      stake,
      matches,
      sessionOpen: open.contains(stake.sessionId),
    );
    final match = status.match;
    final short = shortNames(match == null ? names : matchNames(match, names));
    final when = match?.createdAt ?? stake.createdAt;
    final detail = when == null
        ? stake.item
        : '${stake.item} · ${formatDay(when)}';

    // Each loser owes one winner, so you deal with either player on the
    // other team: "You owe Test 3. or Test 4."
    final iWon = status.winners.contains(uid);
    final others = [
      for (final other in iWon ? status.losers : status.winners)
        short[other] ?? 'Unknown',
    ].join(' or ');

    switch (status.state) {
      case StakeState.waiting:
        break;
      case StakeState.owed:
        if (iWon) {
          owed.add(
            StakeLine(id: stake.id, title: '$others owes you', detail: detail),
          );
        } else {
          owe.add(
            StakeLine(id: stake.id, title: 'You owe $others', detail: detail),
          );
        }
      case StakeState.paid:
        settled.add((
          when ?? DateTime(0),
          StakeLine(
            id: stake.id,
            title: iWon ? '$others paid you' : 'You paid $others',
            detail: detail,
          ),
        ));
      case StakeState.cancelled:
        settled.add((
          when ?? DateTime(0),
          StakeLine(
            id: stake.id,
            title: match == null
                ? 'Cancelled · not played'
                : 'Cancelled · draw',
            detail: detail,
          ),
        ));
    }
  }
  settled.sort((a, b) => b.$1.compareTo(a.$1));
  return StakesView(
    owe: owe,
    owed: owed,
    settled: [for (final (_, line) in settled.take(settledStakes)) line],
    summary: owe.isEmpty && owed.isEmpty
        ? ''
        : 'owe ${owe.length} · owed ${owed.length}',
  );
}

final stakesViewProvider = FutureProvider.autoDispose
    .family<StakesView, String>((ref, groupId) async {
      final stakes = await ref.watch(stakesProvider(groupId).future);
      final matches = await ref.watch(matchesProvider(groupId).future);
      final sessions = await ref.watch(sessionsProvider(groupId).future);
      final members = await ref.watch(membersProvider(groupId).future);
      return stakesView(
        uid: ref.watch(authStateProvider).value?.uid ?? '',
        stakes: stakes,
        matches: matches,
        sessions: sessions,
        names: {for (final member in members) member.uid: member.name},
      );
    });

/// Adds, removes and marks stakes paid in one group.
class StakeViewModel extends AsyncNotifier<void> {
  StakeViewModel(this.groupId);

  final String groupId;

  @override
  Future<void> build() async {}

  /// A stake on these teams that everyone in the match agreed to.
  Future<void> add(String item, List<String> teamA, List<String> teamB) =>
      _run(() async {
        final uid = ref.read(authStateProvider).value?.uid;
        final session = await ref.read(openSessionProvider(groupId).future);
        if (uid == null || session == null) {
          throw const StakeException('The session has ended.');
        }
        await ref
            .read(stakeRepositoryProvider)
            .addStake(
              groupId,
              Stake(
                id: '',
                sessionId: session.id,
                item: item.trim(),
                teamA: teamA,
                teamB: teamB,
                acceptedBy: [...teamA, ...teamB],
                createdBy: uid,
              ),
            );
      });

  Future<void> remove(String stakeId) => _run(
    () => ref.read(stakeRepositoryProvider).removeStake(groupId, stakeId),
  );

  Future<void> markPaid(String stakeId) =>
      _run(() => ref.read(stakeRepositoryProvider).markPaid(groupId, stakeId));

  Future<void> _run(Future<void> Function() command) async {
    state = const AsyncLoading();
    try {
      await command();
      if (!ref.mounted) return;
      state = const AsyncData(null);
    } catch (error, stackTrace) {
      if (!ref.mounted) return;
      state = AsyncError(error, stackTrace);
    }
  }
}

final stakeViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<StakeViewModel, void, String>(StakeViewModel.new);
