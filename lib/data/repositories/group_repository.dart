import 'dart:async';

import '../../domain/models/group.dart';
import '../../domain/models/member.dart';

/// A short group error for the user.
class GroupException implements Exception {
  const GroupException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class GroupRepository {
  /// Every group the user is a member of, as their member docs.
  Stream<List<Member>> watchMyGroups(String uid);

  Future<bool> inviteExists(String code);

  /// Creates the group, its first member (the admin) and its invite together.
  /// Returns the new group's id.
  Future<String> createGroup({
    required String name,
    required String code,
    required String uid,
    required String userName,
  });

  /// Joins the group with this invite code. Returns the group's id.
  Future<String> joinWithCode({
    required String code,
    required String uid,
    required String userName,
  });

  Stream<Group> watchGroup(String groupId);

  Stream<List<Member>> watchMembers(String groupId);
}

class FakeGroupRepository implements GroupRepository {
  final groups = <String, Group>{};
  final members = <String, List<Member>>{};
  var _nextId = 0;

  @override
  Stream<List<Member>> watchMyGroups(String uid) => Stream.value([
    for (final list in members.values) ...list.where((m) => m.uid == uid),
  ]);

  @override
  Future<bool> inviteExists(String code) async =>
      groups.values.any((group) => group.inviteCode == code);

  @override
  Future<String> createGroup({
    required String name,
    required String code,
    required String uid,
    required String userName,
  }) async {
    final id = 'group${_nextId++}';
    groups[id] = Group(
      id: id,
      name: name,
      adminId: uid,
      inviteCode: code,
      createdAt: DateTime(2026),
    );
    members[id] = [_member(id, name, uid, userName)];
    return id;
  }

  @override
  Future<String> joinWithCode({
    required String code,
    required String uid,
    required String userName,
  }) async {
    final group = groups.values.where((g) => g.inviteCode == code).firstOrNull;
    if (group == null) {
      throw const GroupException('Code not found. Check with your admin.');
    }
    if (members[group.id]!.any((member) => member.uid == uid)) {
      throw const GroupException("You're already in this group.");
    }
    members[group.id]!.add(_member(group.id, group.name, uid, userName));
    return group.id;
  }

  @override
  Stream<Group> watchGroup(String groupId) => Stream.value(groups[groupId]!);

  @override
  Stream<List<Member>> watchMembers(String groupId) =>
      Stream.value(members[groupId] ?? const []);

  Member _member(String groupId, String groupName, String uid, String name) =>
      Member(
        uid: uid,
        groupId: groupId,
        name: name,
        groupName: groupName,
        joinedAt: DateTime(2026),
      );
}
