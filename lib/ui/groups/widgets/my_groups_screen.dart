import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../domain/models/member.dart';
import '../../auth/widgets/sign_out_button.dart';
import '../../core/error_message.dart';
import '../../core/loading.dart';
import '../../core/theme.dart';
import '../view_models/my_groups_view_model.dart';

class MyGroupsScreen extends ConsumerWidget {
  const MyGroupsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groupsAsync = ref.watch(myGroupsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('My groups'),
        actions: const [SignOutButton()],
      ),
      body: groupsAsync.when(
        loading: () => const Loading(),
        error: (error, stackTrace) => Center(child: ErrorMessage(error: error)),
        data: (groups) => groups.isEmpty
            ? const _Empty()
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: groups.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, index) =>
                    _GroupTile(member: groups[index]),
              ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => context.go('/groups/new?mode=join'),
                  child: const Text('Join with code'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => context.go('/groups/new'),
                  child: const Text('+ Create'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          'No groups yet. Create one or join with a code.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    );
  }
}

class _GroupTile extends ConsumerWidget {
  const _GroupTile({required this.member});

  final Member member;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final card = ref.watch(groupCardProvider(member.groupId)).value;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        title: Text(
          member.groupName,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Text(card?.players ?? ' '),
        trailing: card?.isAdmin == true ? const _AdminTag() : null,
        onTap: () => context.go('/groups/${member.groupId}/session'),
      ),
    );
  }
}

class _AdminTag extends StatelessWidget {
  const _AdminTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.greenTint,
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text(
        'Admin',
        style: TextStyle(
          color: AppColors.green,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
