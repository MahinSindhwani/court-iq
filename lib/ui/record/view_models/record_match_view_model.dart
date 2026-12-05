import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/firebase_match_repository.dart';
import '../../../data/repositories/match_repository.dart';
import '../../../domain/models/match.dart';
import '../../../domain/models/match_result.dart';
import '../../../domain/models/match_type.dart';
import '../../../domain/models/set_score.dart';
import '../../auth/view_models/auth_state_view_model.dart';
import '../../session/view_models/session_view_model.dart';
import '../../stakes/view_models/stakes_view_model.dart';
import '../../teams/view_models/team_maker_view_model.dart';

const targets = [7, 11, 15, 21];
const maxSets = 5;

/// Highest score the steppers and the typed field allow.
const maxPoints = 99;

/// The winner reaches the target and leads by 2. From target − 1 all the
/// lead must be exactly 2, with no cap; otherwise the winner has exactly the
/// target.
bool isValidSet(int a, int b, int target) {
  final winner = max(a, b);
  final loser = min(a, b);
  if (loser < 0 || winner < target || winner - loser < 2) return false;
  return loser >= target - 1 ? winner - loser == 2 : winner == target;
}

/// More sets won wins; equal sets is a draw.
MatchResult matchResult(List<SetScore> sets) {
  final wonA = sets.where((set) => set.a > set.b).length;
  final wonB = sets.where((set) => set.b > set.a).length;
  if (wonA == wonB) return MatchResult.draw;
  return wonA > wonB ? MatchResult.teamA : MatchResult.teamB;
}

/// Why a set is not a finished, valid set yet, or null when it is.
String? setProblem(SetScore set, int target) {
  if (isValidSet(set.a, set.b, target)) return null;
  final winner = max(set.a, set.b);
  final loser = min(set.a, set.b);
  if (winner < target) return 'Not finished. A set is played to $target.';
  // From target − 1 all (deuce) the set goes on until one side leads by 2.
  if (loser >= target - 1) {
    return winner - loser < 2
        ? 'A set is won by 2 points.'
        : 'After deuce, a set ends at a 2-point lead.';
  }
  return 'A set ends at $target unless it goes to deuce.';
}

/// Everything the Record match screen shows and saves.
class RecordMatch {
  const RecordMatch({
    required this.type,
    required this.teamA,
    required this.teamB,
    required this.names,
    required this.target,
    required this.sets,
    this.saving = false,
    this.error,
    this.playForStake = true,
  });

  final MatchType type;
  final List<String> teamA;
  final List<String> teamB;
  final Map<String, String> names;
  final int target;
  final List<SetScore> sets;
  final bool saving;
  final String? error;

  /// Off when someone backed out of the stake on these teams.
  final bool playForStake;

  Map<String, String> get _short => shortNames(names);

  /// Each team's players by first name, one per line in the header.
  List<String> get playersA => [for (final uid in teamA) _short[uid]!];
  List<String> get playersB => [for (final uid in teamB) _short[uid]!];
  String get nameA => teamName(teamA, _short);
  String get nameB => teamName(teamB, _short);

  /// "Doubles · Priya + Dev vs Mahin + Arjun"
  String get title =>
      '${type == MatchType.singles ? 'Singles' : 'Doubles'} · $nameA vs $nameB';

  String? problem(int index) => setProblem(sets[index], target);

  /// Past the target but not a valid score. A set below the target is still
  /// being played, so it is not shown as wrong.
  bool wrong(int index) =>
      problem(index) != null && max(sets[index].a, sets[index].b) >= target;

  bool get canAddSet => sets.length < maxSets;
  bool get canRemoveSet => sets.length > 1;
  bool get canSave =>
      !saving && sets.indexed.every((entry) => problem(entry.$1) == null);

  List<SetScore> get _finished => [
    for (final set in sets)
      if (isValidSet(set.a, set.b, target)) set,
  ];

  /// "Mahin + Arjun lead", "All square" or "No sets finished yet".
  String get summary {
    if (_finished.isEmpty) return 'No sets finished yet';
    return switch (matchResult(_finished)) {
      MatchResult.teamA => '$nameA lead',
      MatchResult.teamB => '$nameB lead',
      MatchResult.draw => 'All square',
    };
  }

  /// The finished sets are level, shown with the draw icon.
  bool get allSquare =>
      _finished.isNotEmpty && matchResult(_finished) == MatchResult.draw;

  /// "Sets won 1–2 · tied sets is a draw"
  String get setsWon {
    final wonA = _finished.where((set) => set.a > set.b).length;
    final wonB = _finished.length - wonA;
    return 'Sets won $wonA–$wonB · tied sets is a draw';
  }

  RecordMatch copyWith({
    int? target,
    List<SetScore>? sets,
    bool? saving,
    String? Function()? error,
    bool? playForStake,
  }) => RecordMatch(
    type: type,
    teamA: teamA,
    teamB: teamB,
    names: names,
    target: target ?? this.target,
    sets: sets ?? this.sets,
    saving: saving ?? this.saving,
    error: error == null ? this.error : error(),
    playForStake: playForStake ?? this.playForStake,
  );
}

/// A new match when [matchId] is null, otherwise the saved match whose score
/// is being edited.
typedef RecordKey = ({String groupId, String? matchId});

/// The match being recorded from the team maker's teams, or a saved match
/// being edited. Null when there are no teams, or the match is gone.
class RecordMatchViewModel extends Notifier<RecordMatch?> {
  RecordMatchViewModel(this.key);

  final RecordKey key;

  String get groupId => key.groupId;

  @override
  RecordMatch? build() {
    if (key.matchId != null) return _saved(key.matchId!);
    // Read once: teams changing on the team maker must not reset the score.
    final teams = ref.read(teamMakerViewModelProvider(groupId));
    if (teams == null || !teams.enough) return null;
    return RecordMatch(
      type: teams.type,
      teamA: teams.teamA,
      teamB: teams.teamB,
      names: {
        for (final uid in [...teams.teamA, ...teams.teamB])
          uid: teams.name(uid),
      },
      target: 21,
      sets: const [SetScore(0, 0)],
    );
  }

  RecordMatch? _saved(String matchId) {
    // Rebuilt only when the matches first load, so a live change to the
    // match does not wipe the edit.
    ref.watch(matchesProvider(groupId).select((matches) => matches.hasValue));
    final match = ref
        .read(matchesProvider(groupId))
        .value
        ?.where((match) => match.id == matchId)
        .firstOrNull;
    if (match == null) return null;
    return RecordMatch(
      type: match.type,
      teamA: match.teamA,
      teamB: match.teamB,
      names: match.names,
      target: match.target,
      sets: match.sets,
    );
  }

  void _update(RecordMatch Function(RecordMatch match) change) {
    final match = state;
    if (match == null || match.saving) return;
    state = change(match).copyWith(error: () => null);
  }

  void setPlayForStake(bool play) =>
      _update((match) => match.copyWith(playForStake: play));

  void setTarget(int target) =>
      _update((match) => match.copyWith(target: target));

  /// Sets one side's points, kept between 0 and [maxPoints].
  void setPoints(int index, {required bool teamA, required int points}) =>
      _update((match) {
        final value = points.clamp(0, maxPoints);
        final set = match.sets[index];
        final sets = [...match.sets];
        sets[index] = teamA ? SetScore(value, set.b) : SetScore(set.a, value);
        return match.copyWith(sets: sets);
      });

  void addPoint(int index, {required bool teamA}) {
    final set = state?.sets[index];
    if (set == null) return;
    setPoints(index, teamA: teamA, points: (teamA ? set.a : set.b) + 1);
  }

  void removePoint(int index, {required bool teamA}) {
    final set = state?.sets[index];
    if (set == null) return;
    setPoints(index, teamA: teamA, points: (teamA ? set.a : set.b) - 1);
  }

  void addSet() => _update(
    (match) => match.canAddSet
        ? match.copyWith(sets: [...match.sets, const SetScore(0, 0)])
        : match,
  );

  void removeSet(int index) => _update(
    (match) => match.canRemoveSet
        ? match.copyWith(sets: [...match.sets]..removeAt(index))
        : match,
  );

  /// Saves the match, or the edited score. Returns true when it was saved.
  Future<bool> save() async {
    final match = state;
    if (match == null || !match.canSave) return false;
    if (key.matchId != null) return _saveScore(match, key.matchId!);
    // The Record match screen keeps the session and the user loaded.
    final session = ref.read(openSessionProvider(groupId)).value;
    final sessionId = session?.id;
    final uid = ref.read(authStateProvider).value?.uid;
    if (sessionId == null || uid == null) {
      state = match.copyWith(error: () => 'The session has ended.');
      return false;
    }
    // The rules only accept players who are checked in to the session.
    final away = [
      for (final player in [...match.teamA, ...match.teamB])
        if (!session!.checkedIn.contains(player)) player,
    ];
    if (away.isNotEmpty) {
      state = match.copyWith(
        error: () =>
            '${teamName(away, shortNames(match.names))} checked out. '
            'Check them in again to save.',
      );
      return false;
    }
    // The screen keeps the stake for these teams loaded.
    final stake = match.playForStake
        ? ref
              .read(
                teamStakeProvider((
                  groupId: groupId,
                  teams: teamsKey(match.teamA, match.teamB),
                )),
              )
              .value
        : null;
    state = match.copyWith(saving: true, error: () => null);
    try {
      await ref
          .read(matchRepositoryProvider)
          .addMatch(
            groupId,
            Match(
              id: '',
              sessionId: sessionId,
              type: match.type,
              teamA: match.teamA,
              teamB: match.teamB,
              names: match.names,
              target: match.target,
              sets: match.sets,
              recordedBy: uid,
              stakeId: stake?.id,
            ),
          );
      return true;
    } catch (error) {
      if (ref.mounted) {
        state = match.copyWith(error: () => error.toString());
      }
      return false;
    }
  }

  Future<bool> _saveScore(RecordMatch match, String matchId) async {
    state = match.copyWith(saving: true, error: () => null);
    try {
      await ref
          .read(matchRepositoryProvider)
          .updateScore(
            groupId,
            matchId,
            target: match.target,
            sets: match.sets,
          );
      return true;
    } on MatchException {
      // The server refuses edits after 5 minutes, which the phone's clock
      // can get slightly wrong.
      if (ref.mounted) {
        state = match.copyWith(
          error: () => "Couldn't save the changes. The 5 minutes may be up.",
        );
      }
      return false;
    }
  }
}

final recordMatchViewModelProvider = NotifierProvider.autoDispose
    .family<RecordMatchViewModel, RecordMatch?, RecordKey>(
      RecordMatchViewModel.new,
    );
