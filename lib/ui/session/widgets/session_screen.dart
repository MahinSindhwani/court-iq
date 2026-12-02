import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../auth/view_models/auth_state_view_model.dart';
import '../../core/confirm_dialog.dart';
import '../../core/error_message.dart';
import '../../core/group_nav_bar.dart';
import '../../core/loading.dart';
import '../../core/player_avatar.dart';
import '../../core/theme.dart';
import '../../groups/view_models/group_view_model.dart';
import '../view_models/session_view_model.dart';

class SessionScreen extends ConsumerWidget {
  const SessionScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(groupProvider(groupId)).value?.name ?? '';
    final uid = ref.watch(authStateProvider).value?.uid ?? '';
    final viewAsync = ref.watch(sessionViewProvider(groupId));
    return Scaffold(
      appBar: AppBar(
        title: Text(name),
        actions: [
          IconButton(
            icon: const Icon(Icons.group_outlined),
            tooltip: 'Members and settings',
            onPressed: () => context.go('/groups/$groupId/session/settings'),
          ),
        ],
      ),
      body: viewAsync.when(
        loading: () => const Loading(),
        error: (error, stackTrace) => Center(child: ErrorMessage(error: error)),
        data: (view) => view.isOpen
            ? _OpenSession(groupId: groupId, view: view)
            : _NoSession(groupId: groupId),
      ),
      bottomNavigationBar: GroupNavBar(
        groupId: groupId,
        uid: uid,
        current: GroupTab.session,
      ),
    );
  }
}

class _NoSession extends ConsumerWidget {
  const _NoSession({required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final command = ref.watch(sessionViewModelProvider(groupId));
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'No session open.',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Start one when you get to the court.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            if (command.hasError) ...[
              ErrorMessage(error: command.error!),
              const SizedBox(height: 12),
            ],
            FilledButton(
              onPressed: command.isLoading
                  ? null
                  : () => ref
                        .read(sessionViewModelProvider(groupId).notifier)
                        .start(),
              child: const Text('Start session'),
            ),
          ],
        ),
      ),
    );
  }
}

class _OpenSession extends ConsumerWidget {
  const _OpenSession({required this.groupId, required this.view});

  final String groupId;
  final SessionView view;

  SessionViewModel _viewModel(WidgetRef ref) =>
      ref.read(sessionViewModelProvider(groupId).notifier);

  Future<void> _end(BuildContext context, WidgetRef ref) async {
    final confirmed = await confirmDialog(
      context,
      title: 'End the session?',
      message: 'No more matches can be recorded in it.',
      action: 'End session',
    );
    if (confirmed) await _viewModel(ref).end();
  }

  // Checking out the last player would leave an empty session open, so
  // offer to end it instead.
  Future<void> _checkOut(
    BuildContext context,
    WidgetRef ref,
    SessionPlayer player,
  ) async {
    if (view.players.length > 1) {
      await _viewModel(ref).checkOut(player.uid);
      return;
    }
    final end = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End the session too?'),
        content: const Text('Nobody else is checked in.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Check out only'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.coralText),
            child: const Text('End session'),
          ),
        ],
      ),
    );
    if (end == null) return;
    await (end ? _viewModel(ref).end() : _viewModel(ref).checkOut(player.uid));
  }

  Future<void> _checkInFriend(BuildContext context, WidgetRef ref) async {
    final friend = await showModalBottomSheet<Friend>(
      context: context,
      builder: (context) => _FriendSheet(friends: view.friends),
    );
    if (friend != null) await _viewModel(ref).checkIn(friend.uid);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final command = ref.watch(sessionViewModelProvider(groupId));
    final busy = command.isLoading;
    final text = Theme.of(context).textTheme;
    final me = ref.watch(authStateProvider).value?.uid ?? '';
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        _Status(status: view.status),
        const SizedBox(height: 12),
        Card(
          child: Column(
            children: [
              _CardHeader(
                title: 'Checked in',
                trailing: TextButton(
                  onPressed: busy ? null : () => _checkInFriend(context, ref),
                  child: const Text('+ Check in a friend'),
                ),
              ),
              for (final (index, player) in view.players.indexed) ...[
                if (index > 0) const Divider(indent: 68),
                _PlayerRow(
                  player: player,
                  onTap: busy
                      ? null
                      : () => showModalBottomSheet<void>(
                          context: context,
                          builder: (context) => _PlayerSheet(
                            player: player,
                            onBreak: (value) =>
                                _viewModel(ref)
                                    .setBreak(player.uid, onBreak: value),
                            onCheckOut: () => _checkOut(context, ref, player),
                          ),
                        ),
                ),
              ],
              const SizedBox(height: 6),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const _CardHeader(title: 'Matches tonight'),
              if (view.matchLines.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Text('No matches yet.', style: text.bodySmall),
                ),
              for (final (index, line) in view.matchLines.indexed) ...[
                if (index > 0) const Divider(indent: 16),
                _MatchRow(groupId: groupId, line: line),
              ],
              if (view.matchLines.isNotEmpty) const SizedBox(height: 6),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (command.hasError) ...[
          ErrorMessage(error: command.error!),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            Expanded(
              flex: 5,
              child: OutlinedButton(
                onPressed: busy
                    ? null
                    : () => !view.meCheckedIn
                          ? _viewModel(ref).checkIn(me)
                          : _viewModel(ref)
                                .setBreak(me, onBreak: !view.meOnBreak),
                child: Text(
                  !view.meCheckedIn
                      ? 'Check in'
                      : view.meOnBreak
                      ? "I'm back"
                      : 'Take a break',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 7,
              child: FilledButton(
                onPressed: () => context.go('/groups/$groupId/session/teams'),
                child: const Text('Make teams'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Center(
          child: TextButton(
            onPressed: busy ? null : () => _end(context, ref),
            style: TextButton.styleFrom(foregroundColor: AppColors.coralText),
            child: const Text('End session'),
          ),
        ),
      ],
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final small = Theme.of(context).textTheme.bodySmall;
    return Row(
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
        Text(
          'Session open',
          style: small?.copyWith(
            color: AppColors.green,
            fontWeight: FontWeight.w600,
          ),
        ),
        Flexible(
          child: Text(
            ' · $status',
            style: small,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _CardHeader extends StatelessWidget {
  const _CardHeader({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          ?trailing,
          if (trailing == null) const SizedBox(height: 40),
        ],
      ),
    );
  }
}

class _PlayerRow extends StatelessWidget {
  const _PlayerRow({required this.player, required this.onTap});

  final SessionPlayer player;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListTile(
      onTap: onTap,
      leading: Opacity(
        opacity: player.onBreak ? 0.6 : 1,
        child: PlayerAvatar(name: player.name),
      ),
      title: Text.rich(
        TextSpan(
          text: player.name,
          children: [
            if (player.isMe)
              const TextSpan(
                text: ' (you)',
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
          ],
        ),
        style: text.titleMedium?.copyWith(
          color: player.onBreak ? AppColors.textSecondary : null,
        ),
      ),
      subtitle: Text(player.rankLine, style: text.bodySmall),
      trailing: player.onBreak ? const _BreakPill() : const _CheckMark(),
    );
  }
}

class _MatchRow extends StatelessWidget {
  const _MatchRow({required this.groupId, required this.line});

  final String groupId;
  final MatchLine line;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return ListTile(
      isThreeLine: true,
      title: Text(
        line.teams,
        style: text.bodyLarge,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            line.result,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.bodySmall?.copyWith(
              color: line.draw ? null : AppColors.green,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(line.sets, style: text.bodySmall),
        ],
      ),
      onTap: () => context.go('/groups/$groupId/session/matches/${line.id}'),
    );
  }
}

class _CheckMark extends StatelessWidget {
  const _CheckMark();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: const BoxDecoration(
        color: AppColors.green,
        shape: BoxShape.circle,
      ),
      child: const Icon(Icons.check, size: 18, color: Colors.white),
    );
  }
}

class _BreakPill extends StatelessWidget {
  const _BreakPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.coralTint,
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.pause, size: 14, color: AppColors.coralText),
          SizedBox(width: 4),
          Text(
            'On a break',
            style: TextStyle(
              color: AppColors.coralText,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Break and check-out for one checked-in player, so a friend without a
/// phone can be handled too. Your own break stays on the main button.
class _PlayerSheet extends StatelessWidget {
  const _PlayerSheet({
    required this.player,
    required this.onBreak,
    required this.onCheckOut,
  });

  final SessionPlayer player;
  final ValueChanged<bool> onBreak;
  final VoidCallback onCheckOut;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(
              player.name,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          if (player.breakAction case final breakAction?)
            ListTile(
              leading: Icon(player.onBreak ? Icons.play_arrow : Icons.pause),
              title: Text(breakAction),
              onTap: () {
                Navigator.pop(context);
                onBreak(!player.onBreak);
              },
            ),
          ListTile(
            leading: const Icon(Icons.logout, color: AppColors.coralText),
            title: Text(
              player.checkOutAction,
              style: const TextStyle(color: AppColors.coralText),
            ),
            onTap: () {
              Navigator.pop(context);
              onCheckOut();
            },
          ),
        ],
      ),
    );
  }
}

/// Members who are not checked in yet. Returns the one tapped.
class _FriendSheet extends StatelessWidget {
  const _FriendSheet({required this.friends});

  final List<Friend> friends;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(title: Text('Check in a friend', style: text.titleMedium)),
          if (friends.isEmpty)
            ListTile(
              title: Text('Everyone is checked in.', style: text.bodySmall),
            ),
          for (final friend in friends)
            ListTile(
              leading: PlayerAvatar(name: friend.name),
              title: Text(friend.name),
              onTap: () => Navigator.pop(context, friend),
            ),
        ],
      ),
    );
  }
}
