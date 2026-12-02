import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/group_nav_bar.dart';
import '../../core/group_title.dart';
import '../../groups/view_models/group_view_model.dart';

/// Placeholder for the leaderboard. Replaced in #12.
class RanksScreen extends ConsumerWidget {
  const RanksScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(groupProvider(groupId)).value?.name ?? '';
    return Scaffold(
      appBar: AppBar(
        title: GroupTitle(title: 'Leaderboard', groupName: name),
      ),
      body: Center(
        child: Text(
          'The leaderboard will show here.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
      bottomNavigationBar: GroupNavBar(
        groupId: groupId,
        current: GroupTab.leaderboard,
      ),
    );
  }
}
