/// A player in one group. `groupName` is copied onto the member so My groups
/// can show it before reading the group.
class Member {
  const Member({
    required this.uid,
    required this.groupId,
    required this.name,
    required this.groupName,
    required this.joinedAt,
  });

  final String uid;
  final String groupId;
  final String name;
  final String groupName;
  final DateTime joinedAt;
}
