import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/models/match_type.dart';
import '../../groups/view_models/create_join_view_model.dart';
import '../../session/view_models/session_view_model.dart';

/// Every player's rating until ratings are calculated from matches.
const startingRating = 1000.0;

/// How far a split's gap may be from the fairest one and still count as fair.
const fairMargin = 25;

typedef Split = ({List<String> teamA, List<String> teamB, double gap});

/// The players for the next match, in order: whoever sat out the last match,
/// then whoever has played the fewest matches tonight, then at random.
List<String> pickPlayers(
  List<String> available,
  int count,
  Random random, {
  Set<String> satOutLast = const {},
  Map<String, int> matchesTonight = const {},
}) {
  final order = [...available]..shuffle(random);
  // The shuffled position breaks ties, since List.sort is not stable.
  final position = {for (final (index, uid) in order.indexed) uid: index};
  int satOut(String uid) => satOutLast.contains(uid) ? 0 : 1;
  order.sort((a, b) {
    final bySatOut = satOut(a) - satOut(b);
    if (bySatOut != 0) return bySatOut;
    final byMatches = (matchesTonight[a] ?? 0) - (matchesTonight[b] ?? 0);
    if (byMatches != 0) return byMatches;
    return position[a]! - position[b]!;
  });
  return order.take(count).toList();
}

/// Every way to split 2 or 4 players into two teams: 1 for singles, 3 for
/// doubles.
List<Split> allSplits(List<String> players, Map<String, double> ratings) {
  Split split(List<String> teamA, List<String> teamB) =>
      (teamA: teamA, teamB: teamB, gap: _gap(teamA, teamB, ratings));
  if (players.length == 2) {
    return [
      split([players[0]], [players[1]]),
    ];
  }
  // The first player's partner decides the split.
  return [
    for (var partner = 1; partner < players.length; partner++)
      split(
        [players[0], players[partner]],
        [
          for (final (index, uid) in players.indexed)
            if (index != 0 && index != partner) uid,
        ],
      ),
  ];
}

/// The splits whose gap is within [fairMargin] of the fairest one.
List<Split> fairSplits(List<String> players, Map<String, double> ratings) {
  final splits = allSplits(players, ratings);
  final smallest = splits.map((split) => split.gap).reduce(min);
  return [
    for (final split in splits)
      if (split.gap <= smallest + fairMargin) split,
  ];
}

/// A fair split at random, other than [avoid] when there is another.
Split pickSplit(List<Split> fair, Random random, {Split? avoid}) {
  final others = [
    for (final split in fair)
      if (avoid == null || !sameSplit(split, avoid)) split,
  ];
  final options = others.isEmpty ? fair : others;
  return options[random.nextInt(options.length)];
}

bool sameSplit(Split a, Split b) {
  bool same(List<String> x, List<String> y) =>
      x.length == y.length && x.toSet().containsAll(y);
  return (same(a.teamA, b.teamA) && same(a.teamB, b.teamB)) ||
      (same(a.teamA, b.teamB) && same(a.teamB, b.teamA));
}

/// Doubles when 4 can play, otherwise singles. There is no 2 vs 1.
MatchType suggestedType(int available) => available >= MatchType.doubles.players
    ? MatchType.doubles
    : MatchType.singles;

double _average(List<String> team, Map<String, double> ratings) =>
    team.map((uid) => ratings[uid] ?? startingRating).reduce((a, b) => a + b) /
    team.length;

double _gap(List<String> a, List<String> b, Map<String, double> ratings) =>
    (_average(a, ratings) - _average(b, ratings)).abs();

/// The proposed teams and everything the Team maker screen shows.
class TeamMaker {
  const TeamMaker({
    required this.type,
    required this.available,
    required this.teamA,
    required this.teamB,
    required this.sittingOut,
    required this.onBreak,
    required this.names,
    required this.ratings,
    this.satOutLast = const {},
    this.matchesTonight = const {},
    this.selected,
  });

  final MatchType type;

  /// Checked in and not on a break.
  final List<String> available;
  final List<String> teamA;
  final List<String> teamB;

  /// Available players who are not in a team. Tapping one swaps them in.
  final List<String> sittingOut;

  /// Names of the players on a break, who sit out too.
  final List<String> onBreak;
  final Map<String, String> names;
  final Map<String, double> ratings;

  /// Rotation: who sat out the last match, and matches played tonight.
  final Set<String> satOutLast;
  final Map<String, int> matchesTonight;
  final String? selected;

  bool get enough => available.length >= MatchType.singles.players;
  bool get canDoubles => available.length >= MatchType.doubles.players;

  List<String> get _playing => [...teamA, ...teamB];
  Split get _current =>
      (teamA: teamA, teamB: teamB, gap: _gap(teamA, teamB, ratings));

  /// Re-roll can bring in someone sitting out or pick another fair split.
  bool get canReroll =>
      enough &&
      (sittingOut.isNotEmpty || fairSplits(_playing, ratings).length > 1);

  /// A hand swap can leave the teams outside the fair range.
  bool get balanced =>
      fairSplits(_playing, ratings).any((split) => sameSplit(split, _current));

  String get balance =>
      '${balanced ? 'Balanced' : 'Uneven'} · gap of '
      '${_current.gap.round()} points';

  String averageA() => _average(teamA, ratings).round().toString();
  String averageB() => _average(teamB, ratings).round().toString();
  String name(String uid) => names[uid] ?? 'Unknown';
  String rating(String uid) =>
      (ratings[uid] ?? startingRating).round().toString();

  String get hint => selected == null
      ? ''
      : '${name(selected!)} is selected. Tap another player to swap them.';

  TeamMaker copyWith({
    List<String>? teamA,
    List<String>? teamB,
    List<String>? sittingOut,
    String? Function()? selected,
  }) => TeamMaker(
    type: type,
    available: available,
    teamA: teamA ?? this.teamA,
    teamB: teamB ?? this.teamB,
    sittingOut: sittingOut ?? this.sittingOut,
    onBreak: onBreak,
    names: names,
    ratings: ratings,
    satOutLast: satOutLast,
    matchesTonight: matchesTonight,
    selected: selected == null ? this.selected : selected(),
  );
}

/// Proposed teams for one group's session. Kept while you go on to record
/// the match, so Record match can read them.
class TeamMakerViewModel extends Notifier<TeamMaker?> {
  TeamMakerViewModel(this.groupId);

  final String groupId;

  Random get _random => ref.read(randomProvider);

  @override
  TeamMaker? build() {
    // New teams only when someone checks in, checks out, takes a break or
    // a match is saved; otherwise re-rolls and swaps are kept.
    ref.watch(
      sessionViewProvider(groupId).select((view) => _lineup(view.value)),
    );
    final view = ref.read(sessionViewProvider(groupId)).value;
    if (view == null) return null;
    final available = [
      for (final player in view.players)
        if (!player.onBreak) player.uid,
    ];
    final last = view.tonight.lastOrNull;
    return _make(
      type: suggestedType(available.length),
      available: available,
      onBreak: [
        for (final player in view.players)
          if (player.onBreak) player.name,
      ],
      names: {for (final player in view.players) player.uid: player.name},
      ratings: {for (final player in view.players) player.uid: startingRating},
      satOutLast: {
        if (last != null)
          for (final uid in available)
            if (!last.players.contains(uid)) uid,
      },
      matchesTonight: {
        for (final uid in available)
          uid: view.tonight
              .where((match) => match.players.contains(uid))
              .length,
      },
    );
  }

  static String? _lineup(SessionView? view) => view == null
      ? null
      : '${view.tonight.length};'
            '${view.players.map((p) => '${p.uid}:${p.name}:${p.onBreak}').join(',')}';

  TeamMaker _make({
    required MatchType type,
    required List<String> available,
    required List<String> onBreak,
    required Map<String, String> names,
    required Map<String, double> ratings,
    Set<String> satOutLast = const {},
    Map<String, int> matchesTonight = const {},
    Split? avoid,
  }) {
    final empty = TeamMaker(
      type: type,
      available: available,
      teamA: const [],
      teamB: const [],
      sittingOut: available,
      onBreak: onBreak,
      names: names,
      ratings: ratings,
      satOutLast: satOutLast,
      matchesTonight: matchesTonight,
    );
    if (!empty.enough) return empty;
    final playing = pickPlayers(
      available,
      type.players,
      _random,
      satOutLast: satOutLast,
      matchesTonight: matchesTonight,
    );
    final split = pickSplit(
      fairSplits(playing, ratings),
      _random,
      avoid: avoid,
    );
    return empty.copyWith(
      teamA: split.teamA,
      teamB: split.teamB,
      sittingOut: [
        for (final uid in available)
          if (!playing.contains(uid)) uid,
      ],
    );
  }

  void setType(MatchType type) {
    final teams = state;
    if (teams == null || teams.type == type) return;
    state = _make(
      type: type,
      available: teams.available,
      onBreak: teams.onBreak,
      names: teams.names,
      ratings: teams.ratings,
      satOutLast: teams.satOutLast,
      matchesTonight: teams.matchesTonight,
    );
  }

  /// New teams with the same rotation: someone sitting out may come in, or
  /// the same players get another fair split.
  void reroll() {
    final teams = state;
    if (teams == null || !teams.canReroll) return;
    // The draw is random, so a few tries find teams other than these.
    for (var tries = 0; tries < 10; tries++) {
      final next = _make(
        type: teams.type,
        available: teams.available,
        onBreak: teams.onBreak,
        names: teams.names,
        ratings: teams.ratings,
        satOutLast: teams.satOutLast,
        matchesTonight: teams.matchesTonight,
        avoid: teams._current,
      );
      if (!sameSplit(next._current, teams._current)) {
        state = next;
        return;
      }
    }
  }

  /// The first tap selects a player; tapping another swaps the two.
  void tap(String uid) {
    final teams = state;
    if (teams == null) return;
    final selected = teams.selected;
    if (selected == null || selected == uid) {
      state = teams.copyWith(selected: () => selected == uid ? null : uid);
      return;
    }
    List<String> swap(List<String> list) => [
      for (final player in list)
        player == selected
            ? uid
            : player == uid
            ? selected
            : player,
    ];
    state = teams.copyWith(
      teamA: swap(teams.teamA),
      teamB: swap(teams.teamB),
      sittingOut: swap(teams.sittingOut),
      selected: () => null,
    );
  }
}

final teamMakerViewModelProvider =
    NotifierProvider.family<TeamMakerViewModel, TeamMaker?, String>(
      TeamMakerViewModel.new,
    );
