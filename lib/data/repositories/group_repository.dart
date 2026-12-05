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

  Future<void> removeMember(String groupId, String uid);

  Future<void> handOffAdmin(String groupId, String uid);

  /// Leaves the group. An admin passes [newAdminId], who becomes admin in the
  /// same write.
  Future<void> leaveGroup(String groupId, String uid, {String? newAdminId});

  /// Deletes the group, its invite and every member for good.
  Future<void> deleteGroup(String groupId);

  /// Changes only your name in one group.
  Future<void> updateMemberName(String groupId, String uid, String name);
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
      throw const GroupException('Code not found. Check it and try again.');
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

  @override
  Future<void> removeMember(String groupId, String uid) async =>
      members[groupId]!.removeWhere((member) => member.uid == uid);

  @override
  Future<void> handOffAdmin(String groupId, String uid) async {
    final group = groups[groupId]!;
    groups[groupId] = Group(
      id: group.id,
      name: group.name,
      adminId: uid,
      inviteCode: group.inviteCode,
      createdAt: group.createdAt,
    );
  }

  @override
  Future<void> leaveGroup(
    String groupId,
    String uid, {
    String? newAdminId,
  }) async {
    if (newAdminId != null) await handOffAdmin(groupId, newAdminId);
    await removeMember(groupId, uid);
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    groups.remove(groupId);
    members.remove(groupId);
  }

  @override
  Future<void> updateMemberName(String groupId, String uid, String name) async {
    members[groupId] = [
      for (final member in members[groupId] ?? const <Member>[])
        member.uid == uid
            ? _member(groupId, member.groupName, uid, name)
            : member,
    ];
  }

  Member _member(String groupId, String groupName, String uid, String name) =>
      Member(
        uid: uid,
        groupId: groupId,
        name: name,
        groupName: groupName,
        joinedAt: DateTime(2026),
      );
}
