import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/session.dart';
import '../services/firestore_service.dart';
import 'session_repository.dart';

class FirebaseSessionRepository implements SessionRepository {
  FirebaseSessionRepository(this._service);

  final FirestoreService _service;

  String _sessions(String groupId) => 'groups/$groupId/sessions';

  @override
  Stream<Session?> watchOpenSession(String groupId) => _service
      .watchQuery(_sessions(groupId), 'open', true)
      .map((maps) => maps.isEmpty ? null : _toSession(maps.first))
      .handleError(
        (Object _) =>
            throw const SessionException("Couldn't load the session."),
      );

  @override
  Stream<List<Session>> watchSessions(String groupId) => _service
      .watchCollection(_sessions(groupId))
      .map(
        (maps) =>
            maps.map(_toSession).toList()
              ..sort((a, b) => a.startedAt.compareTo(b.startedAt)),
      )
      .handleError(
        (Object _) =>
            throw const SessionException("Couldn't load the sessions."),
      );

  // The group points at its open session, so the rules can refuse a second
  // one; the session and the pointer are written together.
  @override
  Future<void> startSession(String groupId, String uid) async {
    final sessionId = _service.newId(_sessions(groupId));
    try {
      await _service.writeBatch(
        set: {
          '${_sessions(groupId)}/$sessionId': {
            'startedBy': uid,
            'startedAt': null,
            'endedAt': null,
            'open': true,
            'checkedIn': [uid],
            'onBreak': <String>[],
          },
        },
        update: {
          'groups/$groupId': {'openSessionId': sessionId},
        },
        serverTime: ['startedAt'],
      );
    } catch (_) {
      throw const SessionException(
        "Couldn't start the session. Please try again.",
      );
    }
  }

  // Clears the group's pointer only when it points at this session; a
  // session opened before the pointer existed ends on its own.
  @override
  Future<void> endSession(String groupId, String sessionId) => _guard(() async {
    final group = await _service.getDocument('groups/$groupId');
    await _service.writeBatch(
      update: {
        '${_sessions(groupId)}/$sessionId': {'open': false, 'endedAt': null},
        if (group?['openSessionId'] == sessionId)
          'groups/$groupId': {'openSessionId': null},
      },
      serverTime: ['endedAt'],
    );
  });

  @override
  Future<void> checkIn(String groupId, String sessionId, String uid) => _guard(
    () => _service.updateDocument(
      '${_sessions(groupId)}/$sessionId',
      const {},
      addToList: {'checkedIn': uid},
    ),
  );

  @override
  Future<void> checkOut(String groupId, String sessionId, String uid) => _guard(
    () => _service.updateDocument(
      '${_sessions(groupId)}/$sessionId',
      const {},
      removeFromList: {'checkedIn': uid, 'onBreak': uid},
    ),
  );

  @override
  Future<void> setBreak(
    String groupId,
    String sessionId,
    String uid, {
    required bool onBreak,
  }) => _guard(
    () => _service.updateDocument(
      '${_sessions(groupId)}/$sessionId',
      const {},
      addToList: onBreak ? {'onBreak': uid} : const {},
      removeFromList: onBreak ? const {} : {'onBreak': uid},
    ),
  );

  Session _toSession(Map<String, dynamic> map) => Session(
    id: map['id'] as String,
    startedBy: map['startedBy'] as String,
    // A server time is null on this device until the server confirms it.
    startedAt: map['startedAt'] as DateTime? ?? DateTime.now(),
    endedAt: map['endedAt'] as DateTime?,
    open: map['open'] as bool,
    checkedIn: List<String>.from(map['checkedIn'] as List),
    onBreak: List<String>.from(map['onBreak'] as List),
  );

  Future<void> _guard(Future<void> Function() call) async {
    try {
      await call();
    } catch (_) {
      throw const SessionException('Something went wrong. Please try again.');
    }
  }
}

final sessionRepositoryProvider = Provider<SessionRepository>(
  (ref) => FirebaseSessionRepository(ref.watch(firestoreServiceProvider)),
);
