import 'package:courtiq/domain/models/group.dart';
import 'package:courtiq/domain/models/member.dart';
import 'package:courtiq/domain/models/session.dart';
import 'package:courtiq/ui/groups/view_models/my_groups_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

final _group = Group(
  id: 'g1',
  name: 'Smashers',
  adminId: 'ana',
  inviteCode: 'ABCDEF',
  createdAt: DateTime(2026, 11),
);

Member _member(String uid) => Member(
  uid: uid,
  groupId: 'g1',
  name: uid,
  groupName: 'Smashers',
  joinedAt: DateTime(2026, 11),
);

Session _session({required bool open, DateTime? endedAt}) => Session(
  id: 's${endedAt?.day ?? 0}',
  startedBy: 'ana',
  startedAt: DateTime(2026, 11, 1),
  endedAt: endedAt,
  open: open,
  checkedIn: const ['ana', 'ben', 'cal'],
  onBreak: const [],
);

void main() {
  final members = ['ana', 'ben', 'cal', 'dev', 'eve'].map(_member).toList();

  test('groupCard: a live session, and +1 past four avatars', () {
    final open = _session(open: true);
    final card = groupCard(
      group: _group,
      members: members,
      openSession: open,
      sessions: [open],
      uid: 'ana',
    );
    expect(card.live, isTrue);
    expect(card.status, 'Session live · 3 checked in');
    expect(card.avatars, hasLength(4));
    expect(card.more, '+1');
    expect(card.isAdmin, isTrue);
  });

  test('groupCard: the last ended session when none is live', () {
    final card = groupCard(
      group: _group,
      members: members.take(3).toList(),
      openSession: null,
      sessions: [
        _session(open: false, endedAt: DateTime(2026, 11, 19)),
        _session(open: false, endedAt: DateTime(2026, 11, 26)),
      ],
      uid: 'ben',
    );
    expect(card.live, isFalse);
    expect(card.status, 'last played Nov 26');
    expect(card.more, isNull);
    expect(card.isAdmin, isFalse);
  });
}
