class Group {
  const Group({
    required this.id,
    required this.name,
    required this.adminId,
    required this.inviteCode,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String adminId;
  final String inviteCode;
  final DateTime createdAt;
}
