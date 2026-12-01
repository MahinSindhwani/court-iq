import '../../domain/models/session.dart';

/// A short session error for the user.
class SessionException implements Exception {
  const SessionException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class SessionRepository {
  /// The group's open session, or null when none is open.
  Stream<Session?> watchOpenSession(String groupId);

  /// Every session in the group, oldest first.
  Stream<List<Session>> watchSessions(String groupId);

  /// Starts a session with [uid] checked in.
  Future<void> startSession(String groupId, String uid);

  Future<void> endSession(String groupId, String sessionId);

  Future<void> checkIn(String groupId, String sessionId, String uid);

  /// Checks the player out and ends their break.
  Future<void> checkOut(String groupId, String sessionId, String uid);

  Future<void> setBreak(
    String groupId,
    String sessionId,
    String uid, {
    required bool onBreak,
  });
}

class FakeSessionRepository implements SessionRepository {
  final sessions = <String, List<Session>>{};
  var _nextId = 0;

  @override
  Stream<Session?> watchOpenSession(String groupId) => Stream.value(
    sessions[groupId]?.where((session) => session.open).firstOrNull,
  );

  @override
  Stream<List<Session>> watchSessions(String groupId) =>
      Stream.value(sessions[groupId] ?? const []);

  @override
  Future<void> startSession(String groupId, String uid) async {
    (sessions[groupId] ??= []).add(
      Session(
        id: 'session${_nextId++}',
        startedBy: uid,
        startedAt: DateTime(2026, 11, 26, 19),
        open: true,
        checkedIn: [uid],
        onBreak: const [],
      ),
    );
  }

  @override
  Future<void> endSession(String groupId, String sessionId) async =>
      _change(groupId, sessionId, (s) => s.copyWith(open: false));

  @override
  Future<void> checkIn(String groupId, String sessionId, String uid) async =>
      _change(
        groupId,
        sessionId,
        (s) => s.copyWith(checkedIn: {...s.checkedIn, uid}.toList()),
      );

  @override
  Future<void> checkOut(String groupId, String sessionId, String uid) async =>
      _change(
        groupId,
        sessionId,
        (s) => s.copyWith(
          checkedIn: s.checkedIn.where((id) => id != uid).toList(),
          onBreak: s.onBreak.where((id) => id != uid).toList(),
        ),
      );

  @override
  Future<void> setBreak(
    String groupId,
    String sessionId,
    String uid, {
    required bool onBreak,
  }) async => _change(
    groupId,
    sessionId,
    (s) => s.copyWith(
      onBreak: onBreak
          ? {...s.onBreak, uid}.toList()
          : s.onBreak.where((id) => id != uid).toList(),
    ),
  );

  void _change(
    String groupId,
    String sessionId,
    Session Function(Session) change,
  ) {
    final list = sessions[groupId]!;
    final index = list.indexWhere((session) => session.id == sessionId);
    list[index] = change(list[index]);
  }
}
