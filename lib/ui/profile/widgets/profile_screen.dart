import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/group_nav_bar.dart';
import '../../core/group_title.dart';
import '../../groups/view_models/group_view_model.dart';

/// Placeholder for a player's profile. Replaced in #13. Without [uid] it is
/// your own profile, from the Profile tab; with one, another player's,
/// opened from the leaderboard.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, required this.groupId, this.uid});

  final String groupId;
  final String? uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(groupProvider(groupId)).value?.name ?? '';
    // Another player's profile names them, so it is not mistaken for yours.
    final player = uid == null
        ? null
        : ref
              .watch(membersProvider(groupId))
              .value
              ?.where((member) => member.uid == uid)
              .firstOrNull
              ?.name;
    return Scaffold(
      appBar: AppBar(
        title: GroupTitle(
          title: player == null ? 'Profile' : 'Profile ($player)',
          groupName: name,
        ),
      ),
      body: Center(
        child: Text(
          'The profile will show here.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
      bottomNavigationBar: GroupNavBar(
        groupId: groupId,
        current: uid == null ? GroupTab.profile : GroupTab.leaderboard,
      ),
    );
  }
}
