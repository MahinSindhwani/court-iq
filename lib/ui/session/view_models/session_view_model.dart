import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/firebase_session_repository.dart';
import '../../../data/repositories/session_repository.dart';
import '../../../domain/models/member.dart';
import '../../../domain/models/session.dart';
import '../../auth/view_models/auth_state_view_model.dart';
import '../../groups/view_models/group_view_model.dart';

/// The group's open session, live, or null when none is open.
final openSessionProvider = StreamProvider.autoDispose.family<Session?, String>(
  (ref, groupId) {
    ref.watch(authStateProvider);
    return ref.watch(sessionRepositoryProvider).watchOpenSession(groupId);
  },
);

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

class Friend {
  const Friend({required this.uid, required this.name});

  final String uid;
  final String name;
}

/// Everything the Session screen shows, ready to display.
class SessionView {
  const SessionView({
    required this.isOpen,
    required this.status,
    required this.players,
    required this.friends,
    required this.meCheckedIn,
    required this.meOnBreak,
  });

  final bool isOpen;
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
      final uid = ref.watch(authStateProvider).value?.uid ?? '';
      return sessionView(session, members, uid);
    });

SessionView sessionView(Session? session, List<Member> members, String uid) {
  if (session == null) {
    return const SessionView(
      isOpen: false,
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
        _player(id, names[id]!, id == uid, session.onBreak.contains(id)),
  ];
  final friends = [
    for (final member in members)
      if (!session.checkedIn.contains(member.uid))
        Friend(uid: member.uid, name: member.name),
  ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  return SessionView(
    isOpen: true,
    status: '${formatDay(session.startedAt)} · ${players.length} checked in',
    players: players,
    friends: friends,
    meCheckedIn: session.checkedIn.contains(uid),
    meOnBreak: session.onBreak.contains(uid),
  );
}

// Actions for a friend name them, so it is clear you act for someone else.
SessionPlayer _player(String id, String name, bool isMe, bool onBreak) =>
    SessionPlayer(
      uid: id,
      name: name,
      isMe: isMe,
      onBreak: onBreak,
      // Every player is new until ratings are calculated from matches.
      rankLine: 'Unranked · 0 of 5 games',
      breakAction: isMe
          ? null
          : onBreak
          ? 'Bring $name back from break'
          : 'Put $name on a break',
      checkOutAction: isMe ? 'Check out' : 'Check $name out',
    );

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
