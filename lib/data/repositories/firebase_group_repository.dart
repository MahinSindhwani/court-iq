import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/group.dart';
import '../../domain/models/member.dart';
import '../services/firestore_service.dart';
import 'group_repository.dart';

class FirebaseGroupRepository implements GroupRepository {
  FirebaseGroupRepository(this._service);

  final FirestoreService _service;

  static const _batchSize = 450;

  @override
  Stream<List<Member>> watchMyGroups(String uid) => _service
      .watchCollectionGroup('members', 'uid', uid)
      .map((maps) => maps.map(_toMember).toList())
      .handleError(
        (Object _) => throw const GroupException("Couldn't load your groups."),
      );

  @override
  Future<bool> inviteExists(String code) =>
      _guard(() async => await _service.getDocument('invites/$code') != null);

  @override
  Future<String> createGroup({
    required String name,
    required String code,
    required String uid,
    required String userName,
  }) => _guard(() async {
    final groupId = _service.newId('groups');
    await _service.writeBatch(
      set: {
        'groups/$groupId': {
          'name': name,
          'adminId': uid,
          'inviteCode': code,
          'createdAt': null,
          'openSessionId': null,
        },
        'groups/$groupId/members/$uid': _memberData(uid, userName, name, code),
        'invites/$code': {'groupId': groupId, 'groupName': name},
      },
      serverTime: ['createdAt', 'joinedAt'],
    );
    return groupId;
  });

  @override
  Future<String> joinWithCode({
    required String code,
    required String uid,
    required String userName,
  }) => _guard(() async {
    final invite = await _service.getDocument('invites/$code');
    if (invite == null) {
      throw const GroupException('Code not found. Check it and try again.');
    }
    final groupId = invite['groupId'] as String;
    final memberPath = 'groups/$groupId/members/$uid';
    if (await _service.getDocument(memberPath) != null) {
      throw const GroupException("You're already in this group.");
    }
    await _service.setDocument(
      memberPath,
      _memberData(uid, userName, invite['groupName'] as String, code),
      serverTime: ['joinedAt'],
    );
    return groupId;
  });

  @override
  Stream<Group> watchGroup(String groupId) => _service
      .watchDocument('groups/$groupId')
      .map((map) {
        if (map == null) throw const GroupException('Group not found.');
        return _toGroup(map);
      })
      .handleError(
        (Object error) => throw error is GroupException
            ? error
            : const GroupException("Couldn't load the group."),
      );

  @override
  Stream<List<Member>> watchMembers(String groupId) => _service
      .watchCollection('groups/$groupId/members')
      .map((maps) => maps.map(_toMember).toList())
      .handleError(
        (Object _) => throw const GroupException("Couldn't load the players."),
      );

  @override
  Future<void> removeMember(String groupId, String uid) =>
      _guard(() => _service.deleteDocument('groups/$groupId/members/$uid'));

  @override
  Future<void> handOffAdmin(String groupId, String uid) => _guard(
    () => _service.updateDocument('groups/$groupId', {'adminId': uid}),
  );

  @override
  Future<void> leaveGroup(String groupId, String uid, {String? newAdminId}) =>
      _guard(
        () => _service.writeBatch(
          update: {
            if (newAdminId != null) 'groups/$groupId': {'adminId': newAdminId},
          },
          delete: ['groups/$groupId/members/$uid'],
        ),
      );

  @override
  Future<void> deleteGroup(String groupId) => _guard(() async {
    final group = await _service.getDocument('groups/$groupId');
    if (group == null) return;
    final members = await _service.getCollection('groups/$groupId/members');
    final sessions = await _service.getCollection('groups/$groupId/sessions');
    final matches = await _service.getCollection('groups/$groupId/matches');
    final stakes = await _service.getCollection('groups/$groupId/stakes');
    // A batch holds at most 500 writes. The admin can delete matches at any
    // time, so they go first in chunks; the rest must go with the group.
    for (var start = 0; start < matches.length; start += _batchSize) {
      await _service.writeBatch(
        delete: [
          for (final doc in matches.skip(start).take(_batchSize))
            doc['path'] as String,
        ],
      );
    }
    // Firestore keeps a subcollection when its parent is deleted, so every
    // doc under the group is deleted by hand; a member doc left behind would
    // stay in other players' My groups.
    await _service.writeBatch(
      delete: [
        for (final doc in [...members, ...sessions, ...stakes])
          doc['path'] as String,
        'invites/${group['inviteCode']}',
        'groups/$groupId',
      ],
    );
  });

  @override
  Future<void> updateMemberName(String groupId, String uid, String name) =>
      _guard(
        () => _service.updateDocument('groups/$groupId/members/$uid', {
          'name': name,
        }),
      );

  Map<String, dynamic> _memberData(
    String uid,
    String name,
    String groupName,
    String code,
  ) => {
    'uid': uid,
    'name': name,
    'groupName': groupName,
    'joinedAt': null,
    'code': code,
  };

  Group _toGroup(Map<String, dynamic> map) => Group(
    id: map['id'] as String,
    name: map['name'] as String,
    adminId: map['adminId'] as String,
    inviteCode: map['inviteCode'] as String,
    createdAt: _time(map['createdAt']),
  );

  // Member paths look like groups/{groupId}/members/{uid}.
  Member _toMember(Map<String, dynamic> map) => Member(
    uid: map['uid'] as String,
    groupId: (map['path'] as String).split('/')[1],
    name: map['name'] as String,
    groupName: map['groupName'] as String,
    joinedAt: _time(map['joinedAt']),
  );

  // A server time is null on this device until the server confirms the write.
  DateTime _time(Object? value) => value as DateTime? ?? DateTime.now();

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on GroupException {
      rethrow;
    } catch (_) {
      throw const GroupException('Something went wrong. Please try again.');
    }
  }
}

final groupRepositoryProvider = Provider<GroupRepository>(
  (ref) => FirebaseGroupRepository(ref.watch(firestoreServiceProvider)),
);
