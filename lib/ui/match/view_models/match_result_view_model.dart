import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/firebase_match_repository.dart';
import '../../../data/repositories/match_repository.dart';
import '../../../domain/models/match.dart';
import '../../../domain/models/match_result.dart';
import '../../../domain/models/match_type.dart';
import '../../../domain/models/player_rating.dart';
import '../../../domain/models/stake.dart';
import '../../auth/view_models/auth_state_view_model.dart';
import '../../groups/view_models/group_view_model.dart';
import '../../ranks/view_models/ratings_view_model.dart';
import '../../record/view_models/record_match_view_model.dart';
import '../../session/view_models/session_view_model.dart';
import '../../stakes/view_models/stakes_view_model.dart';

const editWindow = Duration(minutes: 5);

/// The recorder can edit or delete while the match is under 5 minutes old.
/// A match still waiting for its server time was only just saved.
bool canEdit(DateTime? createdAt, DateTime now) =>
    createdAt == null || now.difference(createdAt) < editWindow;

/// "Edit score (4:32)", rounded up so it never shows 0:00 while editing
/// still works.
String editLabel(DateTime? createdAt, DateTime now) {
  final left = createdAt == null
      ? editWindow
      : editWindow - now.difference(createdAt);
  final seconds = (left.inMilliseconds / 1000).ceil().clamp(
    0,
    editWindow.inSeconds,
  );
  return 'Edit score (${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')})';
}

typedef MatchKey = ({String groupId, String matchId});

/// The time now, once a second, for the edit countdown.
final clockProvider = StreamProvider.autoDispose<DateTime>((ref) async* {
  yield DateTime.now();
  yield* Stream.periodic(const Duration(seconds: 1), (_) => DateTime.now());
});

/// A player on the result, with their rating after this match.
class ResultPlayer {
  const ResultPlayer({
    required this.name,
    required this.rating,
    required this.change,
  });

  final String name;

  /// "1012"
  final String rating;

  /// The rating change from this match, rounded: 9 or −9.
  final int change;
}

class SetLine {
  const SetLine({
    required this.label,
    required this.a,
    required this.b,
    required this.aWon,
  });

  /// "SET 1"
  final String label;
  final String a;
  final String b;
  final bool aWon;
}

/// Everything the Match result screen shows, ready to display.
class MatchResultView {
  const MatchResultView({
    required this.title,
    required this.subtitle,
    required this.draw,
    required this.playersA,
    required this.playersB,
    required this.sets,
    required this.createdAt,
    required this.isRecorder,
    required this.isAdmin,
    this.stake,
  });

  /// "Priya + Dev won" or "Draw"
  final String title;

  /// "Doubles · to 21 · Sets won 2–1"
  final String subtitle;
  final bool draw;

  /// Full names for the team cards.
  final List<ResultPlayer> playersA;
  final List<ResultPlayer> playersB;
  final List<SetLine> sets;
  final DateTime? createdAt;
  final bool isRecorder;
  final bool isAdmin;

  /// Who owes whom, when the match was played for a stake.
  final StakeBanner? stake;
}

/// The match, or null once it has been deleted.
final matchResultViewProvider = FutureProvider.autoDispose
    .family<MatchResultView?, MatchKey>((ref, key) async {
      final matches = await ref.watch(matchesProvider(key.groupId).future);
      final group = await ref.watch(groupProvider(key.groupId).future);
      final members = await ref.watch(membersProvider(key.groupId).future);
      final ratings = await ref.watch(ratingsProvider(key.groupId).future);
      final stakes = await ref.watch(stakesProvider(key.groupId).future);
      final uid = ref.watch(authStateProvider).value?.uid ?? '';
      final match = matches.where((m) => m.id == key.matchId).firstOrNull;
      if (match == null) return null;
      return matchResultView(
        match,
        {for (final member in members) member.uid: member.name},
        ratings: ratings[match.type] ?? const {},
        uid: uid,
        isAdmin: group.adminId == uid,
        stake: stakes.where((stake) => stake.id == match.stakeId).firstOrNull,
      );
    });

MatchResultView matchResultView(
  Match match,
  Map<String, String> names, {
  Map<String, PlayerRating> ratings = const {},
  required String uid,
  required bool isAdmin,
  Stake? stake,
}) {
  final full = matchNames(match, names);
  ResultPlayer player(String uid) {
    final point = ratings[uid]?.history
        .where((point) => point.matchId == match.id)
        .firstOrNull;
    return ResultPlayer(
      name: full[uid]!,
      rating: (point?.rating ?? startingRating).round().toString(),
      change: point?.change.round() ?? 0,
    );
  }

  final short = shortNames(full);
  final nameA = teamName(match.teamA, short);
  final nameB = teamName(match.teamB, short);
  final result = matchResult(match.sets);
  final wonA = match.sets.where((set) => set.a > set.b).length;
  final wonB = match.sets.length - wonA;
  final type = match.type == MatchType.singles ? 'Singles' : 'Doubles';
  return MatchResultView(
    title: switch (result) {
      MatchResult.teamA => '$nameA won',
      MatchResult.teamB => '$nameB won',
      MatchResult.draw => 'Draw',
    },
    subtitle:
        '$type · to ${match.target} · '
        'Sets won ${max(wonA, wonB)}–${min(wonA, wonB)}',
    draw: result == MatchResult.draw,
    playersA: [for (final uid in match.teamA) player(uid)],
    playersB: [for (final uid in match.teamB) player(uid)],
    sets: [
      for (final (index, set) in match.sets.indexed)
        SetLine(
          label: 'SET ${index + 1}',
          a: '${set.a}',
          b: '${set.b}',
          aWon: set.a > set.b,
        ),
    ],
    createdAt: match.createdAt,
    isRecorder: match.recordedBy == uid,
    isAdmin: isAdmin,
    stake: stakeBanner(stake, match, names),
  );
}

/// What the buttons offer right now.
class MatchActions {
  const MatchActions({this.editLabel, this.canDelete = false});

  /// "Edit score (4:32)" while the recorder can edit, otherwise null.
  final String? editLabel;

  /// The admin at any time, or the recorder while they can edit.
  final bool canDelete;
}

// Kept apart from the view so the countdown ticking every second does not
// reload the whole screen.
final matchActionsProvider = Provider.autoDispose
    .family<MatchActions, MatchKey>((ref, key) {
      final view = ref.watch(matchResultViewProvider(key)).value;
      if (view == null) return const MatchActions();
      final now = view.isRecorder
          ? ref.watch(clockProvider).value ?? DateTime.now()
          : DateTime.now();
      final edit = view.isRecorder && canEdit(view.createdAt, now);
      return MatchActions(
        editLabel: edit ? editLabel(view.createdAt, now) : null,
        canDelete: view.isAdmin || edit,
      );
    });

/// The delete command for one match.
class MatchResultViewModel extends AsyncNotifier<void> {
  MatchResultViewModel(this.key);

  final MatchKey key;

  @override
  Future<void> build() async {}

  /// The server refuses the recorder after 5 minutes, which the phone's
  /// clock can get slightly wrong.
  Future<bool> delete({required bool isAdmin}) => _run(() async {
    try {
      await ref
          .read(matchRepositoryProvider)
          .deleteMatch(key.groupId, key.matchId);
    } on MatchException {
      if (isAdmin) rethrow;
      throw const MatchException(
        "Couldn't delete the match. The 5 minutes may be up.",
      );
    }
  });

  Future<bool> _run(Future<void> Function() command) async {
    state = const AsyncLoading();
    try {
      await command();
      if (!ref.mounted) return true;
      state = const AsyncData(null);
      return true;
    } catch (error, stackTrace) {
      if (!ref.mounted) return false;
      state = AsyncError(error, stackTrace);
      return false;
    }
  }
}

final matchResultViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<MatchResultViewModel, void, MatchKey>(MatchResultViewModel.new);
