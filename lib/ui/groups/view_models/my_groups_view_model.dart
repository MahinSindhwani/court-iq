import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/firebase_auth_repository.dart';
import '../../../data/repositories/firebase_group_repository.dart';
import '../../../domain/models/group.dart';
import '../../../domain/models/member.dart';
import '../../../domain/models/session.dart';
import '../../auth/view_models/auth_state_view_model.dart';
import '../../ranks/view_models/ratings_view_model.dart';
import '../../session/view_models/session_view_model.dart';
import 'group_view_model.dart';

/// The user's member doc in each of their groups, sorted by group name.
final myGroupsProvider = StreamProvider<List<Member>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(const []);
  return ref
      .watch(groupRepositoryProvider)
      .watchMyGroups(user.uid)
      .map(
        (groups) => [...groups]
          ..sort(
            (a, b) =>
                a.groupName.toLowerCase().compareTo(b.groupName.toLowerCase()),
          ),
      );
});

/// "Hi, Mahin", from your saved name.
final greetingProvider = FutureProvider.autoDispose<String>((ref) async {
  final uid = ref.watch(authStateProvider).value?.uid;
  if (uid == null) return 'Hi there';
  final name = await ref.watch(authRepositoryProvider).fetchName(uid);
  return greeting(name);
});

String greeting(String name) => name == 'Unknown' || name.trim().isEmpty
    ? 'Hi there'
    : 'Hi, ${name.trim().split(RegExp(r'\s+')).first}';

class GroupCard {
  const GroupCard({
    required this.groupId,
    required this.name,
    required this.players,
    required this.isAdmin,
    required this.avatars,
    required this.more,
    required this.live,
    required this.status,
  });

  final String groupId;
  final String name;

  /// "5 players"
  final String players;
  final bool isAdmin;

  /// Names for the first few member avatars.
  final List<String> avatars;

  /// "+1" for the members without an avatar, or null.
  final String? more;

  /// A session is open.
  final bool live;

  /// "Session live · 4 checked in", or after the player count "last played
  /// Nov 26" or "no sessions yet".
  final String status;
}

const cardAvatars = 4;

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

GroupCard groupCard({
  required Group group,
  required List<Member> members,
  required Session? openSession,
  required List<Session> sessions,
  required String? uid,
}) {
  final ended = [
    for (final session in sessions)
      if (session.endedAt != null) session.endedAt!,
  ]..sort();
  final checkedIn = openSession?.checkedIn.length ?? 0;
  return GroupCard(
    groupId: group.id,
    name: group.name,
    players: playerCount(members.length),
    isAdmin: group.adminId == uid,
    avatars: [for (final member in members.take(cardAvatars)) member.name],
    more: members.length > cardAvatars
        ? '+${members.length - cardAvatars}'
        : null,
    live: openSession != null,
    status: openSession != null
        ? 'Session live · $checkedIn checked in'
        : ended.isEmpty
        ? 'no sessions yet'
        : 'last played ${_months[ended.last.month - 1]} ${ended.last.day}',
  );
}

/// Everything one card on My groups shows.
final groupCardProvider = FutureProvider.autoDispose.family<GroupCard, String>((
  ref,
  groupId,
) async {
  final group = await ref.watch(groupProvider(groupId).future);
  final members = await ref.watch(membersProvider(groupId).future);
  final openSession = await ref.watch(openSessionProvider(groupId).future);
  final sessions = await ref.watch(sessionsProvider(groupId).future);
  return groupCard(
    group: group,
    members: members,
    openSession: openSession,
    sessions: sessions,
    uid: ref.watch(authStateProvider).value?.uid,
  );
});

class MyGroupsView {
  const MyGroupsView({required this.greeting, required this.cards});

  final String greeting;
  final List<GroupCard> cards;
}

/// The whole My groups screen, ready only once the greeting and every card
/// have loaded, so the screen never shows half filled in.
final myGroupsViewProvider = FutureProvider.autoDispose<MyGroupsView>((
  ref,
) async {
  final greeting = ref.watch(greetingProvider.future);
  final groups = await ref.watch(myGroupsProvider.future);
  final cards = await Future.wait([
    for (final member in groups)
      ref.watch(groupCardProvider(member.groupId).future),
  ]);
  return MyGroupsView(greeting: await greeting, cards: cards);
});

String playerCount(int count) => count == 1 ? '1 player' : '$count players';
