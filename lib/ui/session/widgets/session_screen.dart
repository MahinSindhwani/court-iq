import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/dialogs.dart';
import '../../core/page_scaffold.dart';
import '../../auth/view_models/auth_state_view_model.dart';
import '../../core/error_message.dart';
import '../../core/loading.dart';
import '../../core/match_scoreboard.dart';
import '../../core/player_avatar.dart';
import '../../core/page.dart';
import '../../core/theme.dart';
import '../../groups/view_models/group_view_model.dart';
import '../view_models/session_view_model.dart';

class SessionScreen extends ConsumerWidget {
  const SessionScreen({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = ref.watch(groupProvider(groupId)).value?.name ?? '';
    final viewAsync = ref.watch(sessionViewProvider(groupId));
    return PageScaffold(
      title: 'Session',
      subtitle: name,
      large: true,
      onBack: () => context.go('/groups'),
      backLabel: 'Groups',
      actions: [
        IconButton(
          icon: const Icon(CupertinoIcons.person_2),
          tooltip: 'Members and settings',
          onPressed: () => context.go('/groups/$groupId/session/settings'),
        ),
      ],
      body: viewAsync.when(
        loading: () => const Loading(),
        error: (error, stackTrace) => Center(child: ErrorMessage(error: error)),
        data: (view) => view.isOpen
            ? _OpenSession(groupId: groupId, view: view)
            : _NoSession(groupId: groupId),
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
    return SafeArea(
      child: EmptyState(
        icon: Icons.sports_tennis,
        title: 'No session open',
        message: 'Start one when you get to the court.',
        action: Column(
          children: [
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
    final end = await showAlert(
      context,
      title: 'End the session too?',
      message: 'Nobody else is checked in.',
      choices: [
        (label: 'Check out only', value: false, destructive: false),
        (label: 'End session', value: true, destructive: true),
      ],
    );
    if (end == null) return;
    await (end ? _viewModel(ref).end() : _viewModel(ref).checkOut(player.uid));
  }

  /// Break and check-out for one checked-in player, so a friend without a
  /// phone can be handled too. Your own break stays on the main button.
  Future<void> _manage(
    BuildContext context,
    WidgetRef ref,
    SessionPlayer player,
  ) async {
    final checkOut = await showActions(
      context,
      title: player.name,
      choices: [
        if (player.breakAction case final breakAction?)
          (label: breakAction, value: false, destructive: false),
        (label: player.checkOutAction, value: true, destructive: true),
      ],
    );
    if (checkOut == null || !context.mounted) return;
    if (checkOut) {
      await _checkOut(context, ref, player);
    } else {
      await _viewModel(ref).setBreak(player.uid, onBreak: !player.onBreak);
    }
  }

  Future<void> _checkInFriend(BuildContext context, WidgetRef ref) async {
    final friend = await showSheet<Friend>(
      context,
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
    return PageList(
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
                  onTap: busy ? null : () => _manage(context, ref, player),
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
              const _CardHeader(title: 'Matches today'),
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
            style: TextButton.styleFrom(
              foregroundColor: context.colors.coralText,
            ),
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
          decoration: BoxDecoration(
            color: context.colors.green,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text.rich(
            TextSpan(
              text: 'Session open',
              style: small?.copyWith(
                color: context.colors.green,
                fontWeight: FontWeight.w600,
              ),
              children: [TextSpan(text: ' · $status', style: small)],
            ),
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
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: 40,
          minWidth: double.infinity,
        ),
        // The action moves under the title when large text leaves no room.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            ?trailing,
          ],
        ),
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
              TextSpan(
                text: ' (you)',
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: context.colors.textSecondary,
                ),
              ),
          ],
        ),
        style: text.titleMedium?.copyWith(
          color: player.onBreak ? context.colors.textSecondary : null,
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
    return MatchScoreboard(
      top: line.top,
      bottom: line.bottom,
      topScores: line.topScores,
      bottomScores: line.bottomScores,
      topWon: line.topWon,
      bottomWon: line.bottomWon,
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
      decoration: BoxDecoration(
        color: context.colors.green,
        shape: BoxShape.circle,
      ),
      child: Icon(
        CupertinoIcons.checkmark_alt,
        size: 18,
        color: context.colors.onFill,
      ),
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
        color: context.colors.coralTint,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            CupertinoIcons.pause_fill,
            size: 14,
            color: context.colors.coralText,
          ),
          const SizedBox(width: 4),
          Text(
            'On a break',
            style: TextStyle(
              color: context.colors.coralText,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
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
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SheetHeader(title: 'Check in a friend'),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: friends.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Everyone is checked in.',
                          style: text.bodySmall,
                        ),
                      )
                    : Card(
                        child: Column(
                          children: [
                            for (final (index, friend) in friends.indexed) ...[
                              if (index > 0) const Divider(indent: 68),
                              ListTile(
                                leading: PlayerAvatar(name: friend.name),
                                title: Text(
                                  friend.name,
                                  style: text.titleMedium,
                                ),
                                onTap: () => Navigator.pop(context, friend),
                              ),
                            ],
                          ],
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
