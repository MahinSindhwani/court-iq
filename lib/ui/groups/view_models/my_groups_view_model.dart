import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/repositories/firebase_group_repository.dart';
import '../../../domain/models/member.dart';
import '../../auth/view_models/auth_state_view_model.dart';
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

class GroupCard {
  const GroupCard({required this.players, required this.isAdmin});

  final String players;
  final bool isAdmin;
}

/// The player count and Admin tag for one card on My groups.
final groupCardProvider = FutureProvider.autoDispose.family<GroupCard, String>((
  ref,
  groupId,
) async {
  final group = await ref.watch(groupProvider(groupId).future);
  final members = await ref.watch(membersProvider(groupId).future);
  final uid = ref.watch(authStateProvider).value?.uid;
  return GroupCard(
    players: playerCount(members.length),
    isAdmin: group.adminId == uid,
  );
});

String playerCount(int count) => count == 1 ? '1 player' : '$count players';
