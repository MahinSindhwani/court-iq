import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/widgets/sign_out_button.dart';
import '../../core/error_message.dart';
import '../../core/loading.dart';
import '../../core/player_avatar.dart';
import '../../core/theme.dart';
import '../view_models/my_groups_view_model.dart';
import 'admin_tag.dart';

class MyGroupsScreen extends ConsumerWidget {
  const MyGroupsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(myGroupsViewProvider)
        .when(
          loading: () => const Scaffold(body: Loading()),
          error: (error, stackTrace) => Scaffold(
            appBar: AppBar(actions: const [SignOutButton()]),
            body: Center(child: ErrorMessage(error: error)),
          ),
          data: (view) => _MyGroups(view: view),
        );
  }
}

class _MyGroups extends StatelessWidget {
  const _MyGroups({required this.view});

  final MyGroupsView view;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 76,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(view.greeting),
            Text(
              'Ready to play?',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        actions: const [SignOutButton()],
      ),
      body: view.cards.isEmpty
          ? const _Empty()
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    'YOUR GROUPS',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
                const SizedBox(height: 8),
                for (final (index, card) in view.cards.indexed) ...[
                  if (index > 0) const SizedBox(height: 12),
                  _GroupCard(card: card),
                ],
              ],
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
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('No groups yet', style: text.titleLarge),
            const SizedBox(height: 8),
            Text(
              'Create a group, or join one with a code from a friend.',
              textAlign: TextAlign.center,
              style: text.bodyLarge?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.card});

  final GroupCard card;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('/groups/${card.groupId}/session'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          card.name,
                          style: text.titleMedium?.copyWith(fontSize: 17),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (card.isAdmin) const AdminTag(),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _Avatars(names: card.avatars, more: card.more),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          card.live
                              ? card.players
                              : '${card.players} · ${card.status}',
                          style: text.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (card.live) _LiveStrip(text: card.status),
          ],
        ),
      ),
    );
  }
}

/// Overlapping member avatars, each with a white ring.
class _Avatars extends StatelessWidget {
  const _Avatars({required this.names, required this.more});

  final List<String> names;
  final String? more;

  @override
  Widget build(BuildContext context) {
    Widget ringed(Widget child) => Align(
      widthFactor: 0.75,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: const BoxDecoration(
          color: AppColors.card,
          shape: BoxShape.circle,
        ),
        child: child,
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final name in names) ringed(PlayerAvatar(name: name, size: 30)),
        if (more != null)
          ringed(
            Container(
              width: 30,
              height: 30,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.divider,
                shape: BoxShape.circle,
              ),
              child: Text(
                more!,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// The green strip along the bottom of a card while a session is open.
class _LiveStrip extends StatelessWidget {
  const _LiveStrip({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      color: AppColors.green,
      fontSize: 13,
      fontWeight: FontWeight.w600,
    );
    return Container(
      color: AppColors.greenTint,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: AppColors.green,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: style)),
          const Text('Open', style: style),
          const Icon(Icons.chevron_right, size: 18, color: AppColors.green),
        ],
      ),
    );
  }
}
