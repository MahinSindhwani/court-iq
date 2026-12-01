import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/view_models/auth_state_view_model.dart';
import '../../core/group_nav_bar.dart';

/// Placeholder for a player's profile. Replaced in #13.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, required this.groupId, required this.uid});

  final String groupId;
  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Center(
        child: Text(
          'The profile will show here.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
      bottomNavigationBar: GroupNavBar(
        groupId: groupId,
        uid: ref.watch(authStateProvider).value?.uid ?? '',
        current: GroupTab.profile,
      ),
    );
  }
}
