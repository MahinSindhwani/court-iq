import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/error_message.dart';
import '../../groups/view_models/group_view_model.dart';

/// Placeholder for a group's session. Replaced in #7.
class SessionScreen extends ConsumerWidget {
  const SessionScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupAsync = ref.watch(groupProvider(groupId));
    return Scaffold(
      appBar: AppBar(
        title: Text(groupAsync.value?.name ?? ''),
        actions: [
          IconButton(
            icon: const Icon(Icons.group_outlined),
            tooltip: 'Members and settings',
            onPressed: () => context.go('/groups/$groupId/session/settings'),
          ),
        ],
      ),
      body: Center(
        child: groupAsync.hasError
            ? ErrorMessage(error: groupAsync.error!)
            : Text(
                'Sessions will show here.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
      ),
    );
  }
}
