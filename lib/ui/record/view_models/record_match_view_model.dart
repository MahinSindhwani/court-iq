import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/firebase_match_repository.dart';
import '../../../domain/models/match.dart';
import '../../../domain/models/match_result.dart';
import '../../../domain/models/match_type.dart';
import '../../../domain/models/set_score.dart';
import '../../auth/view_models/auth_state_view_model.dart';
import '../../session/view_models/session_view_model.dart';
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
  });

  final MatchType type;
  final List<String> teamA;
  final List<String> teamB;
  final Map<String, String> names;
  final int target;
  final List<SetScore> sets;
  final bool saving;
  final String? error;

  String team(List<String> uids) =>
      uids.map((uid) => names[uid] ?? 'Unknown').join(' + ');
  String get nameA => team(teamA);
  String get nameB => team(teamB);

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
  }) => RecordMatch(
    type: type,
    teamA: teamA,
    teamB: teamB,
    names: names,
    target: target ?? this.target,
    sets: sets ?? this.sets,
    saving: saving ?? this.saving,
    error: error == null ? this.error : error(),
  );
}

/// The match being recorded from the team maker's teams. Null when there are
/// no teams to record.
class RecordMatchViewModel extends Notifier<RecordMatch?> {
  RecordMatchViewModel(this.groupId);

  final String groupId;

  @override
  RecordMatch? build() {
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

  void _update(RecordMatch Function(RecordMatch match) change) {
    final match = state;
    if (match == null || match.saving) return;
    state = change(match).copyWith(error: () => null);
  }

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

  /// Saves the match. Returns true when it was saved.
  Future<bool> save() async {
    final match = state;
    if (match == null || !match.canSave) return false;
    // The Record match screen keeps the session and the user loaded.
    final sessionId = ref.read(openSessionProvider(groupId)).value?.id;
    final uid = ref.read(authStateProvider).value?.uid;
    if (sessionId == null || uid == null) {
      state = match.copyWith(error: () => 'The session has ended.');
      return false;
    }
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
}

final recordMatchViewModelProvider = NotifierProvider.autoDispose
    .family<RecordMatchViewModel, RecordMatch?, String>(
      RecordMatchViewModel.new,
    );
