import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/view_models/auth_state_view_model.dart';
import '../../core/group_nav_bar.dart';

/// Placeholder for the leaderboard. Replaced in #12.
class RanksScreen extends ConsumerWidget {
  const RanksScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ranks')),
      body: Center(
        child: Text(
          'The leaderboard will show here.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
      bottomNavigationBar: GroupNavBar(
        groupId: groupId,
        uid: ref.watch(authStateProvider).value?.uid ?? '',
        current: GroupTab.ranks,
      ),
    );
  }
}
