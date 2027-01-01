import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/firebase_match_repository.dart';
import '../../../data/repositories/firebase_session_repository.dart';
import '../../../data/repositories/session_repository.dart';
import '../../../domain/models/match.dart';
import '../../../domain/models/match_result.dart';
import '../../../domain/models/match_type.dart';
import '../../../domain/models/player_rating.dart';
import '../../../domain/models/member.dart';
import '../../../domain/models/session.dart';
import '../../auth/view_models/auth_state_view_model.dart';
import '../../core/keep_data.dart';
import '../../core/player_avatar.dart';
import '../../groups/view_models/group_view_model.dart';
import '../../ranks/view_models/ratings_view_model.dart';
import '../../record/view_models/record_match_view_model.dart';

/// The group's open session, live, or null when none is open.
final openSessionProvider = StreamProvider.autoDispose.family<Session?, String>(
  (ref, groupId) {
    ref.watch(authStateProvider);
    return ref.keepData(
      ref.watch(sessionRepositoryProvider).watchOpenSession(groupId),
    );
  },
);

/// Every match in the group, live, oldest first.
final matchesProvider = StreamProvider.autoDispose.family<List<Match>, String>((
  ref,
  groupId,
) {
  ref.watch(authStateProvider);
  return ref.keepData(ref.watch(matchRepositoryProvider).watchMatches(groupId));
});

class SessionPlayer {
  const SessionPlayer({
    required this.uid,
    required this.name,
    required this.isMe,
    required this.onBreak,
    required this.rankLine,
    required this.breakAction,
    required this.checkOutAction,
  });

  final String uid;
  final String name;
  final bool isMe;
  final bool onBreak;
  final String rankLine;

  /// The break option in the player's sheet. Null for yourself, since the
  /// main button already handles your own break.
  final String? breakAction;
  final String checkOutAction;
}

/// One of today's matches, ready to show.
/// One match, ready for the scoreboard: each team with its points per set.
class MatchLine {
  const MatchLine({
    required this.id,
    required this.top,
    required this.bottom,
    required this.topScores,
    required this.bottomScores,
    required this.topWon,
    required this.bottomWon,
    this.change,
  });

  final String id;

  /// "Priya S. + Dev K."
  final String top;
  final String bottom;

  /// One entry per set, like ["21", "19"].
  final List<String> topScores;
  final List<String> bottomScores;

  /// Both false for a draw.
  final bool topWon;
  final bool bottomWon;

  /// A player's rating change, on their profile.
  final int? change;
}

class Friend {
  const Friend({required this.uid, required this.name});

  final String uid;
  final String name;
}

/// Everything the Session screen shows, ready to display.
class SessionView {
  const SessionView({
    required this.isOpen,
    required this.sessionId,
    required this.today,
    required this.matchLines,
    required this.status,
    required this.players,
    required this.friends,
    required this.meCheckedIn,
    required this.meOnBreak,
  });

  final bool isOpen;
  final String sessionId;

  /// Today's matches, oldest first, for the team maker's rotation.
  final List<Match> today;
  final List<MatchLine> matchLines;
  final String status;
  final List<SessionPlayer> players;

  /// Members who are not checked in, for "+ Check in a friend".
  final List<Friend> friends;
  final bool meCheckedIn;
  final bool meOnBreak;
}

final sessionViewProvider = FutureProvider.autoDispose
    .family<SessionView, String>((ref, groupId) async {
      final session = await ref.watch(openSessionProvider(groupId).future);
      final members = await ref.watch(membersProvider(groupId).future);
      final matches = await ref.watch(matchesProvider(groupId).future);
      final ratings = await ref.watch(ratingsProvider(groupId).future);
      final uid = ref.watch(authStateProvider).value?.uid ?? '';
      return sessionView(
        session,
        members,
        uid,
        matches: matches,
        ratings: ratings,
      );
    });

SessionView sessionView(
  Session? session,
  List<Member> members,
  String uid, {
  List<Match> matches = const [],
  Ratings ratings = const {},
}) {
  if (session == null) {
    return const SessionView(
      isOpen: false,
      sessionId: '',
      today: [],
      matchLines: [],
      status: '',
      players: [],
      friends: [],
      meCheckedIn: false,
      meOnBreak: false,
    );
  }
  final names = {for (final member in members) member.uid: member.name};
  // A player removed from the group can still be in the session's list.
  final players = [
    for (final id in session.checkedIn)
      if (names.containsKey(id))
        _player(
          id,
          names[id]!,
          id == uid,
          session.onBreak.contains(id),
          rankLine(
            ratings[MatchType.singles]?[id],
            ratings[MatchType.doubles]?[id],
          ),
        ),
  ];
  final friends = [
    for (final member in members)
      if (!session.checkedIn.contains(member.uid))
        Friend(uid: member.uid, name: member.name),
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  final today = [
    for (final match in matches)
      if (match.sessionId == session.id) match,
  ];
  return SessionView(
    isOpen: true,
    sessionId: session.id,
    today: today,
    matchLines: [for (final match in today) matchLine(match, names)],
    status: '${formatDay(session.startedAt)} · ${players.length} checked in',
    players: players,
    friends: friends,
    meCheckedIn: session.checkedIn.contains(uid),
    meOnBreak: session.onBreak.contains(uid),
  );
}

/// Each player's name. Current names first, so a renamed player shows their
/// new name; a player who left keeps the name saved on the match.
Map<String, String> matchNames(Match match, Map<String, String> names) => {
  for (final uid in match.players)
    uid: names[uid] ?? match.names[uid] ?? 'Unknown',
};

/// "Priya S.": first name and last initial, so teams fit on one line. A
/// one-word name stays as it is.
String shortName(String name) {
  final words = nameWords(name);
  return words.length < 2
      ? words.firstOrNull ?? name
      : '${words.first} ${words.last.characters.first}.';
}

Map<String, String> shortNames(Map<String, String> names) =>
    names.map((uid, name) => MapEntry(uid, shortName(name)));

/// "Priya + Dev"
String teamName(List<String> uids, Map<String, String> names) =>
    uids.map((uid) => names[uid] ?? 'Unknown').join(' + ');

/// Team A on top, unless [onTop] (a profile's player) is on team B.
MatchLine matchLine(
  Match match,
  Map<String, String> names, {
  String? onTop,
  int? change,
}) {
  final short = shortNames(matchNames(match, names));
  final result = matchResult(match.sets);
  final aOnTop = onTop == null || match.teamA.contains(onTop);
  final scoresA = [for (final set in match.sets) '${set.a}'];
  final scoresB = [for (final set in match.sets) '${set.b}'];
  return MatchLine(
    id: match.id,
    top: teamName(aOnTop ? match.teamA : match.teamB, short),
    bottom: teamName(aOnTop ? match.teamB : match.teamA, short),
    topScores: aOnTop ? scoresA : scoresB,
    bottomScores: aOnTop ? scoresB : scoresA,
    topWon: result == (aOnTop ? MatchResult.teamA : MatchResult.teamB),
    bottomWon: result == (aOnTop ? MatchResult.teamB : MatchResult.teamA),
    change: change,
  );
}

// Actions for a friend name them, so it is clear you act for someone else.
SessionPlayer _player(
  String id,
  String name,
  bool isMe,
  bool onBreak,
  String rankLine,
) => SessionPlayer(
  uid: id,
  name: name,
  isMe: isMe,
  onBreak: onBreak,
  rankLine: rankLine,
  breakAction: isMe
      ? null
      : onBreak
      ? 'Bring $name back from break'
      : 'Put $name on a break',
  checkOutAction: isMe ? 'Check out' : 'Check $name out',
);

/// The better of a player's two ranks, or "Unranked" until either mode is
/// ranked. The profile shows the details for each mode.
String rankLine(PlayerRating? singles, PlayerRating? doubles) {
  final ratings = [
    for (final rating in [singles, doubles])
      if (rating != null && !rating.unranked) rating.rating,
  ];
  if (ratings.isEmpty) return 'Unranked';
  return rankFor(ratings.reduce(max)).label;
}

/// Start, end, check-in and break commands for one group's session.
class SessionViewModel extends AsyncNotifier<void> {
  SessionViewModel(this.groupId);

  final String groupId;

  @override
  Future<void> build() async {}

  SessionRepository get _sessions => ref.read(sessionRepositoryProvider);

  // The Session screen watches the open session and the user, so both are
  // loaded whenever a command runs.
  Session? get _open => ref.read(openSessionProvider(groupId)).value;
  String get _uid => ref.read(authStateProvider).value!.uid;

  Future<void> start() => _run(() async {
    if (_open != null) {
      throw const SessionException('A session is already open.');
    }
    await _sessions.startSession(groupId, _uid);
  });

  Future<void> end() =>
      _run(() => _sessions.endSession(groupId, _requireOpen().id));

  Future<void> checkIn(String uid) =>
      _run(() => _sessions.checkIn(groupId, _requireOpen().id, uid));

  Future<void> checkOut(String uid) =>
      _run(() => _sessions.checkOut(groupId, _requireOpen().id, uid));

  Future<void> setBreak(String uid, {required bool onBreak}) => _run(
    () => _sessions.setBreak(groupId, _requireOpen().id, uid, onBreak: onBreak),
  );

  Session _requireOpen() =>
      _open ?? (throw const SessionException('No session is open.'));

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

final sessionViewModelProvider = AsyncNotifierProvider.autoDispose
    .family<SessionViewModel, void, String>(SessionViewModel.new);

const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// A date as "Thu, Nov 26".
String formatDay(DateTime date) =>
    '${_weekdays[date.weekday - 1]}, ${_months[date.month - 1]} ${date.day}';
